#!/usr/bin/env python3
from __future__ import annotations

import argparse
from dataclasses import dataclass
import difflib
import json
from pathlib import Path
import platform
import re
import subprocess
import sys
from typing import Any

SECTION_HEADING = "## packaged subsets"
SUBSET_ORDER: tuple[str, ...] = (
    "integrations",
    "lovelace",
    "pythonPackages",
    "themes",
    "blueprints",
)
BLUEPRINT_DOMAINS: tuple[str, ...] = ("automation", "script", "template")
ROW_RE = re.compile(r"^\|\s*`(?P<attr>[^`]+)`\s*\|\s*`(?P<version>[^`]+)`\s*\|\s*(?P<desc>.+?)\s*\|$")
UNFREE_SUFFIX_RE = re.compile(r"\s*\(unfree:\s*`[^`]+`\)\s*$")

NIX_EVAL_APPLY = """
lp:
let
  licenseLabel =
    drv:
    let
      raw = drv.meta.license or null;
      unfreeItems =
        if builtins.isList raw then
          builtins.filter (l: if builtins.isAttrs l then !(l.free or true) else true) raw
        else
          [ ];
      first =
        if builtins.isList raw then
          if unfreeItems != [ ] then
            builtins.head unfreeItems
          else if raw != [ ] then
            builtins.head raw
          else
            null
        else
          raw;
    in
    if builtins.isAttrs first then
      first.shortName or first.spdxId or "unfree"
    else if builtins.isString first then
      first
    else
      "unfree";

  inspect = subset: attr: drv: {
    inherit subset attr;
    version = drv.version or "";
    description = drv.meta.description or "";
    unfree = drv.meta.unfree or false;
    license = licenseLabel drv;
  };

  mapFlat =
    subset: set:
    builtins.attrValues (
      builtins.mapAttrs (name: drv: inspect subset "${subset}.${name}" drv) (
        builtins.removeAttrs set [ "recurseForDerivations" ]
      )
    );

  mapBlueprints =
    blueprints:
    builtins.concatLists (
      map (
        domain:
        builtins.attrValues (
          builtins.mapAttrs (name: drv: inspect "blueprints" "blueprints.${domain}.${name}" drv) (
            builtins.removeAttrs (blueprints.${domain} or { }) [ "recurseForDerivations" ]
          )
        )
      ) [ "automation" "script" "template" ]
    );
in
  mapFlat "integrations" lp.integrations
  ++ mapFlat "lovelace" lp.lovelace
  ++ mapFlat "pythonPackages" lp.pythonPackages
  ++ mapFlat "themes" lp.themes
  ++ mapBlueprints lp.blueprints
"""


@dataclass(frozen=True)
class PackageEntry:
    subset: str
    attr: str
    version: str
    description: str
    unfree: bool
    license: str


def detect_repo_root() -> Path:
    cwd = Path.cwd().resolve()
    for candidate in (cwd, *cwd.parents):
        if (candidate / "flake.nix").is_file():
            return candidate
    return cwd


def detect_system() -> str:
    machine = platform.machine().lower()
    if machine in {"aarch64", "arm64"}:
        return "aarch64-linux"
    return "x86_64-linux"


def markdown_cell(value: str) -> str:
    cleaned = " ".join(value.split()).rstrip(".")
    return re.sub(r"(?<!\\)\|", r"\\|", cleaned)


def format_default_description(raw: str, unfree: bool, license_name: str) -> str:
    desc = markdown_cell(raw)
    if desc:
        words = desc.split(" ", 1)
        first = words[0]
        # lowercase ordinary capitalized sentence openings while preserving acronyms and mixed-case names
        if len(first) > 1 and first[0].isupper() and first[1:].islower():
            first = first.lower()
            desc = first if len(words) == 1 else f"{first} {words[1]}"
    return apply_unfree_suffix(desc, unfree, license_name)


def apply_unfree_suffix(desc: str, unfree: bool, license_name: str) -> str:
    base = UNFREE_SUFFIX_RE.sub("", desc).strip()
    if unfree:
        return f"{base} (unfree: `{markdown_cell(license_name)}`)" if base else f"(unfree: `{markdown_cell(license_name)}`)"
    return base


def section_bounds(text: str) -> tuple[int, int]:
    heading = re.search(rf"(?m)^{re.escape(SECTION_HEADING)}[ \t]*$", text)
    if heading is None:
        raise RuntimeError(f"could not find {SECTION_HEADING!r} heading in readme")

    next_heading = re.search(r"(?m)^## .+$", text[heading.end() :])
    end = len(text) if next_heading is None else heading.end() + next_heading.start()
    return heading.start(), end


def parse_existing_descriptions(section_text: str) -> dict[str, str]:
    descriptions: dict[str, str] = {}
    for line in section_text.splitlines():
        match = ROW_RE.match(line.strip())
        if not match:
            continue
        descriptions[match.group("attr")] = match.group("desc").strip()
    return descriptions


def evaluate_packages(repo_root: Path, system: str) -> list[PackageEntry]:
    attr = f"path:{repo_root}#legacyPackages.{system}"
    proc = subprocess.run(
        ["nix", "eval", "--json", attr, "--apply", NIX_EVAL_APPLY],
        cwd=repo_root,
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"failed to evaluate {attr}:\n{proc.stderr.strip()}")

    raw_items: Any = json.loads(proc.stdout)
    if not isinstance(raw_items, list):
        raise ValueError(f"expected JSON list from {attr}")

    entries: list[PackageEntry] = []
    for item in raw_items:
        if not isinstance(item, dict):
            continue
        entries.append(
            PackageEntry(
                subset=str(item["subset"]),
                attr=str(item["attr"]),
                version=str(item.get("version") or ""),
                description=str(item.get("description") or ""),
                unfree=bool(item.get("unfree", False)),
                license=str(item.get("license") or "unfree"),
            )
        )
    return entries


def blueprint_sort_key(entry: PackageEntry) -> tuple[int, str]:
    parts = entry.attr.split(".", 2)
    domain = parts[1] if len(parts) >= 2 else ""
    try:
        domain_idx = BLUEPRINT_DOMAINS.index(domain)
    except ValueError:
        domain_idx = len(BLUEPRINT_DOMAINS)
    return (domain_idx, entry.attr)


def render_packaged_subsets(
    entries: list[PackageEntry],
    existing_descriptions: dict[str, str],
    refresh_descriptions: bool,
) -> str:
    by_subset: dict[str, list[PackageEntry]] = {subset: [] for subset in SUBSET_ORDER}
    for entry in entries:
        if entry.subset in by_subset:
            by_subset[entry.subset].append(entry)

    lines: list[str] = [SECTION_HEADING]
    for subset in SUBSET_ORDER:
        subset_entries = by_subset[subset]
        if not subset_entries:
            continue

        if subset == "blueprints":
            subset_entries.sort(key=blueprint_sort_key)
        else:
            subset_entries.sort(key=lambda item: item.attr)

        lines.extend(
            [
                "",
                f"### `{subset}`",
                "",
                "| attribute | version | description |",
                "| --- | --- | --- |",
            ]
        )

        for entry in subset_entries:
            existing = existing_descriptions.get(entry.attr)
            if existing and not refresh_descriptions:
                desc = apply_unfree_suffix(existing, entry.unfree, entry.license)
            else:
                desc = format_default_description(entry.description, entry.unfree, entry.license)
            version = markdown_cell(entry.version)
            lines.append(f"| `{entry.attr}` | `{version}` | {desc} |")

    return "\n".join(lines)


def sync_readme(
    repo_root: Path,
    readme_path: Path,
    system: str,
    refresh_descriptions: bool,
    check_only: bool,
) -> tuple[bool, str]:
    original = readme_path.read_text(encoding="utf-8")
    start, end = section_bounds(original)
    existing_descriptions = parse_existing_descriptions(original[start:end])
    entries = evaluate_packages(repo_root, system)
    rendered = render_packaged_subsets(
        entries=entries,
        existing_descriptions=existing_descriptions,
        refresh_descriptions=refresh_descriptions,
    )
    suffix = "\n\n" if end < len(original) else "\n"
    updated = original[:start] + rendered + suffix + original[end:]
    changed = updated != original

    if changed and not check_only:
        readme_path.write_text(updated, encoding="utf-8")

    diff = ""
    if changed:
        diff = "".join(
            difflib.unified_diff(
                original.splitlines(keepends=True),
                updated.splitlines(keepends=True),
                fromfile=f"{readme_path.name} (current)",
                tofile=f"{readme_path.name} (expected)",
            )
        )
    return changed, diff


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Synchronize the packaged subsets tables in readme.md from flake outputs.",
    )
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=None,
        help="Repository root directory (default: auto-detected from flake.nix).",
    )
    parser.add_argument(
        "--readme",
        type=Path,
        default=None,
        help="Path to readme.md (default: <repo-root>/readme.md).",
    )
    parser.add_argument(
        "--system",
        default=None,
        help="Nix system string (default: detected host Linux system).",
    )
    parser.add_argument(
        "--refresh-descriptions",
        action="store_true",
        help="Regenerate all package descriptions from meta.description instead of preserving existing rows.",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="Exit with status 1 if readme.md is out of date instead of modifying it.",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve() if args.repo_root else detect_repo_root()
    readme_path = args.readme.resolve() if args.readme else repo_root / "readme.md"
    system = args.system or detect_system()

    try:
        changed, diff = sync_readme(
            repo_root=repo_root,
            readme_path=readme_path,
            system=system,
            refresh_descriptions=args.refresh_descriptions,
            check_only=args.check,
        )
    except Exception as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1

    if args.check:
        if changed:
            sys.stderr.write(diff)
            print("error: readme.md is out of sync; run `nix run .#sync-readme`", file=sys.stderr)
            return 1
        print(f"{readme_path.name} is up to date")
        return 0

    if changed:
        print(f"updated {readme_path}")
    else:
        print(f"{readme_path.name} is already up to date")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
