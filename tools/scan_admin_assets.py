# -*- coding: utf-8 -*-
"""Scan admin_app Dart for asset path references vs pubspec.yaml flutter.assets.

Assets are typically gitignored; this script only reports what must be copied
manually into admin_app/assets (and fonts).

Usage:
  python tools/scan_admin_assets.py
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LIB = ROOT / "lib"
PUBSPEC = ROOT / "pubspec.yaml"

# Common asset string literals and helpers.
ASSET_RE = re.compile(
    r"""['"]((?:assets|fonts)/[^'"]+)['"]"""
)
PKG_ASSET_RE = re.compile(
    r"""AssetImage\(\s*['"]([^'"]+)['"]"""
)


def pubspec_asset_entries() -> list[str]:
    text = PUBSPEC.read_text(encoding="utf-8")
    # naive: lines under flutter: assets: / fonts:
    entries: list[str] = []
    in_flutter = False
    in_assets = False
    for line in text.splitlines():
        if re.match(r"^flutter:\s*$", line):
            in_flutter = True
            continue
        if in_flutter and re.match(r"^[a-zA-Z]", line):
            # next top-level key
            if not line.startswith(" "):
                break
        if in_flutter and re.match(r"^\s+assets:\s*$", line):
            in_assets = True
            continue
        if in_assets:
            m = re.match(r"^\s+-\s+(.+)$", line)
            if m:
                entries.append(m.group(1).strip().strip("'\""))
            elif re.match(r"^\s+[a-zA-Z]", line) and not line.strip().startswith("#"):
                in_assets = False
    # also fonts asset: paths
    for m in re.finditer(r"asset:\s*([^\s#]+)", text):
        entries.append(m.group(1).strip().strip("'\""))
    return entries


def referenced_assets() -> set[str]:
    found: set[str] = set()
    for path in LIB.rglob("*.dart"):
        text = path.read_text(encoding="utf-8", errors="ignore")
        for m in ASSET_RE.finditer(text):
            found.add(m.group(1).split("?")[0])
        for m in PKG_ASSET_RE.finditer(text):
            p = m.group(1)
            if p.startswith("assets/") or p.startswith("fonts/"):
                found.add(p)
    return found


def main() -> int:
    refs = sorted(referenced_assets())
    declared = pubspec_asset_entries()
    print(f"Referenced asset-like paths in lib/: {len(refs)}")
    for p in refs:
        exists = (ROOT / p).exists()
        print(f"  {'OK ' if exists else 'MISS'}  {p}")

    print()
    print(f"pubspec flutter assets/fonts entries: {len(declared)}")
    for p in declared:
        exists = (ROOT / p).exists()
        print(f"  {'OK ' if exists else 'MISS'}  {p}")

    # Bundled vs server-proxied: SmartImage remotes assets/images & assets/games
    bundled = [
        p
        for p in refs
        if p.startswith("assets/app_icons/") or p.startswith("fonts/")
    ]
    print()
    print("Likely must-bundle locally (app_icons + fonts):")
    for p in sorted(set(bundled)):
        print(f"  {'OK ' if (ROOT / p).exists() else 'MISS'}  {p}")

    missing_bundle = [p for p in bundled if not (ROOT / p).exists()]
    if missing_bundle:
        print()
        print("COPY THESE MANUALLY (gitignored sources from pages/):")
        for p in missing_bundle:
            print(f"  {p}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
