"""Controlled monitoring load: allocate 64 MiB and use CPU for 120 seconds."""

import time


payload = bytearray(64 * 1024 * 1024)
deadline = time.monotonic() + 120
counter = 0

while time.monotonic() < deadline:
    counter = (counter + 1) % 1_000_003

print(f"load test completed: bytes={len(payload)}, counter={counter}")
