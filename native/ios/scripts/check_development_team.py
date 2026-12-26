#!/usr/bin/env python3
"""Check that the generated and committed projects sign with the Pux team."""
import contextlib
import io
import os
import pathlib
import re
import tempfile

import generate_xcodeproj as generator

TEAM = "2J2LYH5QBS"


def check(label, path):
    text = pathlib.Path(path).read_text(encoding="utf-8")
    signed = [s for s in re.findall(r"buildSettings = \{(.*?)\n\t\t\t\};", text, re.S) if "CODE_SIGN_STYLE" in s]
    # PuxCore, Pux, NotificationService and PuxTests, each Debug and Release.
    assert len(signed) == 8, f"{label}: expected 8 signed configurations, found {len(signed)}"
    for settings in signed:
        assert f"DEVELOPMENT_TEAM = {TEAM};" in settings, f"{label}: a configuration lacks team {TEAM}"
        assert "CODE_SIGN_STYLE = Automatic;" in settings, f"{label}: signing is not automatic"


check("committed project", generator.PBX_PATH)
with tempfile.TemporaryDirectory() as tmp:
    generator.PBX_PATH = os.path.join(tmp, "project.pbxproj")
    with contextlib.redirect_stdout(io.StringIO()):
        generator.generate()
    check("generator output", generator.PBX_PATH)
print(f"ok: generated and committed projects use team {TEAM}")
