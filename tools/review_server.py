#!/usr/bin/env python3
"""Tiny static server for review/index.html with one POST endpoint:
POST /save-marks  -> writes review/marks-export.json (the reviewer's live marks).

    python3 tools/review_server.py [port]
"""
from __future__ import annotations

import http.server
import json
import os
import socketserver
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else int(os.environ.get("PORT", "8731"))


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a, **kw):
        super().__init__(*a, directory=ROOT, **kw)

    def _json(self, code: int, payload: dict) -> None:
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self) -> None:  # noqa: N802
        if not self.path.startswith("/save-marks"):
            self._json(404, {"ok": False})
            return
        try:
            n = int(self.headers.get("Content-Length", "0"))
            raw = self.rfile.read(n)
            data = json.loads(raw)
            marks = data.get("marks", data)
            if not isinstance(marks, dict):
                raise ValueError("marks must be an object")
        except Exception as exc:  # noqa: BLE001
            self._json(400, {"ok": False, "error": str(exc)})
            return
        out = os.path.join(ROOT, "review", "marks-export.json")
        tmp = out + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=1)
        os.replace(tmp, out)
        self._json(200, {"ok": True, "marks": len(marks)})

    def do_GET(self) -> None:  # noqa: N802
        if self.path.startswith("/marks-count"):
            out = os.path.join(ROOT, "review", "marks-export.json")
            n = 0
            if os.path.exists(out):
                try:
                    n = len(json.load(open(out, encoding="utf-8")).get("marks", {}))
                except Exception:
                    n = -1
            self._json(200, {"marks": n})
            return
        super().do_GET()

    def log_message(self, *args) -> None:
        pass


socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(("127.0.0.1", PORT), Handler) as httpd:
    print(f"review server: http://127.0.0.1:{PORT}/review/index.html")
    httpd.serve_forever()
