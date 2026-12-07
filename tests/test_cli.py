import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TMP = tempfile.TemporaryDirectory(prefix="wse-test-")
CONFIG = Path(TMP.name) / "config"
APP = Path(TMP.name) / "app"
(CONFIG / "effects").mkdir(parents=True, exist_ok=True)
for eid in ("fire", "ripple", "glow"):
    (CONFIG / "effects" / eid).mkdir(parents=True, exist_ok=True)
    (CONFIG / "effects" / eid / "effect.qml").write_text("import QtQuick\nItem {}\n")
    (CONFIG / "effects" / eid / "effect.json").write_text(
        json.dumps({"id": eid, "name": eid, "description": "test", "accent": "#ffffff"}))

os.environ["WINDOW_EFFECTS_CONFIG_DIR"] = str(CONFIG)
os.environ["WINDOW_EFFECTS_HOME"] = str(APP)
os.environ["WINDOW_EFFECTS_TEMPLATES"] = str(ROOT / "templates")

spec = importlib.util.spec_from_loader(
    "wse_cli",
    importlib.machinery.SourceFileLoader("wse_cli", str(ROOT / "bin" / "window-effects")),
)
wse = importlib.util.module_from_spec(spec)
spec.loader.exec_module(wse)


class ConfigTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        wse.rescan()

    def test_defaults_exist(self):
        for key in ("enabled", "effect", "position", "brightness", "clarity",
                    "density", "opacity", "thickness", "speed", "padding",
                    "fps", "keyboard", "mic", "playback"):
            self.assertIn(key, wse.DEFAULTS)

    def test_parse_values(self):
        self.assertEqual(wse.parse_value("brightness", "1.25"), 1.25)
        self.assertTrue(wse.parse_value("enabled", "on"))
        self.assertFalse(wse.parse_value("playback", "off"))
        self.assertEqual(wse.parse_value("fps", "90"), 90)
        with self.assertRaises(ValueError):
            wse.parse_value("brightness", "99")
        with self.assertRaises(ValueError):
            wse.parse_value("position", "diagonal")

    def test_save_and_load(self):
        cfg = wse.load_config()
        cfg["effect"] = "fire"
        wse.save_config(cfg)
        loaded = wse.load_config()
        self.assertEqual(loaded["effect"], "fire")
        self.assertEqual(loaded["version"], 1)

    def test_rescan_makes_catalog(self):
        catalog = wse.rescan()
        ids = [e["id"] for e in catalog["effects"]]
        self.assertIn("fire", ids)
        self.assertTrue(wse.CATALOG_PATH.exists())

    def test_effect_ids(self):
        self.assertIn("ripple", wse.effect_ids())

    def test_unknown_setting(self):
        with self.assertRaises(ValueError):
            wse.parse_value("nope", "1")


class AssetTest(unittest.TestCase):
    def test_builtin_effect_files(self):
        for eid in ("fire", "ripple", "glow"):
            folder = ROOT / "effects" / eid
            self.assertTrue((folder / "effect.qml").is_file())
            self.assertTrue((folder / "shader.frag").is_file())
            qsb = folder / "shader.frag.qsb"
            self.assertTrue(qsb.is_file())
            self.assertGreater(qsb.stat().st_size, 500)

    def test_shader_contract(self):
        for eid in ("fire", "ripple", "glow"):
            text = (ROOT / "effects" / eid / "shader.frag").read_text()
            for token in ("#version 310 es", "qt_Matrix", "qt_Opacity",
                          "layout(std140", "fragColor", "uWinPos", "uWinSize"):
                self.assertIn(token, text)

    def test_effect_qml_contract(self):
        text = (ROOT / "templates" / "effect.qml").read_text()
        for token in ("property real time", "property vector2d windowPos",
                      "property vector2d windowSize", "property vector4d edges",
                      "fragmentShader: \"shader.frag.qsb\""):
            self.assertIn(token, text)

    def test_audio_helper(self):
        helper = ROOT / "build" / "wse-audio"
        if not helper.is_file():
            self.skipTest("audio helper not built")
        help_run = subprocess.run([str(helper), "--help"], capture_output=True, text=True)
        self.assertEqual(help_run.returncode, 0)
        empty = subprocess.run([str(helper)], capture_output=True, text=True)
        self.assertEqual(empty.returncode, 2)


if __name__ == "__main__":
    unittest.main()
