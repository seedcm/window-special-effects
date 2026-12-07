// wse-audio: tiny PipeWire/PulseAudio level meter for Window Special Effects.
// Outputs one JSON line ~30 times a second.  No GUI, no allocation in the loop.
#define _GNU_SOURCE
#include <errno.h>
#include <math.h>
#include <pthread.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <pulse/error.h>
#include <pulse/simple.h>

#define RATE 16000
#define FRAMES 320
#define MAX_SOURCES 2

typedef struct {
  const char *label;
  const char *device;
  int requested;
  int connected;
  pa_simple *pa;
  pthread_t thread;
  pthread_mutex_t lock;
  float rms, bass, mid, treble;
} Source;

static volatile sig_atomic_t running = 1;
static Source sources[MAX_SOURCES];
static float gain = 1.0f;

static void on_signal(int sig) {
  (void)sig;
  running = 0;
}

static inline float clamp01(float v) {
  return v < 0.0f ? 0.0f : (v > 1.0f ? 1.0f : v);
}

static void *capture_thread(void *arg) {
  Source *s = (Source *)arg;
  pa_sample_spec ss;
  ss.format = PA_SAMPLE_FLOAT32LE;
  ss.rate = RATE;
  ss.channels = 1;

  while (running) {
    int err = 0;
    s->pa = pa_simple_new(NULL, "window-effects", PA_STREAM_RECORD, s->device,
                          s->label, &ss, NULL, NULL, &err);
    if (!s->pa) {
      fprintf(stderr, "wse-audio: %s unavailable: %s\n", s->label, pa_strerror(err));
      s->connected = 0;
      for (int i = 0; i < 20 && running; i++) usleep(100000);
      continue;
    }

    s->connected = 1;
    float buf[FRAMES];
    float lp1 = 0.0f, lp2 = 0.0f;
    const float a1 = 1.0f - expf(-2.0f * (float)M_PI * 180.0f / (float)RATE);
    const float a2 = 1.0f - expf(-2.0f * (float)M_PI * 2000.0f / (float)RATE);

    while (running) {
      if (pa_simple_read(s->pa, buf, sizeof(buf), &err) < 0) {
        fprintf(stderr, "wse-audio: %s read failed: %s\n", s->label, pa_strerror(err));
        break;
      }
      double sum = 0.0, low = 0.0, mid = 0.0, high = 0.0;
      for (int i = 0; i < FRAMES; i++) {
        float x = buf[i];
        lp1 += a1 * (x - lp1);
        lp2 += a2 * (x - lp2);
        float lo = lp1;
        float mi = lp2 - lp1;
        float hi = x - lp2;
        sum += (double)x * x;
        low += (double)lo * lo;
        mid += (double)mi * mi;
        high += (double)hi * hi;
      }
      float rms = tanhf(sqrtf((float)(sum / FRAMES)) * 5.0f * gain);
      float rb = tanhf(sqrtf((float)(low / FRAMES)) * 7.0f * gain);
      float rm = tanhf(sqrtf((float)(mid / FRAMES)) * 7.0f * gain);
      float rh = tanhf(sqrtf((float)(high / FRAMES)) * 9.0f * gain);

      pthread_mutex_lock(&s->lock);
      // Fast attack, gentle release, so a beat stays visible for a frame or two.
      s->rms = fmaxf(clamp01(rms), s->rms * 0.72f);
      s->bass = fmaxf(clamp01(rb), s->bass * 0.80f);
      s->mid = fmaxf(clamp01(rm), s->mid * 0.80f);
      s->treble = fmaxf(clamp01(rh), s->treble * 0.80f);
      pthread_mutex_unlock(&s->lock);
    }

    pa_simple_free(s->pa);
    s->pa = NULL;
    s->connected = 0;
    if (running) usleep(400000);
  }
  return NULL;
}

static void add_source(const char *label, const char *device, int requested) {
  for (int i = 0; i < MAX_SOURCES; i++) {
    Source *s = &sources[i];
    if (s->label) continue;
    s->label = label;
    s->device = device;
    s->requested = requested;
    pthread_mutex_init(&s->lock, NULL);
    pthread_create(&s->thread, NULL, capture_thread, s);
    return;
  }
}

int main(int argc, char **argv) {
  int want_mic = 0, want_play = 0;
  for (int i = 1; i < argc; i++) {
    if (!strcmp(argv[i], "--mic")) want_mic = 1;
    else if (!strcmp(argv[i], "--playback")) want_play = 1;
    else if (!strcmp(argv[i], "--gain") && i + 1 < argc) gain = (float)atof(argv[++i]);
    else if (!strcmp(argv[i], "--help") || !strcmp(argv[i], "-h")) {
      printf("Usage: wse-audio [--mic] [--playback] [--gain N]\n");
      return 0;
    }
  }
  if (!want_mic && !want_play) {
    fprintf(stderr, "wse-audio: nothing to capture (use --mic and/or --playback)\n");
    return 2;
  }
  if (gain <= 0.0f) gain = 1.0f;

  signal(SIGINT, on_signal);
  signal(SIGTERM, on_signal);
  setvbuf(stdout, NULL, _IOLBF, 0);

  if (want_mic) add_source("mic", NULL, 1);
  if (want_play) add_source("playback", "@DEFAULT_MONITOR@", 1);

  struct timespec ts = {0, 33333333L};
  while (running) {
    float mic = 0.0f, play = 0.0f, bass = 0.0f, mid = 0.0f, treble = 0.0f;
    for (int i = 0; i < MAX_SOURCES; i++) {
      Source *s = &sources[i];
      if (!s->label) continue;
      pthread_mutex_lock(&s->lock);
      if (!strcmp(s->label, "mic")) mic = s->rms;
      if (!strcmp(s->label, "playback")) play = s->rms;
      bass = fmaxf(bass, s->bass);
      mid = fmaxf(mid, s->mid);
      treble = fmaxf(treble, s->treble);
      pthread_mutex_unlock(&s->lock);
    }
    printf("{\"mic\":%.3f,\"play\":%.3f,\"bass\":%.3f,\"mid\":%.3f,\"treble\":%.3f}\n",
           mic, play, bass, mid, treble);
    nanosleep(&ts, NULL);
  }
  // pa_simple_read may be blocked; process teardown is safe and immediate.
  fflush(stdout);
  _exit(0);
}
