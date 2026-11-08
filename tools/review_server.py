#!/usr/bin/env python3
"""Asset review server with versioned reads and conflict-safe mark updates.

    python3 tools/review_server.py [port]
"""
from __future__ import annotations

import hashlib
import http.server
import json
import os
from pathlib import Path
import socketserver
import sys
import tempfile
import threading
import time
from urllib.parse import urlsplit

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def read_marks(root: str) -> tuple[dict, str, bytes | None]:
    path = Path(root) / "review" / "marks-export.json"
    raw = path.read_bytes() if path.exists() else None
    data = json.loads(raw) if raw is not None else {"marks": {}}
    if not isinstance(data, dict):
        raise ValueError("saved document must be an object")
    marks = data.get("marks")
    if not isinstance(marks, dict):
        raise ValueError("saved marks must be an object")
    canonical = json.dumps(marks, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    revision = hashlib.sha256(canonical.encode("utf-8")).hexdigest()
    return data, revision, raw


def validate_marks(marks: object, *, changes: bool = False) -> dict:
    if not isinstance(marks, dict):
        raise ValueError("marks/changes must be an object")
    for path, mark in marks.items():
        if not isinstance(path, str) or not path:
            raise ValueError("mark paths must be nonempty strings")
        if not isinstance(mark, dict) and not (changes and mark is None):
            raise ValueError("each mark must be an object (or null for a deletion)")
    return marks


class ReviewServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    allow_reuse_address = True
    daemon_threads = True

    def __init__(self, address: tuple, root: str = ROOT):
        self.root = root
        self.marks_lock = threading.Lock()
        super().__init__(address, Handler)


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, request, client_address, server):
        super().__init__(request, client_address, server, directory=server.root)

    def _json(self, code: int, payload: dict) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self) -> None:  # noqa: N802
        if urlsplit(self.path).path != "/save-marks":
            self._json(404, {"ok": False})
            return
        try:
            n = int(self.headers.get("Content-Length", "0"))
            raw = self.rfile.read(n)
            data = json.loads(raw)
            if not isinstance(data, dict):
                raise ValueError("request must be an object")
            field = "changes" if "changes" in data else "marks"
            update = validate_marks(data.get(field), changes=field == "changes")
        except Exception as exc:  # noqa: BLE001
            self._json(400, {"ok": False, "error": str(exc)})
            return
        try:
            with self.server.marks_lock:
                saved, revision, previous = read_marks(self.server.root)
                if data.get("baseRevision") != revision:
                    self._json(409, {"ok": False, "error": "revision_conflict",
                                     "revision": revision, "marks": saved["marks"]})
                    return
                marks = dict(saved["marks"]) if field == "changes" else dict(update)
                if field == "changes":
                    for path, mark in update.items():
                        if mark is None:
                            marks.pop(path, None)
                        else:
                            marks[path] = mark
                if marks != saved["marks"]:
                    folder = Path(self.server.root) / "review"
                    folder.mkdir(parents=True, exist_ok=True)
                    if previous is not None:
                        backups = folder / "marks-backups"
                        backups.mkdir(exist_ok=True)
                        (backups / f"{time.time_ns()}-{revision}.json").write_bytes(previous)
                    payload = {**saved, "app": "rustgrave-asset-review", "version": 3,
                               "syncedAt": data.get("syncedAt"), "mode": data.get("mode", "series"),
                               "marks": marks}
                    tmp = None
                    try:
                        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=folder,
                                                         prefix=".marks-", suffix=".tmp", delete=False) as f:
                            tmp = f.name
                            json.dump(payload, f, ensure_ascii=False, indent=1)
                            f.flush()
                            os.fsync(f.fileno())
                        os.replace(tmp, folder / "marks-export.json")
                    finally:
                        if tmp is not None and os.path.exists(tmp):
                            os.unlink(tmp)
                    _, revision, _ = read_marks(self.server.root)
                self._json(200, {"ok": True, "marks": len(marks), "revision": revision})
        except (OSError, ValueError) as exc:
            self._json(500, {"ok": False, "error": str(exc)})

    def do_GET(self) -> None:  # noqa: N802
        path = urlsplit(self.path).path
        if path in ("/load-marks", "/marks-count"):
            try:
                with self.server.marks_lock:
                    saved, revision, _ = read_marks(self.server.root)
                payload = {"ok": True, "revision": revision,
                           "marks": saved["marks"] if path == "/load-marks" else len(saved["marks"])}
                self._json(200, payload)
            except (OSError, ValueError) as exc:
                self._json(500, {"ok": False, "error": str(exc)})
            return
        super().do_GET()

    def log_message(self, *args) -> None:
        pass


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else int(os.environ.get("PORT", "8731"))
    with ReviewServer(("127.0.0.1", port)) as httpd:
        print(f"review server: http://127.0.0.1:{port}/review/index.html")
        httpd.serve_forever()
