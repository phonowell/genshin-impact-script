"""Run after building normal and small Release trees. Requires psutil."""
import random
import statistics
import subprocess
import time
from pathlib import Path

import psutil

root = Path(__file__).resolve().parent / "dist"
binary = "bin/Release/gis.exe"
hosts = {name: root / name / binary for name in ("normal", "small")}
hosts["ahk"] = root / "idle.exe"
for path in hosts.values():
    data = path.read_bytes()
    pe = int.from_bytes(data[60:64], "little")
    if data[pe:pe+6] != b"PE\0\0\x64\x86" or b"UPX0" in data[:4096]:
        raise ValueError(f"Expected unpacked Windows x64 executable: {path}")


def measure(path):
    start = time.perf_counter_ns()
    with subprocess.Popen([str(path), "--bench-idle"], stdout=subprocess.PIPE) as p:
        try:
            if p.stdout.readline().strip() != b"ready":
                raise RuntimeError(f"{path} failed to initialize")
            elapsed = (time.perf_counter_ns() - start) / 1e6
            time.sleep(0.05)
            return elapsed, psutil.Process(p.pid).memory_info().rss
        finally:
            if p.poll() is None:
                p.terminate()


if __name__ == "__main__":
    samples = {name: [] for name in hosts}
    rng = random.Random(42)
    for i in range(33):
        for name in rng.sample(list(hosts), len(hosts)):
            sample = measure(hosts[name])
            if i >= 3:
                samples[name].append(sample)
    print("host bytes median_ms p95_ms median_rss_KiB")
    for name, rows in samples.items():
        ms, rss = zip(*rows)
        print(name, hosts[name].stat().st_size, round(statistics.median(ms), 3),
              round(sorted(ms)[28], 3), statistics.median(rss) / 1024)
