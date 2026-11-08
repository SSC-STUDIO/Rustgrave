"""Review API regression tests: temporary project and random localhost port only."""
import importlib.util
import json
from pathlib import Path
import tempfile
import threading
import unittest
from concurrent.futures import ThreadPoolExecutor
from unittest.mock import patch
from urllib.error import HTTPError
from urllib.request import Request, urlopen


SPEC = importlib.util.spec_from_file_location(
    "review_server", Path(__file__).resolve().parents[1] / "tools" / "review_server.py")
review_server = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(review_server)


class ReviewServerTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        (self.root / "review").mkdir()
        self.path = self.root / "review" / "marks-export.json"
        self.initial = {"app": "rustgrave-asset-review", "version": 2,
                        "marks": {"assets/hero.png": {"cat": "rework", "note": "人工标记"},
                                  "assets/boss.png": {"cat": "direct"}}}
        self.path.write_text(json.dumps(self.initial, ensure_ascii=False))
        self.server = review_server.ReviewServer(("127.0.0.1", 0), str(self.root))
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        self.url = f"http://127.0.0.1:{self.server.server_port}"

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.thread.join()
        self.temp.cleanup()

    def request(self, path="/load-marks", data=None):
        request = Request(self.url + path, data=json.dumps(data).encode() if data is not None else None,
                          headers={"Content-Type": "application/json"})
        try:
            with urlopen(request, timeout=5) as response:
                return response.status, json.load(response)
        except HTTPError as response:
            with response:
                return response.code, json.load(response)

    def test_opening_and_refreshing_are_read_only_with_stable_revision(self):
        before = self.path.read_bytes(), self.path.stat().st_mtime_ns
        _, first = self.request()
        _, second = self.request()
        self.assertEqual(first["marks"], self.initial["marks"])
        self.assertEqual(first["revision"], second["revision"])
        self.assertEqual(before, (self.path.read_bytes(), self.path.stat().st_mtime_ns))
        self.assertFalse((self.root / "review" / "marks-backups").exists())

    def test_old_client_and_stale_client_cannot_overwrite_marks(self):
        _, original = self.request()
        for base in (None, "stale"):
            payload = {"marks": {"preset.png": {"cat": "discard"}}}
            if base is not None:
                payload["baseRevision"] = base
            code, reply = self.request("/save-marks", payload)
            self.assertEqual(code, 409)
            self.assertEqual(reply["revision"], original["revision"])
            self.assertEqual(reply["marks"], self.initial["marks"])
        self.assertEqual(json.loads(self.path.read_bytes()), self.initial)

    def test_incremental_update_preserves_other_marks_and_backs_up_exact_bytes(self):
        previous = self.path.read_bytes()
        _, original = self.request()
        code, reply = self.request("/save-marks", {"baseRevision": original["revision"],
                                  "changes": {"assets/hero.png": {"cat": "direct", "note": "完成"}}})
        self.assertEqual(code, 200)
        _, saved = self.request()
        self.assertEqual(saved["marks"]["assets/boss.png"], {"cat": "direct"})
        self.assertEqual(saved["marks"]["assets/hero.png"]["note"], "完成")
        self.assertNotEqual(reply["revision"], original["revision"])
        backups = list((self.root / "review" / "marks-backups").glob("*.json"))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_bytes(), previous)
        self.assertFalse(list((self.root / "review").glob(".marks-*.tmp")))

    def test_same_revision_allows_only_one_concurrent_writer(self):
        _, original = self.request()
        def save(i):
            return self.request("/save-marks", {"baseRevision": original["revision"],
                                "changes": {f"new-{i}.png": {"cat": "direct"}}})[0]
        with ThreadPoolExecutor(max_workers=2) as pool:
            codes = list(pool.map(save, range(2)))
        self.assertEqual(sorted(codes), [200, 409])
        self.assertEqual(len(json.loads(self.path.read_bytes())["marks"]), 3)

    def test_failed_atomic_replace_preserves_original_and_backup(self):
        previous = self.path.read_bytes()
        _, original = self.request()
        with patch.object(review_server.os, "replace", side_effect=OSError("disk write failed")):
            code, _ = self.request("/save-marks", {"baseRevision": original["revision"],
                                  "changes": {"assets/hero.png": {"cat": "direct"}}})
        self.assertEqual(code, 500)
        self.assertEqual(self.path.read_bytes(), previous)
        self.assertEqual(next((self.root / "review" / "marks-backups").glob("*.json")).read_bytes(), previous)
        self.assertFalse(list((self.root / "review").glob(".marks-*.tmp")))

    def test_invalid_saved_file_is_never_replaced_with_empty_marks(self):
        self.path.write_bytes(b"{broken")
        self.assertEqual(self.request()[0], 500)
        self.assertEqual(self.request("/save-marks", {"baseRevision": "anything", "changes": {}})[0], 500)
        self.assertEqual(self.path.read_bytes(), b"{broken")

    def test_empty_change_is_noop_and_explicit_deletion_is_versioned(self):
        _, original = self.request()
        previous = self.path.read_bytes()
        code, reply = self.request("/save-marks", {"baseRevision": original["revision"], "changes": {}})
        self.assertEqual(code, 200)
        self.assertEqual(reply["revision"], original["revision"])
        self.assertEqual(previous, self.path.read_bytes())
        self.request("/save-marks", {"baseRevision": original["revision"], "changes": {"assets/hero.png": None}})
        self.assertNotIn("assets/hero.png", json.loads(self.path.read_bytes())["marks"])


if __name__ == "__main__":
    unittest.main()
