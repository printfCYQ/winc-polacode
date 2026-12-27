"""Tests for scripts/validate.py: the real repository plus synthetic fixtures."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))

import validate  # noqa: E402


GOOD_MANIFEST = {
    "$schema": "https://winc.si/schema/plugin.schema.json",
    "manifestVersion": 1,
    "type": "declarative",
    "license": "MIT",
    "id": "demo.plugin",
    "name": "Demo",
    "version": "1.0.0",
    "winc": ">=0.3.978",
    "contributes": {
        "commands": [
            {
                "id": "run",
                "title": "Run",
                "command": {"macos": "sh", "linux": "sh", "windows": "powershell"},
                "args": ["${file:path}"],
                "in": "background",
            }
        ],
        "buttons": [{"command": "demo.plugin.run", "where": "toolbar", "icon": "icons/run.svg"}],
    },
}


def make_plugin(root: Path, manifest: dict, *, files: dict[str, str] | None = None) -> Path:
    pdir = root / "plugins" / "demo"
    pdir.mkdir(parents=True, exist_ok=True)
    (pdir / "plugin.json").write_text(json.dumps(manifest), encoding="utf-8")
    (pdir / "LICENSE").write_text("MIT", encoding="utf-8")
    (pdir / "README.md").write_text("Demo plugin.", encoding="utf-8")
    icons = pdir / "icons"
    icons.mkdir(exist_ok=True)
    (icons / "run.svg").write_text("<svg/>", encoding="utf-8")
    for relative, content in (files or {}).items():
        target = pdir / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content, encoding="utf-8")
    return pdir


class RealRepositoryTests(unittest.TestCase):
    def test_repository_plugins_pass_validation(self):
        self.assertEqual(validate.collect_errors(ROOT), [])


class FixtureTests(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        make_plugin(self.root, GOOD_MANIFEST)

    def tearDown(self):
        self._tmp.cleanup()

    def test_valid_plugin_passes(self):
        self.assertEqual(validate.collect_errors(self.root), [])

    def test_missing_license_file_is_reported(self):
        (self.root / "plugins" / "demo" / "LICENSE").unlink()
        self.assertTrue(any("missing LICENSE" in e for e in validate.collect_errors(self.root)))

    def test_invalid_json_is_reported(self):
        pdir = self.root / "plugins" / "demo"
        (pdir / "plugin.json").write_text("{ not json", encoding="utf-8")
        self.assertTrue(any("invalid JSON" in e for e in validate.collect_errors(self.root)))

    def test_missing_referenced_icon_is_reported(self):
        (self.root / "plugins" / "demo" / "icons" / "run.svg").unlink()
        self.assertTrue(any("missing referenced icon" in e for e in validate.collect_errors(self.root)))

    def test_winc_env_prefix_is_rejected(self):
        bad = json.loads(json.dumps(GOOD_MANIFEST))
        bad["contributes"]["commands"][0]["env"] = {"WINC_HOME": "/tmp"}
        make_plugin(self.root, bad, files={"README.md": "rewrite"})
        self.assertTrue(any("reserved environment" in e for e in validate.collect_errors(self.root)))

    def test_duplicate_ids_are_reported(self):
        make_plugin(self.root, GOOD_MANIFEST)
        # make_plugin always writes to plugins/demo; move first copy aside.
        (self.root / "plugins" / "demo").rename(self.root / "plugins" / "demo-one")
        make_plugin(self.root, GOOD_MANIFEST)
        errors = validate.collect_errors(self.root)
        self.assertTrue(any("duplicate plugin id" in e for e in errors))


if __name__ == "__main__":
    unittest.main()
