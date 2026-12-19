#!/usr/bin/env python3
"""Repair corrupt Unity Screenmanager resolutions saved in Wine's user.reg.

When a macOS display disconnects or rearranges while a Rapsodo Unity game runs
(or exits) under Wine/CrossOver, Unity can persist a degenerate window size such
as 1x1 (dword:00000001) with Screenmanager Resolution Use Native = 0 under
Software\\Rapsodo\\<Game> (or Software\\Rapsodo Studios\\<Game>).

On every subsequent launch, URP volumetric clouds (EnviroVolumetricCloudsModule)
halves that width to 0 and throws:
  ArgumentException: RenderTextureDesc width must be greater than zero
leaving the game stuck on a blank white screen with audio until user.reg is fixed.

Run only when wineserver is stopped for the target prefix (otherwise wineserver
overwrites user.reg from memory when it exits).

Usage:
  fix_unity_resolution.py [--check] <user.reg> [...]

Exit codes:
  0  no corrupt resolutions found (or repaired successfully)
  1  with --check, one or more corrupt resolutions were found
"""

import os
import re
import sys
import tempfile

MIN_WIDTH = 320
MIN_HEIGHT = 240
SAFE_WIDTH = 1920
SAFE_HEIGHT = 1080
DEFAULT_USE_NATIVE_KEY = "Screenmanager Resolution Use Native_h1405027254"

SECTION_RE = re.compile(r"^\[(Software\\\\Rapsodo(?: Studios)?\\\\[^\]]+)\]", re.IGNORECASE)
WIDTH_RE = re.compile(r'^("(Screenmanager Resolution Width_h\d+)")=dword:([0-9a-fA-F]+)\s*$')
HEIGHT_RE = re.compile(r'^("(Screenmanager Resolution Height_h\d+)")=dword:([0-9a-fA-F]+)\s*$')
NATIVE_RE = re.compile(r'^("(Screenmanager Resolution Use Native_h\d+)")=dword:([0-9a-fA-F]+)\s*$')


def _repair_lines(lines):
    """Inspect and repair corrupt Unity resolutions in user.reg lines.

    Returns (new_lines, findings) where findings is a list of
    (section_name, old_width, old_height) tuples.
    """
    sections = []
    cur = None
    for idx, line in enumerate(lines):
        if line.startswith("["):
            m = SECTION_RE.match(line)
            if m:
                cur = {
                    "name": m.group(1).replace("\\\\", "\\"),
                    "w": None,
                    "h": None,
                    "native": None,
                }
                sections.append(cur)
            else:
                cur = None
            continue
        if cur is None:
            continue
        m = WIDTH_RE.match(line)
        if m:
            cur["w"] = (idx, m.group(1), int(m.group(3), 16))
            continue
        m = HEIGHT_RE.match(line)
        if m:
            cur["h"] = (idx, m.group(1), int(m.group(3), 16))
            continue
        m = NATIVE_RE.match(line)
        if m:
            cur["native"] = (idx, m.group(1), int(m.group(3), 16))

    findings = []
    replacements = {}
    insertions = {}

    for sec in sections:
        w_info = sec["w"]
        h_info = sec["h"]
        w_val = w_info[2] if w_info is not None else None
        h_val = h_info[2] if h_info is not None else None

        w_bad = w_val is not None and w_val < MIN_WIDTH
        h_bad = h_val is not None and h_val < MIN_HEIGHT
        if not (w_bad or h_bad):
            continue

        findings.append((sec["name"], w_val, h_val))
        anchor = None
        if w_info is not None:
            idx, key_quoted, _ = w_info
            eol = "\r\n" if lines[idx].endswith("\r\n") else "\n"
            replacements[idx] = f"{key_quoted}=dword:{SAFE_WIDTH:08x}{eol}"
            anchor = idx
        if h_info is not None:
            idx, key_quoted, _ = h_info
            eol = "\r\n" if lines[idx].endswith("\r\n") else "\n"
            replacements[idx] = f"{key_quoted}=dword:{SAFE_HEIGHT:08x}{eol}"
            anchor = idx
        if sec["native"] is not None:
            idx, key_quoted, _ = sec["native"]
            eol = "\r\n" if lines[idx].endswith("\r\n") else "\n"
            replacements[idx] = f"{key_quoted}=dword:00000001{eol}"
        elif anchor is not None:
            eol = "\r\n" if lines[anchor].endswith("\r\n") else "\n"
            insertions[anchor] = f'"{DEFAULT_USE_NATIVE_KEY}"=dword:00000001{eol}'

    if not findings:
        return lines, []

    out = []
    for idx, line in enumerate(lines):
        out.append(replacements.get(idx, line))
        if idx in insertions:
            out.append(insertions[idx])
    return out, findings


def process_file(path, check_only=False):
    if not os.path.isfile(path):
        return []
    with open(path, "r", encoding="utf-8", errors="surrogateescape") as f:
        lines = f.readlines()

    new_lines, findings = _repair_lines(lines)
    if not findings or check_only:
        return findings

    st = os.stat(path)
    parent = os.path.dirname(os.path.abspath(path))
    fd, tmp_path = tempfile.mkstemp(prefix=".user.reg.", dir=parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8", errors="surrogateescape") as f:
            f.writelines(new_lines)
        os.chmod(tmp_path, st.st_mode & 0o777)
        os.replace(tmp_path, path)
    except Exception:
        try:
            os.unlink(tmp_path)
        except OSError:
            pass
        raise
    return findings


def _fmt_dim(val):
    return "?" if val is None else str(val)


def main(argv):
    check_only = False
    paths = []
    for arg in argv:
        if arg == "--check":
            check_only = True
        elif arg in ("-h", "--help"):
            print("usage: fix_unity_resolution.py [--check] <user.reg> [...]")
            return 0
        else:
            paths.append(arg)

    if not paths:
        print("usage: fix_unity_resolution.py [--check] <user.reg> [...]", file=sys.stderr)
        return 2

    any_found = False
    for path in paths:
        findings = process_file(path, check_only=check_only)
        for sec_name, old_w, old_h in findings:
            any_found = True
            dims = f"{_fmt_dim(old_w)}x{_fmt_dim(old_h)}"
            if check_only:
                print(f"{sec_name}: corrupt saved resolution ({dims})")
            else:
                print(
                    f"Reset corrupt Unity resolution ({dims} -> {SAFE_WIDTH}x{SAFE_HEIGHT} native) "
                    f"for {sec_name}"
                )

    return 1 if (check_only and any_found) else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
