"""Times each program on one input file. Usage: python3 -I bench.py INPUT RUNS NAME=PROGRAM..."""
import os
import statistics
import subprocess
import sys
import time

path, runs = sys.argv[1], int(sys.argv[2])
size = os.path.getsize(path)
print(f"input: {size} bytes, {runs} runs each")
print("program\tmin_s\tmedian_s\tMB_per_s\toutput")
for pair in sys.argv[3:]:
    name, program = pair.split("=", 1)
    times, output = [], b""
    for _ in range(runs):
        with open(path, "rb") as source:
            start = time.perf_counter()
            child = subprocess.Popen(program.split(), stdin=source, stdout=subprocess.PIPE, env={"LC_ALL": "C"})
            output = b" ".join(child.stdout.read().split())
            status = child.wait()
            times.append(time.perf_counter() - start)
        if status != 0:
            sys.exit(f"{name} ended with status {status}")
    best = min(times)
    print(f"{name}\t{best:.3f}\t{statistics.median(times):.3f}\t{size / best / 1e6:.0f}\t{output.decode()}")
