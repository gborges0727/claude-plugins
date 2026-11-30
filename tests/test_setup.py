"""Runs scripts/setup.sh against a temporary home and checks what it writes.

The script writes ~/.claude/gborges-standard.json for the hooks and the
'attribution' key in ~/.claude/settings.json. These tests cover both
writers, the preservation of entries the script does not own, and a second
run landing on the same result.
"""

import json
import os
import subprocess
import unittest
from pathlib import Path
import tempfile

SCRIPT = Path(__file__).resolve().parent.parent / "plugins" / "gborges-standard" / "scripts" / "setup.sh"


def run_setup(home, *flags):
    env = dict(os.environ, HOME=str(home))
    return subprocess.run(
        ["bash", str(SCRIPT), *flags],
        env=env, capture_output=True, text=True, stdin=subprocess.DEVNULL,
    )


class SetupWrites(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def settings(self):
        return json.loads((self.home / ".claude" / "settings.json").read_text())

    def hook_config(self):
        return json.loads((self.home / ".claude" / "gborges-standard.json").read_text())

    def test_attribution_off_by_default_writes_the_empty_key(self):
        result = run_setup(self.home, "--fable", "on")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("using attribution=off", result.stderr)
        self.assertEqual(
            self.settings()["attribution"],
            {"commit": "", "pr": "", "sessionUrl": False},
        )

    def test_attribution_keeps_the_other_settings_keys(self):
        claude_dir = self.home / ".claude"
        claude_dir.mkdir()
        (claude_dir / "settings.json").write_text(
            '{"model": "opus", "permissions": {"allow": ["Bash(ls *)"]}, '
            '"attribution": {"commit": "Made by a robot"}}\n'
        )
        result = run_setup(self.home, "--fable", "on", "--attribution", "off")
        self.assertEqual(result.returncode, 0, result.stderr)
        settings = self.settings()
        self.assertEqual(settings["model"], "opus")
        self.assertEqual(settings["permissions"], {"allow": ["Bash(ls *)"]})
        self.assertEqual(settings["attribution"], {"commit": "", "pr": "", "sessionUrl": False})

    def test_attribution_on_deletes_the_key(self):
        run_setup(self.home, "--fable", "on", "--attribution", "off")
        result = run_setup(self.home, "--fable", "on", "--attribution", "on")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn("attribution", self.settings())

    def test_attribution_starts_over_when_settings_is_not_json(self):
        claude_dir = self.home / ".claude"
        claude_dir.mkdir()
        (claude_dir / "settings.json").write_text("not json\n")
        result = run_setup(self.home, "--fable", "on")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(list(self.settings()), ["attribution"])

    def test_writes_only_the_fable_key(self):
        result = run_setup(self.home, "--fable", "off", "--attribution", "off")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.hook_config(), {"fable": False})
        self.assertEqual(
            sorted(p.name for p in (self.home / ".claude").iterdir()),
            ["gborges-standard.json", "settings.json"],
        )

    def test_fable_defaults_to_on_without_a_terminal(self):
        result = run_setup(self.home, "--attribution", "off")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("using fable=on", result.stderr)
        self.assertEqual(self.hook_config(), {"fable": True})

    def test_keeps_other_keys_in_the_hook_config(self):
        claude_dir = self.home / ".claude"
        claude_dir.mkdir()
        (claude_dir / "gborges-standard.json").write_text('{"fable": true, "note": "kept"}\n')
        result = run_setup(self.home, "--fable", "off", "--attribution", "off")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.hook_config(), {"fable": False, "note": "kept"})

    def test_second_run_lands_on_the_same_files(self):
        flags = ("--fable", "off", "--attribution", "off")
        run_setup(self.home, *flags)
        first = (self.hook_config(), self.settings())
        run_setup(self.home, *flags)
        self.assertEqual((self.hook_config(), self.settings()), first)


if __name__ == "__main__":
    unittest.main()
