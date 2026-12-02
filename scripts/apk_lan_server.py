#!/usr/bin/env python3
"""
Ephemeral 1-file HTTP server for sideloading Agentic-Telemetry.apk over local Wi-Fi.
Serves ONLY GET /Agentic-Telemetry.apk, returns 404 elsewhere, and auto-exits after timeout.
"""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
import socket
import sys
import threading

DEFAULT_APK_PATH = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "Agentic-Telemetry.apk",
)
APK_PATH = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_APK_PATH
TIMEOUT_SEC = int(sys.argv[2]) if len(sys.argv) > 2 else 600


def detect_lan_ip():
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("192.0.2.1", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:
        return "127.0.0.1"


class SingleApkHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path not in ("/Agentic-Telemetry.apk", "/"):
            self.send_response(404)
            self.end_headers()
            return
        if not os.path.exists(APK_PATH):
            self.send_response(404)
            self.end_headers()
            return
        size = os.path.getsize(APK_PATH)
        self.send_response(200)
        self.send_header("Content-Type", "application/vnd.android.package-archive")
        self.send_header("Content-Disposition", 'attachment; filename="Agentic-Telemetry.apk"')
        self.send_header("Content-Length", str(size))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        with open(APK_PATH, "rb") as f:
            while True:
                chunk = f.read(65536)
                if not chunk:
                    break
                self.wfile.write(chunk)

    def log_message(self, format, *args):
        pass


def main():
    server = ThreadingHTTPServer(("0.0.0.0", 0), SingleApkHandler)
    port = server.server_address[1]
    ip = detect_lan_ip()
    url = f"http://{ip}:{port}/Agentic-Telemetry.apk"
    print(json.dumps({"url": url, "port": port, "timeout_sec": TIMEOUT_SEC}), flush=True)
    threading.Timer(TIMEOUT_SEC, server.shutdown).start()
    try:
        server.serve_forever()
    finally:
        server.server_close()


if __name__ == "__main__":
    main()
