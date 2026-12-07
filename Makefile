PREFIX ?= $(HOME)/.local
BUILD := build
CC ?= cc
CFLAGS ?= -O2 -Wall -Wextra -Wno-unused-parameter

.PHONY: all audio shaders clean test install

all: audio shaders

audio: $(BUILD)/wse-audio

$(BUILD)/wse-audio: src/wse-audio.c
	@mkdir -p $(BUILD)
	$(CC) $(CFLAGS) -o $@ $< $(shell pkg-config --libs libpulse-simple 2>/dev/null || echo -lpulse-simple -lpulse) -lm -pthread

shaders:
	@./tools/compile-shaders.sh

test:
	@python3 -m unittest discover -s tests -v

clean:
	rm -rf $(BUILD)
