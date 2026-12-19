"""Writes input.txt: 256 MB of made-up words, from a fixed seed. Usage: python3 -I make-input.py"""
import random

random.seed(20261219)
letters = "etaoinshrdlucmfwypvbgkqjxz"
out = []
size = 0
while size < 16 * 1024 * 1024:
    words = []
    for _ in range(random.randint(0, 14)):
        words.append("".join(random.choices(letters, weights=range(26, 0, -1), k=random.randint(1, 11))))
    sep = random.choice([" ", " ", " ", "  ", "\t"])
    line = sep.join(words) + random.choice(["\n", "\n", "\n", "\r\n"])
    out.append(line)
    size += len(line)
block = "".join(out).encode()
with open("input.txt", "wb") as file:
    for _ in range(16):
        file.write(block)
