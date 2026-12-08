#!/usr/bin/env python3
"""Emit focused-window process metrics as JSON lines.

CPU cores: distinct processors scheduled for the process tree during the
sample interval. CPU load: process-tree CPU time / interval, capped at 100%.
GPU load: per-process DRM engine busy time from fdinfo, capped at 100%.
"""
import argparse
import json
import os
import subprocess
import sys
import time
from pathlib import Path

CLK_TCK = os.sysconf("SC_CLK_TCK")
try:
    TOTAL_CPUS = len(os.sched_getaffinity(0))
except Exception:
    TOTAL_CPUS = os.cpu_count() or 1


def read_text(path):
    try:
        return Path(path).read_text()
    except Exception:
        return ""


def active_window():
    try:
        out = subprocess.run(["hyprctl", "activewindow", "-j"],
                             capture_output=True, text=True, timeout=2).stdout
        data = json.loads(out)
        pid = int(data.get("pid") or 0)
        return pid, str(data.get("class") or ""), str(data.get("title") or "")
    except Exception:
        return 0, "", ""


def children_map():
    result = {}
    for entry in os.scandir("/proc"):
        if not entry.name.isdigit():
            continue
        try:
            pid = int(entry.name)
            text = Path("/proc", entry.name, "stat").read_text()
            after = text.rsplit(")", 1)[1].split()
            ppid = int(after[1])
            result.setdefault(ppid, []).append(pid)
        except Exception:
            continue
    return result


def process_tree(pid, mapping):
    if pid <= 0:
        return []
    found = [pid]
    queue = [pid]
    seen = {pid}
    while queue and len(found) < 600:
        parent = queue.pop(0)
        for child in mapping.get(parent, []):
            if child in seen:
                continue
            seen.add(child)
            found.append(child)
            queue.append(child)
    return found


def thread_stats(pids):
    values = {}
    for pid in pids:
        task_dir = Path("/proc", str(pid), "task")
        try:
            tids = [p.name for p in task_dir.iterdir() if p.name.isdigit()]
        except Exception:
            continue
        for tid in tids:
            text = read_text(task_dir / tid / "stat")
            if not text:
                continue
            try:
                after = text.rsplit(")", 1)[1].split()
                utime = int(after[11])
                stime = int(after[12])
                processor = int(after[36])
            except Exception:
                continue
            values[(pid, int(tid))] = (utime + stime, processor)
    return values


def scan_gpu_fds(pids):
    found = {}
    for pid in pids:
        fdinfo = Path("/proc", str(pid), "fdinfo")
        try:
            files = list(fdinfo.iterdir())
        except Exception:
            continue
        names = []
        for item in files:
            if "drm-engine" in read_text(item):
                names.append(item.name)
        if names:
            found[pid] = names
    return found


def gpu_stats(pids, cache):
    counters = {}
    for pid in pids:
        fdinfo = Path("/proc", str(pid), "fdinfo")
        for name in cache.get(pid, []):
            item = fdinfo / name
            text = read_text(item)
            if "drm-engine" not in text:
                continue
            for line in text.splitlines():
                if not line.startswith("drm-engine-"):
                    continue
                name, _, raw = line.partition(":")
                if "capacity" in name:
                    continue
                raw = raw.strip()
                if not raw.endswith(" ns"):
                    continue
                try:
                    value = int(raw[:-3])
                except ValueError:
                    continue
                key = (pid, name[11:])
                counters[key] = counters.get(key, 0) + value
    return counters


def has_nvidia_fd(pids):
    for pid in pids:
        fd_dir = Path("/proc", str(pid), "fd")
        try:
            fds = list(fd_dir.iterdir())
        except Exception:
            continue
        for fd in fds:
            try:
                target = os.readlink(fd)
            except Exception:
                continue
            if "/dev/nvidia" in target:
                return True
    return False


def nvidia_util():
    try:
        out = subprocess.run(
            ["nvidia-smi", "--query-gpu=utilization.gpu",
             "--format=csv,noheader,nounits"],
            capture_output=True, text=True, timeout=2).stdout
        first = out.splitlines()[0].strip()
        return max(0.0, min(100.0, float(first)))
    except Exception:
        return 0.0


def emit(payload):
    sys.stdout.write(json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + "\n")
    sys.stdout.flush()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--interval", type=float, default=0.8)
    parser.add_argument("--count", type=int, default=0)
    args = parser.parse_args()
    interval = max(0.2, min(5.0, args.interval))
    total = max(1, TOTAL_CPUS)

    prev_threads = {}
    prev_gpu = {}
    prev_time = None
    prev_pid = -1
    sent = 0
    tree_cache = []
    tree_cache_at = -999.0
    gpu_cache = {}
    gpu_cache_at = -999.0
    nvidia_cached = False
    nvidia_cache_at = -999.0

    while True:
        pid, klass, title = active_window()
        now = time.monotonic()
        if pid != prev_pid or now - tree_cache_at > 4.0:
            mapping = children_map()
            tree_cache = process_tree(pid, mapping)
            tree_cache_at = now
            gpu_cache = {}
            gpu_cache_at = -999.0
            nvidia_cache_at = -999.0
        pids = tree_cache
        threads = thread_stats(pids)
        if now - gpu_cache_at > 4.0:
            gpu_cache = scan_gpu_fds(pids)
            gpu_cache_at = now
        gpu = gpu_stats(pids, gpu_cache)

        cores = 0
        cpu = 0.0
        gpu_load = 0.0
        if prev_time is not None and pid == prev_pid and pid > 0:
            dt = max(0.001, now - prev_time)
            delta_ticks = 0
            active_cores = set()
            for key, (ticks, processor) in threads.items():
                old = prev_threads.get(key)
                if old is None:
                    continue
                delta = ticks - old[0]
                if delta <= 0:
                    continue
                delta_ticks += delta
                active_cores.add(processor)
            cores = len(active_cores)
            cpu = min(100.0, delta_ticks / (dt * CLK_TCK) * 100.0)
            delta_gpu = 0
            for key, value in gpu.items():
                old = prev_gpu.get(key)
                if old is not None and value > old:
                    delta_gpu += value - old
            gpu_load = min(100.0, delta_gpu / (dt * 1_000_000_000.0) * 100.0)
            # The proprietary NVIDIA driver often exposes no per-process DRM
            # engine counters. If this process has an NVIDIA fd, fall back to
            # the GPU utilization reported by nvidia-smi.
            if gpu_load <= 0.0:
                if now - nvidia_cache_at > 4.0:
                    nvidia_cached = has_nvidia_fd(pids)
                    nvidia_cache_at = now
                if nvidia_cached:
                    gpu_load = nvidia_util()

        emit({
            "pid": pid,
            "class": klass,
            "title": title,
            "cores": cores,
            "totalCores": total,
            "coreRatio": round(min(1.0, cores / total), 4),
            "cpu": round(cpu, 2),
            "cpuRatio": round(cpu / 100.0, 4),
            "gpu": round(gpu_load, 2),
            "gpuRatio": round(gpu_load / 100.0, 4),
            "gpuActive": gpu_load > 0.0,
        })

        sent += 1
        if args.count and sent >= args.count:
            return
        prev_threads = threads
        prev_gpu = gpu
        prev_time = now
        prev_pid = pid
        time.sleep(interval)


if __name__ == "__main__":
    main()
