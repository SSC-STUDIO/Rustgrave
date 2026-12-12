"""Run with python -m unittest discover -s tools/art -p test_review_texture_style.py."""
import hashlib
import json
import tempfile
import unittest
from pathlib import Path

from PIL import Image

import review_texture_style as review


class TextureReviewTest(unittest.TestCase):
    def test_only_compare_matching_actions(self):
        rows = [dict(path=f"assets/characters/knight/run_{i}.png", group="actor",
                     luma=20 if i != 2 else 88, saturation=15, issues=[]) for i in range(5)]
        rows.append(dict(rows[0], path="assets/characters/knight/hit_0.png", luma=200, issues=[]))
        review.check_sequences(rows)
        self.assertEqual([r["issues"] for r in rows], [[], [], ["luma"], [], [], []])

    def test_padding_and_non_color_maps_do_not_pollute_color_stats(self):
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp) / "source.png"
            raw = Image.new("RGBA", (8, 6), (255, 0, 0, 0))
            raw.putpixel((0, 0), (64, 64, 64, 255))
            raw.save(p)
            row, _ = review.inspect(p, Path("assets/characters/walk_1.png"), {})
            self.assertEqual((row["luma"], row["saturation"]), (64, 0))
            for path in ["luts/palette.png", "mat_nrm.png", "mat_rgh.png", "hd/fx/ash.png", "ui/map.png"]:
                row, _ = review.inspect(p, Path(path), {})
                self.assertNotIn("luma", row)

    def test_offline_report_is_read_only_and_survives_bad_files(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "assets").mkdir()
            (root / "tools").mkdir()
            name = "assets/a&b.png"
            Image.new("RGBA", (4, 4)).save(root / name)
            before = hashlib.sha256((root / name).read_bytes()).hexdigest()
            (root / "assets/broken.jpg").write_bytes(b"broken")
            (root / "tools/unify_manifest.json").write_text(json.dumps({name: {"processed_sha256": "old"}}))
            rows = review.report(root, root / "out")
            self.assertEqual(rows[0]["issues"], ["hash_changed", "empty"])
            self.assertEqual(rows[1]["issues"], ["unreadable"])
            self.assertEqual(hashlib.sha256((root / name).read_bytes()).hexdigest(), before)
            self.assertIn("a&amp;b.png", (root / "out/index.html").read_text(encoding="utf-8"))
            self.assertEqual(json.loads((root / "out/inventory.json").read_text())["items"], rows)
