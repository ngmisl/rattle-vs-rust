"""Samples a program's peak resident memory (VmHWM) while it reads the input. Usage: python3 -I rss.py INPUT NAME=PROGRAM..."""
import subprocess
import sys
import time

for pair in sys.argv[2:]:
    name, program = pair.split("=", 1)
    with open(sys.argv[1], "rb") as source:
        child = subprocess.Popen(program.split(), stdin=source, stdout=subprocess.DEVNULL, env={"LC_ALL": "C"})
        peak = 0
        while child.poll() is None:
            try:
                for line in open(f"/proc/{child.pid}/status"):
                    if line.startswith("VmHWM:"):
                        peak = max(peak, int(line.split()[1]))
            except OSError:
                pass
            time.sleep(0.01)
    print(f"{name}\tpeak_rss_kb={peak}")
