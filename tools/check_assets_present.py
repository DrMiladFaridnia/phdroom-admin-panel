# -*- coding: utf-8 -*-
"""Compare lib/ 'assets/...' string refs to files/dirs on disk. Exit 1 if any missing."""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LIB = ROOT / "lib"
ASSET_RE = re.compile(r"""['"](assets/[^'"]+)['"]""")


def is_prefix_literal(rel: str) -> bool:
    if "..." in rel:
        return True
    name = Path(rel).name
    return rel.endswith("/") or ("." not in name)


def exists(rel: str) -> bool:
    p = ROOT / rel
    if is_prefix_literal(rel):
        d = ROOT / rel.rstrip("/")
        if p.suffix:
            d = p.parent
        return d.is_dir()
    return p.is_file()


def main() -> int:
    refs: dict[str, list[str]] = {}
    for path in LIB.rglob("*.dart"):
        text = path.read_text(encoding="utf-8", errors="ignore")
        for m in ASSET_RE.finditer(text):
            rel = m.group(1).split("?")[0]
            refs.setdefault(rel, []).append(str(path.relative_to(ROOT)))

    missing = sorted(p for p in refs if not exists(p))
    present = sorted(p for p in refs if exists(p))

    print(f"unique_refs={len(refs)} present={len(present)} missing={len(missing)}")
    print("--- present ---")
    for p in present:
        kind = "DIR " if is_prefix_literal(p) else "FILE"
        print(f"  OK[{kind}]  {p}")
    print("--- missing ---")
    for p in missing:
        print(f"  MISS  {p}  (from {refs[p][0]})")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
