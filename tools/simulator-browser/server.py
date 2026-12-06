#!/usr/bin/env python3
"""Small authenticated HTTP bridge to a single iOS Simulator via Facebook idb."""

from __future__ import annotations

import base64
import hmac
import json
import os
import subprocess
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

HOST = "127.0.0.1"
PORT = 8765
PASSWORD = os.environ.get("SIMULATOR_WEB_PASSWORD", "")
UDID = os.environ.get("IDB_UDID", "")
BUNDLE_ID = "com.rihiii.physicspuzzle"
PAGE = Path(__file__).with_name("index.html")
DEVICE_LOCK = threading.Lock()
SCREEN_SCALE_X = 1.0
SCREEN_SCALE_Y = 1.0

if len(PASSWORD) < 20:
    raise SystemExit("SIMULATOR_WEB_PASSWORD must contain at least 20 characters.")
if not UDID:
    raise SystemExit("IDB_UDID is required.")


def run_idb(arguments: list[str], timeout: int = 25) -> subprocess.CompletedProcess[str]:
    environment = os.environ.copy()
    environment["IDB_UDID"] = UDID
    return subprocess.run(
        ["idb", *arguments],
        check=True,
        capture_output=True,
        text=True,
        timeout=timeout,
        env=environment,
    )


def load_screen_scale() -> tuple[float, float]:
    description = json.loads(run_idb(["describe", "--json"]).stdout)
    dimensions = description.get("screen_dimensions") or description.get("screenDimensions") or {}
    pixel_width = float(dimensions.get("width", 0))
    pixel_height = float(dimensions.get("height", 0))
    point_width = float(dimensions.get("width_points", dimensions.get("widthPoints", 0)))
    point_height = float(dimensions.get("height_points", dimensions.get("heightPoints", 0)))
    density = float(dimensions.get("density", 0))
    if point_width <= 0 and density > 0:
        point_width = pixel_width / density
    if point_height <= 0 and density > 0:
        point_height = pixel_height / density
    if min(pixel_width, pixel_height, point_width, point_height) <= 0:
        raise RuntimeError("idb did not return valid Simulator screen dimensions.")
    return pixel_width / point_width, pixel_height / point_height


class Handler(BaseHTTPRequestHandler):
    server_version = "PhysicsPuzzleSimulator/1.0"

    def log_message(self, _format: str, *_args: object) -> None:
        # Avoid writing request credentials or user interaction data to the log.
        return

    def authorized(self) -> bool:
        header = self.headers.get("Authorization", "")
        if not header.startswith("Basic "):
            return False
        try:
            decoded = base64.b64decode(header[6:], validate=True).decode("utf-8")
        except (ValueError, UnicodeDecodeError):
            return False
        username, separator, password = decoded.partition(":")
        return (
            separator == ":"
            and hmac.compare_digest(username, "simulator")
            and hmac.compare_digest(password.encode("utf-8"), PASSWORD.encode("utf-8"))
        )

    def require_auth(self) -> bool:
        if self.authorized():
            return True
        self.send_response(401)
        self.send_header("WWW-Authenticate", 'Basic realm="Physics Puzzle Simulator", charset="UTF-8"')
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        return False

    def send_bytes(self, status: int, content_type: str, body: bytes) -> None:
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(body)

    def send_json(self, status: int, payload: dict[str, object]) -> None:
        self.send_bytes(
            status,
            "application/json; charset=utf-8",
            json.dumps(payload).encode("utf-8"),
        )

    def do_GET(self) -> None:
        route = urlparse(self.path).path
        if route == "/healthz":
            self.send_bytes(200, "text/plain; charset=utf-8", b"ok")
            return
        if not self.require_auth():
            return

        if route in ("/", "/index.html"):
            try:
                self.send_bytes(200, "text/html; charset=utf-8", PAGE.read_bytes())
            except OSError:
                self.send_json(500, {"ok": False, "error": "Browser page is unavailable."})
            return

        if route == "/api/screenshot":
            temporary_path = None
            try:
                with DEVICE_LOCK:
                    with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as temporary:
                        temporary_path = temporary.name
                    run_idb(["screenshot", temporary_path])
                    image_bytes = Path(temporary_path).read_bytes()
                self.send_bytes(200, "image/png", image_bytes)
            except (subprocess.SubprocessError, OSError) as error:
                self.send_json(503, {"ok": False, "error": f"Screenshot failed: {type(error).__name__}"})
            finally:
                if temporary_path:
                    try:
                        os.unlink(temporary_path)
                    except OSError:
                        pass
            return

        self.send_json(404, {"ok": False, "error": "Not found."})

    def do_POST(self) -> None:
        if not self.require_auth():
            return
        route = urlparse(self.path).path
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if length <= 0 or length > 8192:
                self.send_json(400, {"ok": False, "error": "Invalid request size."})
                return
            payload = json.loads(self.rfile.read(length))
        except (ValueError, json.JSONDecodeError):
            self.send_json(400, {"ok": False, "error": "Invalid JSON."})
            return

        try:
            with DEVICE_LOCK:
                if route == "/api/gesture":
                    values = [float(payload[key]) for key in ("x1", "y1", "x2", "y2")]
                    if any(value < 0 or value > 10000 for value in values):
                        self.send_json(400, {"ok": False, "error": "Gesture coordinates are out of range."})
                        return
                    # Browser coordinates are screenshot pixels; idb HID coordinates are points.
                    point_values = [
                        values[0] / SCREEN_SCALE_X,
                        values[1] / SCREEN_SCALE_Y,
                        values[2] / SCREEN_SCALE_X,
                        values[3] / SCREEN_SCALE_Y,
                    ]
                    x1, y1, x2, y2 = (str(round(value)) for value in point_values)
                    distance = ((float(x2) - float(x1)) ** 2 + (float(y2) - float(y1)) ** 2) ** 0.5
                    if distance < 4:
                        run_idb(["ui", "tap", x1, y1])
                    else:
                        run_idb(["ui", "swipe", x1, y1, x2, y2], timeout=30)
                    self.send_json(200, {"ok": True})
                    return

                if route == "/api/control":
                    action = payload.get("action")
                    if action == "launch":
                        run_idb(["launch", BUNDLE_ID])
                    elif action == "home":
                        run_idb(["ui", "button", "HOME"])
                    else:
                        self.send_json(400, {"ok": False, "error": "Unknown action."})
                        return
                    self.send_json(200, {"ok": True})
                    return
        except (KeyError, TypeError, ValueError):
            self.send_json(400, {"ok": False, "error": "Invalid gesture payload."})
            return
        except subprocess.TimeoutExpired:
            self.send_json(504, {"ok": False, "error": "Simulator command timed out."})
            return
        except subprocess.CalledProcessError as error:
            self.send_json(503, {"ok": False, "error": "Simulator control command failed."})
            return

        self.send_json(404, {"ok": False, "error": "Not found."})


if __name__ == "__main__":
    SCREEN_SCALE_X, SCREEN_SCALE_Y = load_screen_scale()
    print(
        f"Simulator bridge ready (screen scale {SCREEN_SCALE_X:.2f}x{SCREEN_SCALE_Y:.2f}) "
        f"on {HOST}:{PORT}",
        flush=True,
    )
    ThreadingHTTPServer((HOST, PORT), Handler).serve_forever()
