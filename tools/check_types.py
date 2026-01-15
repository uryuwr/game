"""Detect GDScript variables that rely on inferred Variant typing."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import Iterable, List, Sequence, Tuple
import re

VAR_PATTERN = re.compile(
    r"^\s*(?:@[\w\(\)\.,\s\"']+\s+)*?(?:static\s+)?var\s+[A-Za-z_]\w*\s*:=\s*"
)
SKIP_FOLDERS = {".git", ".godot"}

Violation = Tuple[Path, int, str]


def _collect_gd_files(root: Path) -> Iterable[Path]:
    for path in sorted(root.rglob("*.gd")):
        rel_parts: Sequence[str] = path.relative_to(root).parts
        if any(part in SKIP_FOLDERS for part in rel_parts):
            continue
        yield path


def _line_has_violation(line: str) -> bool:
    stripped = line.split("#", 1)[0]
    return bool(VAR_PATTERN.search(stripped))


def find_violations(root: Path) -> List[Violation]:
    violations: List[Violation] = []
    for gd_file in _collect_gd_files(root):
        try:
            lines = gd_file.read_text(encoding="utf-8").splitlines()
        except UnicodeDecodeError:
            continue
        for idx, raw in enumerate(lines, start=1):
            if _line_has_violation(raw):
                violations.append((gd_file.relative_to(root), idx, raw.strip()))
    return violations


def main() -> int:
    parser = argparse.ArgumentParser(description="Check for untyped `:=` variable declarations in GDScript.")
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parents[1],
        help="Project root to scan (defaults to repository root).",
    )
    args = parser.parse_args()

    root_path: Path = args.root.resolve()
    if not root_path.exists():
        print(f"Root path {root_path} does not exist.", file=sys.stderr)
        return 2

    violations = find_violations(root_path)
    if not violations:
        print("All GDScript files use explicit type annotations.")
        return 0

    print("Found inferred variable declarations that require explicit typing:\n")
    for rel_path, line_no, snippet in violations:
        print(f"- {rel_path}:{line_no}: {snippet}")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
