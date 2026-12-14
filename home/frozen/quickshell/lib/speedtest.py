#!/usr/bin/env python3
"""Internet speed test for the WI-FI tab (system/SpeedTest.qml runs it, only when the button is pressed).

Usage: speedtest.py [seconds per direction] [megabyte cap per direction]

Measures against Cloudflare's speed servers: https://developers.cloudflare.com/network-quality/reference/measurement-endpoints/
Prints one flushed line per update:
  phase NAME      ping, down or up has started
  ping MS         round trip time
  down MBPS       download speed right now (every 0.4 s), then  downfinal MBPS  for the whole run
  up MBPS         the same for upload, then  upfinal MBPS
  used MB         data sent and received
  done            or  error TEXT
Only the Python standard library is used."""
import http.client
import os
import socket
import ssl
import sys
import threading
import time

# ---- settings (edit here) ----
SECONDS = float(sys.argv[1]) if len(sys.argv) > 1 else 8.0
CAP_BYTES = int(float(sys.argv[2]) * 1e6) if len(sys.argv) > 2 else 150_000_000
STREAMS = 4              # parallel connections: one stream rarely fills a fast link
WARMUP = 1.5             # seconds the final number ignores (a new connection starts slowly)
PING_HOST = "speed.cloudflare.com"
# t0 to t3 serve only /__down and /__up and keep parallel streams on separate connections
LOAD_HOSTS = [f"t{i}.speed.cloudflare.com" for i in range(STREAMS)]

CHUNK = 65536
DOWN_REQUEST = 25_000_000          # one download request; a new one starts when it ends
UP_REQUEST = CHUNK * 320           # one upload request (about 21 MB)


def say(*parts):
    print(*parts, flush=True)


def tls_context():
    # NixOS keeps its certificate bundle outside OpenSSL's default place, so look for it
    for path in (os.environ.get("SSL_CERT_FILE"), "/etc/ssl/certs/ca-certificates.crt", "/etc/ssl/certs/ca-bundle.crt"):
        if path and os.path.exists(path):
            return ssl.create_default_context(cafile=path)
    return ssl.create_default_context()


CONTEXT = tls_context()


def connect(host):
    return http.client.HTTPSConnection(host, timeout=6, context=CONTEXT)


class Meter:
    """Bytes moved by all streams, and whether the phase should go on."""

    def __init__(self, end):
        self.end = end
        self.bytes = 0
        self.error = None
        self.lock = threading.Lock()

    def add(self, n):
        with self.lock:
            self.bytes += n

    def live(self):
        return time.monotonic() < self.end and self.bytes < CAP_BYTES


def measure_ping():
    conn = connect(PING_HOST)
    times = []
    for _ in range(7):
        start = time.monotonic()
        conn.request("GET", "/__down?bytes=0")
        conn.getresponse().read()
        times.append((time.monotonic() - start) * 1000)
    conn.close()
    times = sorted(times[2:])          # the first two include setting up the connection
    return times[len(times) // 2]      # the median


def download(host, meter):
    try:
        conn = connect(host)
        while meter.live():
            conn.request("GET", f"/__down?bytes={DOWN_REQUEST}")
            resp = conn.getresponse()
            while meter.live():
                chunk = resp.read(CHUNK)
                if not chunk:
                    break
                meter.add(len(chunk))
        conn.close()                   # closing in the middle of a response is fine
    except Exception as e:
        meter.error = e


def upload(host, meter):
    try:
        conn = connect(host)
        block = bytes(CHUNK)
        while meter.live():
            conn.putrequest("POST", "/__up")
            conn.putheader("Content-Type", "application/octet-stream")
            conn.putheader("Content-Length", str(UP_REQUEST))
            conn.endheaders()
            sent = 0
            while sent < UP_REQUEST and meter.live():
                conn.send(block)
                sent += CHUNK
                meter.add(CHUNK)
            if sent >= UP_REQUEST:
                conn.getresponse().read()
        conn.close()
    except Exception as e:
        meter.error = e


def mbps(bytes0, t0, bytes1, t1):
    return (bytes1 - bytes0) * 8 / 1e6 / max(t1 - t0, 0.001)


def run_phase(name, worker):
    """Run the streams for SECONDS, print the live speed, return (final Mbit/s, bytes)."""
    start = time.monotonic()
    meter = Meter(start + SECONDS)
    threads = [threading.Thread(target=worker, args=(host, meter), daemon=True) for host in LOAD_HOSTS]
    for t in threads:
        t.start()
    samples = [(0.0, 0)]
    while meter.live() and any(t.is_alive() for t in threads):
        time.sleep(0.4)
        now = time.monotonic() - start
        samples.append((now, meter.bytes))
        recent = next(s for s in samples if s[0] >= now - 1.0)      # the last second or so
        say(name, f"{mbps(recent[1], recent[0], meter.bytes, now):.1f}")
    for t in threads:
        t.join(timeout=1.5)
    end = time.monotonic() - start
    if meter.bytes == 0:
        raise meter.error or RuntimeError("nothing was transferred")
    # the whole run without the first moments; a very short run (the cap hit early) uses all of it
    steady = next((s for s in samples if s[0] >= WARMUP and s[0] < end - 0.5), samples[0])
    return mbps(steady[1], steady[0], meter.bytes, end), meter.bytes


def describe(e):
    if isinstance(e, socket.gaierror):
        return "no name lookup (DNS)"
    if isinstance(e, (socket.timeout, TimeoutError)):
        return "timed out"
    if isinstance(e, ssl.SSLError):
        return "secure connection failed"
    if isinstance(e, OSError):
        return e.strerror or type(e).__name__
    return str(e) or type(e).__name__


def main():
    try:
        say("phase", "ping")
        say("ping", f"{measure_ping():.1f}")
        total = 0
        for name, worker in (("down", download), ("up", upload)):
            say("phase", name)
            speed, used = run_phase(name, worker)
            total += used
            say(name + "final", f"{speed:.1f}")
        say("used", f"{total / 1e6:.0f}")
        say("done")
    except Exception as e:
        say("error", describe(e))
        sys.exit(1)


if __name__ == "__main__":
    main()
