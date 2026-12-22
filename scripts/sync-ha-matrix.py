#!/usr/bin/env python3
from __future__ import annotations

import argparse
from dataclasses import dataclass
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import re
import sys
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

NIXHUB_ENDPOINT = "https://search.devbox.sh/v2/pkg?name=home-assistant"
GITHUB_COMMIT_ENDPOINT = "https://api.github.com/repos/NixOS/nixpkgs/commits/{branch}"
NIXPKGS_HA_DEFAULT_NIX = (
    "https://raw.githubusercontent.com/NixOS/nixpkgs/{rev}/pkgs/servers/home-assistant/default.nix"
)
SEMVER_RE = re.compile(r"^(\d{4})\.(\d+)\.(\d+)$")
HASS_VERSION_RE = re.compile(r'hassVersion\s*=\s*"([^"]+)"')


@dataclass(frozen=True)
class MatrixEntry:
    label: str
    ha_version: str | None
    nixpkgs_rev: str

    def to_dict(self) -> dict[str, str | None]:
        return {
            "label": self.label,
            "haVersion": self.ha_version,
            "nixpkgsRev": self.nixpkgs_rev,
        }


def build_headers(for_github: bool = False) -> dict[str, str]:
    headers = {"User-Agent": "nix-hassle-sync-ha-matrix"}
    if not for_github:
        return headers

    headers["Accept"] = "application/vnd.github+json"
    token = os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN")
    if token:
        headers["Authorization"] = f"Bearer {token}"
    return headers


def fetch_text(url: str, for_github: bool = False, timeout: int = 30) -> str:
    headers = build_headers(for_github=for_github)
    req = Request(url, headers=headers)
    try:
        with urlopen(req, timeout=timeout) as resp:
            return resp.read().decode("utf-8")
    except HTTPError as exc:
        # retry unauthenticated when a repo-scoped fine-grained PAT is rejected on a public repo
        if for_github and exc.code == 403 and "Authorization" in headers:
            fallback_headers = {k: v for k, v in headers.items() if k != "Authorization"}
            with urlopen(Request(url, headers=fallback_headers), timeout=timeout) as resp:
                return resp.read().decode("utf-8")
        raise


def fetch_json(url: str, for_github: bool = False, timeout: int = 30) -> Any:
    return json.loads(fetch_text(url, for_github=for_github, timeout=timeout))


def parse_version_tuple(version: str) -> tuple[int, int, int] | None:
    match = SEMVER_RE.match(version.strip())
    if not match:
        return None
    return int(match.group(1)), int(match.group(2)), int(match.group(3))


def select_commit_hash(release: dict[str, Any]) -> str | None:
    platforms = release.get("platforms")
    if not isinstance(platforms, list):
        return None

    fallback: str | None = None
    for platform in platforms:
        if not isinstance(platform, dict):
            continue
        commit_hash = platform.get("commit_hash")
        if not isinstance(commit_hash, str) or not commit_hash:
            continue
        if platform.get("system") == "x86_64-linux":
            return commit_hash
        if fallback is None:
            fallback = commit_hash
    return fallback


def collect_monthly_entries(payload: dict[str, Any], months: int) -> list[MatrixEntry]:
    releases = payload.get("releases")
    if not isinstance(releases, list):
        raise ValueError("nixhub response did not contain a releases list")

    latest_by_minor: dict[tuple[int, int], tuple[tuple[int, int, int], str, str]] = {}
    for release in releases:
        if not isinstance(release, dict):
            continue
        version = release.get("version")
        if not isinstance(version, str):
            continue
        parsed = parse_version_tuple(version)
        if parsed is None:
            continue
        commit_hash = select_commit_hash(release)
        if commit_hash is None:
            continue

        minor_key = (parsed[0], parsed[1])
        existing = latest_by_minor.get(minor_key)
        if existing is None or parsed > existing[0]:
            latest_by_minor[minor_key] = (parsed, version, commit_hash)

    sorted_minors = sorted(latest_by_minor.keys(), reverse=True)[:months]
    entries: list[MatrixEntry] = []
    for minor_key in sorted_minors:
        _, version, commit_hash = latest_by_minor[minor_key]
        label = f"ha-{minor_key[0]}.{minor_key[1]}"
        entries.append(
            MatrixEntry(
                label=label,
                ha_version=version,
                nixpkgs_rev=commit_hash,
            )
        )
    return entries


def resolve_stable_entry(branch: str) -> MatrixEntry:
    commit_url = GITHUB_COMMIT_ENDPOINT.format(branch=branch)
    commit_data = fetch_json(commit_url, for_github=True)
    sha = commit_data.get("sha")
    if not isinstance(sha, str) or not sha:
        raise ValueError(f"github commit response for {branch} missing sha")

    ha_version: str | None = None
    try:
        nix_text = fetch_text(NIXPKGS_HA_DEFAULT_NIX.format(rev=sha))
        match = HASS_VERSION_RE.search(nix_text)
        if match:
            ha_version = match.group(1)
    except (HTTPError, URLError, OSError) as exc:
        print(
            f"warning: could not read home-assistant version for {branch} ({sha[:12]}): {exc}",
            file=sys.stderr,
        )

    return MatrixEntry(label=branch, ha_version=ha_version, nixpkgs_rev=sha)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Sync Home Assistant nixpkgs matrix entries from NixHub and a stable nixpkgs branch.",
    )
    parser.add_argument(
        "--months",
        type=int,
        default=6,
        help="Number of distinct YYYY.M Home Assistant minor releases to keep (default: 6).",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("ci/ha-matrix.json"),
        help="Output JSON file path (default: ci/ha-matrix.json).",
    )
    parser.add_argument(
        "--stable-branch",
        default="nixos-26.11",
        help="Stable nixpkgs branch to resolve via GitHub API (default: nixos-26.11).",
    )
    parser.add_argument(
        "--include-stable",
        action=argparse.BooleanOptionalAction,
        default=True,
        help="Include the configured stable nixpkgs branch entry (default: enabled).",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Print generated JSON to stdout without writing the output file.",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)

    if args.months < 1:
        parser.error("--months must be at least 1")

    try:
        nixhub_payload = fetch_json(NIXHUB_ENDPOINT)
        entries = collect_monthly_entries(nixhub_payload, args.months)
        if args.include_stable:
            entries.append(resolve_stable_entry(args.stable_branch))
    except (HTTPError, URLError, ValueError, json.JSONDecodeError) as exc:
        print(f"error: failed to sync Home Assistant matrix: {exc}", file=sys.stderr)
        return 1

    output_payload = {
        "generatedAt": datetime.now(timezone.utc).date().isoformat(),
        "entries": [entry.to_dict() for entry in entries],
    }
    rendered = json.dumps(output_payload, indent=2) + "\n"

    if args.dry_run:
        sys.stdout.write(rendered)
        return 0

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(rendered, encoding="utf-8")
    print(f"wrote {len(entries)} matrix entries to {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
