"""Modell und Sprache kommen aus Jane (GSettings io.janeway.device.diktat), settings.json nur ohne Jane.

Je Fall ein eigener Prozess: GLib liest GSETTINGS_SCHEMA_DIR nur beim ersten Zugriff.
"""
import os
import shutil
import subprocess
import sys
import tempfile
import textwrap
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")

SCHEMA = """<?xml version="1.0" encoding="UTF-8"?>
<schemalist>
  <schema id="io.janeway.device.diktat" path="/io/janeway/device/diktat/">
    <key name="modell" type="s"><default>'small'</default></key>
    <key name="sprache" type="s"><default>'de'</default></key>
  </schema>
</schemalist>
"""

PROBE = textwrap.dedent("""
    import importlib.util, json, os, sys
    sys.path.insert(0, {root!r})
    spec = importlib.util.spec_from_file_location("jt_dictate", os.path.join({root!r}, "jt-dictate.py"))
    engine = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(engine)
    engine.CONFIG_FILE = {config!r}
    s = engine.Settings()
    print(json.dumps([s.get("model"), s.get("language")]))
""")


def probe(schema_dir):
    with tempfile.TemporaryDirectory() as tmp:
        config = os.path.join(tmp, "settings.json")
        with open(config, "w") as f:
            f.write('{"model": "tiny", "language": "en"}')
        env = dict(os.environ, GSETTINGS_BACKEND="memory", GSETTINGS_SCHEMA_DIR=schema_dir, XDG_DATA_DIRS=tmp)
        out = subprocess.run([sys.executable, "-c", PROBE.format(root=ROOT, config=config)],
                             env=env, capture_output=True, text=True, check=True)
        return out.stdout.strip().splitlines()[-1]


@unittest.skipIf(shutil.which("glib-compile-schemas") is None, "glib-compile-schemas fehlt")
class GsettingsTest(unittest.TestCase):
    def setUp(self):
        try:
            import dbus.service  # noqa: F401
            from gi.repository import GLib, Notify  # noqa: F401
        except (ImportError, ValueError):
            self.skipTest("dbus/gi nicht verfuegbar")

    def test_jane_gewinnt_ueber_die_datei(self):
        with tempfile.TemporaryDirectory() as d:
            with open(os.path.join(d, "io.janeway.device.diktat.gschema.xml"), "w") as f:
                f.write(SCHEMA)
            subprocess.run(["glib-compile-schemas", d], check=True)
            self.assertEqual(probe(d), '["small", "de"]')

    def test_ohne_jane_gilt_die_datei(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(probe(d), '["tiny", "en"]')


if __name__ == "__main__":
    unittest.main()
