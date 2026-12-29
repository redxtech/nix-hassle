#!/usr/bin/env python3
from __future__ import annotations

import argparse
from dataclasses import asdict, dataclass
import json
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import sys
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.parse import quote
from urllib.request import Request, urlopen

GITHUB_RAW = "https://raw.githubusercontent.com"
VERSION_RE = re.compile(r'\bversion\s*=\s*"([^"]+)"\s*;')
OWNER_RE = re.compile(r'\bowner\s*=\s*"([^"]+)"\s*;')
REPO_RE = re.compile(r'\brepo\s*=\s*"([^"]+)"\s*;')
TAG_RE = re.compile(r'\btag\s*=\s*(?:"([^"]+)"|([A-Za-z0-9_.]+))\s*;')
REV_RE = re.compile(r'\brev\s*=\s*(?:"([^"]+)"|([A-Za-z0-9_.]+))\s*;')
FETCH_GITHUB_START_RE = re.compile(r"fetchFromGitHub\s*\{")
MIN_HA_ATTR_RE = re.compile(r'(minHomeAssistantVersion\s*=\s*")([^"]*)("\s*;)')
PASSTHRU_BLOCK_RE = re.compile(r"(passthru\s*=\s*\{\n)")
META_BLOCK_RE = re.compile(r"(^[ \t]*meta\s*=\s*\{)", re.MULTILINE)
UNSATISFIED_REQ_RE = re.compile(
    r"^(?:[^>\n]*>\s*)?\s*-\s+([A-Za-z0-9_.-]+)(?:\[[^\]]+\])?\s*(==|>=|~=|>)[\s]*([A-Za-z0-9_.+-]+)(?:,[^\s]+)?\s+not satisfied by version\b",
    re.MULTILINE,
)
NUMERIC_VERSION_RE = re.compile(r"^[vV]?(\d+(?:\.\d+)*)(?:[-.]?(a|b|rc)(\d*))?$")
PRERELEASE_STAGE_RANK = {"a": 0, "b": 1, "rc": 2}
UNSTABLE_DATE_RE = re.compile(r"^0-unstable-(\d{4}-\d{2}-\d{2})$")
BOT_AUTHOR_NAMES = {"github-actions[bot]"}
BOT_AUTHOR_EMAILS = {"41898282+github-actions[bot]@users.noreply.github.com"}


@dataclass(frozen=True)
class UpdateTarget:
    attr_path: str
    subset: str
    name: str
    version: str
    min_home_assistant_version: str | None
    nix_update_args: tuple[str, ...]
    use_github_releases: bool = True

    @classmethod
    def from_dict(cls, raw: dict[str, Any]) -> UpdateTarget:
        args = raw.get("nixUpdateArgs")
        parsed_args = tuple(str(item) for item in args) if isinstance(args, list) else ()
        min_ha = raw.get("minHomeAssistantVersion")
        use_gh_releases = raw.get("useGithubReleases")
        return cls(
            attr_path=str(raw["attrPath"]),
            subset=str(raw["subset"]),
            name=str(raw["name"]),
            version=str(raw["version"]),
            min_home_assistant_version=str(min_ha) if isinstance(min_ha, str) else None,
            nix_update_args=parsed_args,
            use_github_releases=True if use_gh_releases is None else bool(use_gh_releases),
        )


@dataclass
class TargetResult:
    attr_path: str
    subset: str
    name: str
    old_version: str
    new_version: str | None
    status: str
    build_passed: bool | None = None
    min_ha_updated: bool = False
    branch: str | None = None
    pr_url: str | None = None
    pr_draft: bool | None = None
    message: str | None = None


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


def slugify(value: str) -> str:
    return re.sub(r"[^a-z0-9-]+", "-", value.lower()).strip("-") or "pkg"


def run_cmd(
    cmd: list[str],
    cwd: Path,
    check: bool = False,
) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        cmd,
        cwd=cwd,
        capture_output=True,
        text=True,
        check=check,
    )


def evaluate_update_targets(repo_root: Path, system: str) -> list[UpdateTarget]:
    attr = f"path:{repo_root}#legacyPackages.{system}._updateTargets"
    proc = run_cmd(["nix", "eval", "--json", attr], cwd=repo_root)
    if proc.returncode != 0:
        raise RuntimeError(f"failed to evaluate {attr}:\n{proc.stderr.strip()}")
    raw_list = json.loads(proc.stdout)
    if not isinstance(raw_list, list):
        raise ValueError(f"expected JSON list from {attr}")
    return [UpdateTarget.from_dict(item) for item in raw_list if isinstance(item, dict)]


def filter_targets(
    targets: list[UpdateTarget],
    subset: str | None,
    package: str | None,
    include_python: bool = False,
) -> list[UpdateTarget]:
    filtered = targets
    if not subset and not package and not include_python:
        # python dependencies stay pinned to integration requirements unless explicitly targeted
        filtered = [target for target in filtered if target.subset != "pythonPackages"]
    if subset:
        normalized_subset = "pythonPackages" if subset == "python" else subset
        filtered = [
            target
            for target in filtered
            if target.subset == normalized_subset
            or target.subset.startswith(f"{normalized_subset}.")
        ]
    if package:
        filtered = [
            target
            for target in filtered
            if target.name == package
            or target.attr_path == package
            or target.attr_path.endswith(f".{package}")
        ]
    return filtered


def git_changed_pkg_files(repo_root: Path) -> list[Path]:
    proc = run_cmd(["git", "status", "--porcelain", "--", "pkgs/"], cwd=repo_root, check=True)
    paths: list[Path] = []
    for line in proc.stdout.splitlines():
        if len(line) < 4:
            continue
        rel = line[3:].strip()
        if " -> " in rel:
            rel = rel.split(" -> ", 1)[1]
        paths.append(repo_root / rel)
    return paths


def parse_version_from_nix(nix_text: str) -> str | None:
    match = VERSION_RE.search(nix_text)
    return match.group(1) if match else None


def resolve_ref_expr(
    quoted: str | None,
    ident: str | None,
    version: str | None,
) -> str | None:
    if quoted is not None:
        if version is None:
            return quoted
        return quoted.replace("${version}", version).replace("${finalAttrs.version}", version)
    if ident in {"version", "finalAttrs.version"}:
        return version
    return None


def extract_fetch_github_block(nix_text: str) -> str | None:
    match = FETCH_GITHUB_START_RE.search(nix_text)
    if not match:
        return None

    # count brace depth so ${version} interpolations do not terminate the block
    start = match.end()
    depth = 1
    for idx in range(start, len(nix_text)):
        char = nix_text[idx]
        if char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0:
                return nix_text[start:idx]
    return None


def extract_github_source(nix_text: str) -> tuple[str, str, str] | None:
    block = extract_fetch_github_block(nix_text)
    if block is None:
        return None

    version = parse_version_from_nix(nix_text)
    owner_match = OWNER_RE.search(block) or OWNER_RE.search(nix_text)
    repo_match = REPO_RE.search(block)
    if not owner_match or not repo_match:
        return None

    ref_match = TAG_RE.search(block) or REV_RE.search(block)
    if not ref_match:
        return None
    ref = resolve_ref_expr(ref_match.group(1), ref_match.group(2), version)
    if not ref:
        return None

    return owner_match.group(1), repo_match.group(1), ref


def fetch_upstream_min_ha(owner: str, repo: str, ref: str) -> str | None:
    url = f"{GITHUB_RAW}/{owner}/{repo}/{quote(ref, safe='')}/hacs.json"
    req = Request(url, headers={"User-Agent": "nix-hassle-updater"})
    try:
        with urlopen(req, timeout=20) as resp:
            data = json.loads(resp.read().decode("utf-8"))
    except HTTPError as exc:
        if exc.code == 404:
            return None
        print(f"warning: failed to fetch {url}: {exc}", file=sys.stderr)
        return None
    except (URLError, json.JSONDecodeError, OSError) as exc:
        print(f"warning: failed to fetch {url}: {exc}", file=sys.stderr)
        return None

    if not isinstance(data, dict):
        return None
    min_ha = data.get("homeassistant")
    if isinstance(min_ha, str) and min_ha.strip():
        return min_ha.strip()
    return None


def nix_escape(value: str) -> str:
    cleaned = " ".join(value.split())
    return cleaned.replace("\\", "\\\\").replace('"', '\\"').replace("${", "\\${")


def update_min_ha_in_nix(nix_text: str, new_min_ha: str | None) -> tuple[str, bool]:
    if not new_min_ha:
        return nix_text, False

    escaped_min_ha = nix_escape(new_min_ha)
    existing = MIN_HA_ATTR_RE.search(nix_text)
    if existing:
        if existing.group(2) == escaped_min_ha or is_version_downgrade(
            existing.group(2), escaped_min_ha
        ):
            return nix_text, False
        updated = MIN_HA_ATTR_RE.sub(
            lambda m: f"{m.group(1)}{escaped_min_ha}{m.group(3)}",
            nix_text,
            count=1,
        )
        return updated, True

    passthru_match = PASSTHRU_BLOCK_RE.search(nix_text)
    if passthru_match:
        insertion = f'{passthru_match.group(1)}    minHomeAssistantVersion = "{escaped_min_ha}";\n'
        updated = (
            nix_text[: passthru_match.start()]
            + insertion
            + nix_text[passthru_match.end() :]
        )
        return updated, True

    meta_match = META_BLOCK_RE.search(nix_text)
    if meta_match:
        insertion = f'  passthru.minHomeAssistantVersion = "{escaped_min_ha}";\n\n{meta_match.group(1)}'
        updated = (
            nix_text[: meta_match.start()]
            + insertion
            + nix_text[meta_match.end() :]
        )
        return updated, True

    return nix_text, False


def sync_hacs_min_ha(package_file: Path) -> bool:
    text = package_file.read_text(encoding="utf-8")
    gh_source = extract_github_source(text)
    if gh_source is None:
        return False

    owner, repo, ref = gh_source
    new_min_ha = fetch_upstream_min_ha(owner, repo, ref)
    updated_text, changed = update_min_ha_in_nix(text, new_min_ha)
    if changed:
        package_file.write_text(updated_text, encoding="utf-8")
    return changed


def format_nix_files(files: list[Path], repo_root: Path) -> None:
    if not shutil.which("nixfmt"):
        return
    nix_files = [str(path) for path in files if path.suffix == ".nix" and path.is_file()]
    if not nix_files:
        return
    run_cmd(["nixfmt", *nix_files], cwd=repo_root)


def resolve_sync_readme_script(repo_root: Path) -> Path | None:
    sibling = Path(__file__).resolve().parent / "sync-readme.py"
    if sibling.is_file():
        return sibling
    repo_copy = repo_root / "scripts" / "sync-readme.py"
    if repo_copy.is_file():
        return repo_copy
    return None


def sync_readme_file(repo_root: Path, system: str) -> bool:
    readme_path = repo_root / "readme.md"
    if not readme_path.is_file():
        return False
    sync_script = resolve_sync_readme_script(repo_root)
    if sync_script is None:
        print("warning: sync-readme.py not found; skipping readme.md sync", file=sys.stderr)
        return False

    before = readme_path.read_bytes()
    proc = run_cmd(
        [
            sys.executable,
            str(sync_script),
            "--repo-root",
            str(repo_root),
            "--system",
            system,
        ],
        cwd=repo_root,
    )
    if proc.returncode != 0:
        err = tail_lines(proc.stderr or proc.stdout, limit=20)
        raise RuntimeError(f"sync-readme failed:\n{err}")
    return readme_path.read_bytes() != before


def tail_lines(text: str, limit: int = 60) -> str:
    lines = text.strip().splitlines()
    if len(lines) <= limit:
        return "\n".join(lines)
    return "\n".join(lines[-limit:])


def snapshot_pkg_files(repo_root: Path) -> dict[Path, bytes]:
    snapshot: dict[Path, bytes] = {}
    pkgs_dir = repo_root / "pkgs"
    if not pkgs_dir.is_dir():
        return snapshot
    for path in pkgs_dir.rglob("*.nix"):
        snapshot[path] = path.read_bytes()
    return snapshot


def diff_snapshots(before: dict[Path, bytes], after: dict[Path, bytes]) -> list[Path]:
    changed: list[Path] = []
    for path, content in after.items():
        if before.get(path) != content:
            changed.append(path)
    return sorted(changed)


def restore_snapshot(before: dict[Path, bytes], after: dict[Path, bytes]) -> None:
    for path, content in before.items():
        if after.get(path) != content:
            path.write_bytes(content)
    for path in after:
        if path not in before and path.exists():
            path.unlink()


def normalize_python_name(name: str) -> str:
    return re.sub(r"[-_.]+", "-", name).lower()


def is_version_downgrade(old_version: str | None, new_version: str | None) -> bool:
    if not old_version or not new_version or old_version == new_version:
        return False

    old_unstable = UNSTABLE_DATE_RE.match(old_version.strip())
    new_unstable = UNSTABLE_DATE_RE.match(new_version.strip())
    if old_unstable and new_unstable:
        return new_unstable.group(1) < old_unstable.group(1)

    old_match = NUMERIC_VERSION_RE.match(old_version.strip())
    new_match = NUMERIC_VERSION_RE.match(new_version.strip())
    if not old_match or not new_match:
        return False

    old_parts = tuple(int(part) for part in old_match.group(1).split("."))
    new_parts = tuple(int(part) for part in new_match.group(1).split("."))
    if (len(old_parts) == 1) != (len(new_parts) == 1):
        return False

    width = max(len(old_parts), len(new_parts))
    old_padded = old_parts + (0,) * (width - len(old_parts))
    new_padded = new_parts + (0,) * (width - len(new_parts))

    def release_key(
        padded: tuple[int, ...],
        stage: str | None,
        pre_num: str | None,
    ) -> tuple[tuple[int, ...], int, int, int]:
        if stage is None:
            return (padded, 1, 0, 0)
        return (padded, 0, PRERELEASE_STAGE_RANK[stage], int(pre_num or "0"))

    return release_key(new_padded, new_match.group(2), new_match.group(3)) < release_key(
        old_padded, old_match.group(2), old_match.group(3)
    )


def parse_unsatisfied_python_requirements(build_output: str) -> list[tuple[str, str, str]]:
    seen: set[tuple[str, str, str]] = set()
    parsed: list[tuple[str, str, str]] = []
    for match in UNSATISFIED_REQ_RE.finditer(build_output):
        item = (match.group(1), match.group(2), match.group(3))
        if item not in seen:
            seen.add(item)
            parsed.append(item)
    return parsed


def strip_version_args(args: tuple[str, ...]) -> list[str]:
    cleaned: list[str] = []
    skip_next = False
    for arg in args:
        if skip_next:
            skip_next = False
            continue
        if arg == "--version":
            skip_next = True
            continue
        if arg.startswith("--version="):
            continue
        cleaned.append(arg)
    return cleaned


def build_nix_update_cmd(
    target: UpdateTarget,
    system: str,
    *,
    include_build: bool = False,
    version_override: str | None = None,
) -> list[str]:
    cmd = [
        "nix-update",
        "--flake",
        "--system",
        system,
    ]
    if target.use_github_releases:
        cmd.extend(["--use-github-releases", "--github-releases-limit", "100"])
    extra_args = (
        strip_version_args(target.nix_update_args)
        if version_override
        else list(target.nix_update_args)
    )
    cmd.extend(extra_args)
    if version_override:
        cmd.extend(["--version", version_override])
    if include_build:
        cmd.append("--build")
    cmd.append(target.attr_path)
    return cmd


def co_update_python_deps(
    repo_root: Path,
    system: str,
    build_output: str,
    python_targets_by_norm: dict[str, UpdateTarget],
    allow_downgrade: bool,
) -> list[tuple[UpdateTarget, str]]:
    requirements = parse_unsatisfied_python_requirements(build_output)
    if not requirements:
        return []

    updated: list[tuple[UpdateTarget, str]] = []
    for req_name, op, req_version in requirements:
        py_target = python_targets_by_norm.get(normalize_python_name(req_name))
        if py_target is None:
            continue

        version_override = req_version if op == "==" else None
        cmd = build_nix_update_cmd(
            py_target,
            system,
            include_build=False,
            version_override=version_override,
        )
        before = snapshot_pkg_files(repo_root)
        proc = run_cmd(cmd, cwd=repo_root)
        after = snapshot_pkg_files(repo_root)
        changed_files = diff_snapshots(before, after)

        if proc.returncode != 0 or not changed_files:
            restore_snapshot(before, after)
            continue

        new_py_version: str | None = None
        for changed_file in changed_files:
            if changed_file.is_file():
                new_py_version = parse_version_from_nix(changed_file.read_text(encoding="utf-8"))
                if new_py_version:
                    break

        if (
            op != "=="
            and not allow_downgrade
            and is_version_downgrade(py_target.version, new_py_version)
        ):
            restore_snapshot(before, after)
            continue

        format_nix_files(changed_files, repo_root)
        updated.append((py_target, new_py_version or req_version))
    return updated


def find_open_pr(repo_root: Path, base_branch: str, branch: str) -> dict[str, Any] | None:
    list_proc = run_cmd(
        [
            "gh",
            "pr",
            "list",
            "--head",
            branch,
            "--base",
            base_branch,
            "--state",
            "open",
            "--json",
            "number,url,isDraft",
        ],
        cwd=repo_root,
        check=True,
    )
    existing = json.loads(list_proc.stdout)
    if isinstance(existing, list) and existing and isinstance(existing[0], dict):
        return existing[0]
    return None


def remote_branch_exists(repo_root: Path, branch: str) -> bool:
    proc = run_cmd(
        ["git", "rev-parse", "--verify", "--quiet", f"refs/remotes/origin/{branch}"],
        cwd=repo_root,
    )
    return proc.returncode == 0


def remote_branch_has_human_commits(repo_root: Path, base_branch: str, branch: str) -> bool:
    if not remote_branch_exists(repo_root, branch):
        return False
    proc = run_cmd(
        [
            "git",
            "log",
            "--format=%an%x09%ae",
            f"{base_branch}..refs/remotes/origin/{branch}",
        ],
        cwd=repo_root,
    )
    if proc.returncode != 0:
        return False
    for line in proc.stdout.splitlines():
        if not line.strip():
            continue
        parts = line.split("\t", 1)
        author_name = parts[0].strip()
        author_email = parts[1].strip() if len(parts) > 1 else ""
        if author_name not in BOT_AUTHOR_NAMES and author_email not in BOT_AUTHOR_EMAILS:
            return True
    return False


def remote_branch_pkgs_identical(repo_root: Path, base_branch: str, branch: str) -> bool:
    if not remote_branch_exists(repo_root, branch):
        return False
    remote_ref = f"refs/remotes/origin/{branch}"
    merge_base_proc = run_cmd(["git", "merge-base", base_branch, remote_ref], cwd=repo_root)
    if merge_base_proc.returncode != 0 or not merge_base_proc.stdout.strip():
        return False
    merge_base = merge_base_proc.stdout.strip()
    remote_diff = run_cmd(
        ["git", "diff", "--no-ext-diff", "--binary", merge_base, remote_ref, "--", "pkgs/"],
        cwd=repo_root,
    )
    local_diff = run_cmd(
        ["git", "diff", "--no-ext-diff", "--binary", base_branch, "HEAD", "--", "pkgs/"],
        cwd=repo_root,
    )
    if remote_diff.returncode != 0 or local_diff.returncode != 0:
        return False
    return remote_diff.stdout == local_diff.stdout


def run_local_mode(
    targets: list[UpdateTarget],
    python_targets_by_norm: dict[str, UpdateTarget],
    repo_root: Path,
    system: str,
    no_build: bool,
    allow_downgrade: bool,
    dry_run: bool,
) -> list[TargetResult]:
    results: list[TargetResult] = []
    for target in targets:
        cmd = build_nix_update_cmd(target, system, include_build=False)

        if dry_run:
            if not no_build:
                cmd = build_nix_update_cmd(target, system, include_build=True)
            print(f"[dry-run] {' '.join(cmd)}")
            results.append(
                TargetResult(
                    attr_path=target.attr_path,
                    subset=target.subset,
                    name=target.name,
                    old_version=target.version,
                    new_version=None,
                    status="dry-run",
                )
            )
            continue

        before = snapshot_pkg_files(repo_root)
        proc = run_cmd(cmd, cwd=repo_root)
        after = snapshot_pkg_files(repo_root)
        changed_files = diff_snapshots(before, after)

        if proc.returncode != 0 and not changed_files:
            err = tail_lines(proc.stderr or proc.stdout, limit=20)
            print(f"error: {target.attr_path}: nix-update failed:\n{err}", file=sys.stderr)
            results.append(
                TargetResult(
                    attr_path=target.attr_path,
                    subset=target.subset,
                    name=target.name,
                    old_version=target.version,
                    new_version=None,
                    status="error",
                    build_passed=False if not no_build else None,
                    message=err,
                )
            )
            continue

        if not changed_files:
            results.append(
                TargetResult(
                    attr_path=target.attr_path,
                    subset=target.subset,
                    name=target.name,
                    old_version=target.version,
                    new_version=target.version,
                    status="up-to-date",
                    build_passed=None,
                )
            )
            continue

        min_ha_updated = False
        new_version: str | None = None
        for changed_file in changed_files:
            if new_version is None:
                new_version = parse_version_from_nix(changed_file.read_text(encoding="utf-8"))
            if target.subset == "integrations" and changed_file.name == "package.nix":
                if sync_hacs_min_ha(changed_file):
                    min_ha_updated = True

        if not allow_downgrade and is_version_downgrade(target.version, new_version):
            restore_snapshot(before, snapshot_pkg_files(repo_root))
            msg = f"skipped downgrade {target.version} -> {new_version}"
            print(f"warning: {target.attr_path}: {msg}", file=sys.stderr)
            results.append(
                TargetResult(
                    attr_path=target.attr_path,
                    subset=target.subset,
                    name=target.name,
                    old_version=target.version,
                    new_version=new_version,
                    status="skipped-downgrade",
                    message=msg,
                )
            )
            continue

        format_nix_files(changed_files, repo_root)

        build_passed: bool | None = None
        if not no_build:
            build_attr = f"path:{repo_root}#{target.attr_path}"
            build_proc = run_cmd(["nix", "build", build_attr, "--no-link"], cwd=repo_root)
            build_passed = build_proc.returncode == 0
            build_output = f"{build_proc.stdout}\n{build_proc.stderr}".strip()
            if not build_passed and target.subset == "integrations":
                before_co = snapshot_pkg_files(repo_root)
                co_updated = co_update_python_deps(
                    repo_root=repo_root,
                    system=system,
                    build_output=build_output,
                    python_targets_by_norm=python_targets_by_norm,
                    allow_downgrade=allow_downgrade,
                )
                if co_updated:
                    build_attrs = [f"path:{repo_root}#{py.attr_path}" for py, _ in co_updated]
                    build_attrs.append(build_attr)
                    retry_proc = run_cmd(["nix", "build", *build_attrs, "--no-link"], cwd=repo_root)
                    build_passed = retry_proc.returncode == 0
                    build_output = f"{retry_proc.stdout}\n{retry_proc.stderr}".strip()
                    if not build_passed:
                        restore_snapshot(before_co, snapshot_pkg_files(repo_root))
            if not build_passed:
                err = tail_lines(build_output, limit=20)
                print(f"error: {target.attr_path}: build failed:\n{err}", file=sys.stderr)
                results.append(
                    TargetResult(
                        attr_path=target.attr_path,
                        subset=target.subset,
                        name=target.name,
                        old_version=target.version,
                        new_version=new_version,
                        status="error",
                        build_passed=False,
                        min_ha_updated=min_ha_updated,
                        message=err,
                    )
                )
                continue

        results.append(
            TargetResult(
                attr_path=target.attr_path,
                subset=target.subset,
                name=target.name,
                old_version=target.version,
                new_version=new_version,
                status="updated",
                build_passed=build_passed,
                min_ha_updated=min_ha_updated,
            )
        )
    if not dry_run and any(item.status == "updated" for item in results):
        try:
            sync_readme_file(repo_root, system)
        except Exception as exc:
            print(f"warning: failed to update readme.md: {exc}", file=sys.stderr)
    return results


def build_pr_body(
    target: UpdateTarget,
    new_version: str,
    build_passed: bool | None,
    min_ha_updated: bool,
    readme_updated: bool,
    build_output: str,
    co_updated_python: list[tuple[UpdateTarget, str]] | None = None,
) -> str:
    lines = [
        f"Automated update for `{target.attr_path}`.",
        "",
        f"- Subset: `{target.subset}`",
        f"- Version: `{target.version}` -> `{new_version}`",
    ]
    for py_target, py_new_version in co_updated_python or []:
        lines.append(
            f"- Co-updated `pythonPackages.{py_target.name}`: `{py_target.version}` -> `{py_new_version}`"
        )
    if min_ha_updated:
        lines.append("- Updated `passthru.minHomeAssistantVersion` from upstream `hacs.json`")
    if readme_updated:
        lines.append("- Updated `readme.md` package tables")

    if build_passed is True:
        lines.extend(
            [
                "",
                "Automated build and manifest verification passed.",
            ]
        )
    elif build_passed is False:
        lines.extend(
            [
                "",
                "Automated build or manifest verification failed. This PR was opened as a draft to isolate the broken upstream release.",
                "",
                "```text",
                tail_lines(build_output, limit=60),
                "```",
            ]
        )
    return "\n".join(lines) + "\n"


def upsert_pull_request(
    repo_root: Path,
    base_branch: str,
    branch: str,
    title: str,
    body: str,
    build_passed: bool | None,
    auto_merge: bool,
    existing_pr: dict[str, Any] | None = None,
) -> tuple[str | None, bool]:
    is_draft = build_passed is False
    pr_info = existing_pr if existing_pr is not None else find_open_pr(repo_root, base_branch, branch)
    pr_url: str | None = None

    if pr_info is not None:
        pr_number = str(pr_info["number"])
        pr_url = str(pr_info.get("url") or "")
        was_draft = bool(pr_info.get("isDraft"))

        run_cmd(
            ["gh", "pr", "edit", pr_number, "--title", title, "--body", body],
            cwd=repo_root,
            check=True,
        )
        if is_draft and not was_draft:
            run_cmd(["gh", "pr", "ready", "--undo", pr_number], cwd=repo_root)
        elif not is_draft and was_draft:
            run_cmd(["gh", "pr", "ready", pr_number], cwd=repo_root)
    else:
        create_cmd = [
            "gh",
            "pr",
            "create",
            "--base",
            base_branch,
            "--head",
            branch,
            "--title",
            title,
            "--body",
            body,
        ]
        if is_draft:
            create_cmd.append("--draft")
        create_proc = run_cmd(create_cmd, cwd=repo_root, check=True)
        pr_url = create_proc.stdout.strip().splitlines()[-1] if create_proc.stdout.strip() else None

    if auto_merge and build_passed is not False:
        merge_proc = run_cmd(["gh", "pr", "merge", "--auto", "--squash", branch], cwd=repo_root)
        if merge_proc.returncode != 0:
            print(
                f"warning: failed to enable auto-merge for {branch}: {merge_proc.stderr.strip()}",
                file=sys.stderr,
            )

    return pr_url, is_draft


def run_pr_mode(
    targets: list[UpdateTarget],
    python_targets_by_norm: dict[str, UpdateTarget],
    repo_root: Path,
    system: str,
    base_branch: str,
    no_build: bool,
    auto_merge: bool,
    allow_downgrade: bool,
    dry_run: bool,
) -> list[TargetResult]:
    original_ref = base_branch
    if not dry_run:
        dirty = run_cmd(["git", "status", "--porcelain"], cwd=repo_root, check=True).stdout.strip()
        if dirty:
            raise RuntimeError("working tree must be clean before running --create-prs")
        if not shutil.which("gh"):
            raise RuntimeError("gh CLI is required for --create-prs")
        run_cmd(["git", "rev-parse", "--verify", base_branch], cwd=repo_root, check=True)
        sym_proc = run_cmd(["git", "symbolic-ref", "--quiet", "--short", "HEAD"], cwd=repo_root)
        if sym_proc.returncode == 0 and sym_proc.stdout.strip():
            original_ref = sym_proc.stdout.strip()
        else:
            rev_proc = run_cmd(["git", "rev-parse", "--verify", "HEAD"], cwd=repo_root, check=True)
            original_ref = rev_proc.stdout.strip()

    results: list[TargetResult] = []
    try:
        for target in targets:
            branch = f"chore/update-{slugify(target.subset)}-{slugify(target.name)}"
            update_cmd = build_nix_update_cmd(target, system, include_build=False)

            if dry_run:
                print(f"[dry-run] branch={branch} cmd={' '.join(update_cmd)}")
                results.append(
                    TargetResult(
                        attr_path=target.attr_path,
                        subset=target.subset,
                        name=target.name,
                        old_version=target.version,
                        new_version=None,
                        status="dry-run",
                        branch=branch,
                    )
                )
                continue

            try:
                existing_pr = find_open_pr(repo_root, base_branch, branch)
                if existing_pr is not None and remote_branch_has_human_commits(
                    repo_root, base_branch, branch
                ):
                    results.append(
                        TargetResult(
                            attr_path=target.attr_path,
                            subset=target.subset,
                            name=target.name,
                            old_version=target.version,
                            new_version=None,
                            status="skipped-human-pr",
                            branch=branch,
                            pr_url=str(existing_pr.get("url") or ""),
                            pr_draft=bool(existing_pr.get("isDraft")),
                            message="open PR has non-bot commits; skipping force-push",
                        )
                    )
                    continue

                run_cmd(["git", "checkout", "-B", branch, base_branch], cwd=repo_root, check=True)
                run_cmd(["git", "reset", "--hard", base_branch], cwd=repo_root, check=True)
                run_cmd(["git", "clean", "-fd", "--", "pkgs/"], cwd=repo_root, check=True)

                # run without --build first to detect whether a newer upstream release exists
                update_proc = run_cmd(update_cmd, cwd=repo_root)
                changed_files = git_changed_pkg_files(repo_root)

                if update_proc.returncode != 0 and not changed_files:
                    err = tail_lines(update_proc.stderr or update_proc.stdout, limit=20)
                    print(f"error: {target.attr_path}: nix-update failed:\n{err}", file=sys.stderr)
                    results.append(
                        TargetResult(
                            attr_path=target.attr_path,
                            subset=target.subset,
                            name=target.name,
                            old_version=target.version,
                            new_version=None,
                            status="error",
                            branch=branch,
                            message=err,
                        )
                    )
                    continue

                if not changed_files:
                    results.append(
                        TargetResult(
                            attr_path=target.attr_path,
                            subset=target.subset,
                            name=target.name,
                            old_version=target.version,
                            new_version=target.version,
                            status="up-to-date",
                            branch=branch,
                        )
                    )
                    continue

                min_ha_updated = False
                new_version: str | None = None
                for changed_file in changed_files:
                    if changed_file.is_file() and new_version is None:
                        new_version = parse_version_from_nix(changed_file.read_text(encoding="utf-8"))
                    if target.subset == "integrations" and changed_file.name == "package.nix":
                        if sync_hacs_min_ha(changed_file):
                            min_ha_updated = True

                if not allow_downgrade and is_version_downgrade(target.version, new_version):
                    msg = f"skipped downgrade {target.version} -> {new_version}"
                    print(f"warning: {target.attr_path}: {msg}", file=sys.stderr)
                    results.append(
                        TargetResult(
                            attr_path=target.attr_path,
                            subset=target.subset,
                            name=target.name,
                            old_version=target.version,
                            new_version=new_version,
                            status="skipped-downgrade",
                            branch=branch,
                            message=msg,
                        )
                    )
                    continue

                format_nix_files(changed_files, repo_root)
                changed_files = git_changed_pkg_files(repo_root)
                if not changed_files:
                    results.append(
                        TargetResult(
                            attr_path=target.attr_path,
                            subset=target.subset,
                            name=target.name,
                            old_version=target.version,
                            new_version=target.version,
                            status="up-to-date",
                            branch=branch,
                        )
                    )
                    continue

                resolved_version = new_version or "updated"
                build_passed: bool | None = None
                build_output = ""
                co_updated_python: list[tuple[UpdateTarget, str]] = []
                if not no_build:
                    build_attr = f"path:{repo_root}#{target.attr_path}"
                    build_proc = run_cmd(["nix", "build", build_attr, "--no-link"], cwd=repo_root)
                    build_passed = build_proc.returncode == 0
                    build_output = f"{build_proc.stdout}\n{build_proc.stderr}".strip()
                    if not build_passed and target.subset == "integrations":
                        before_co = snapshot_pkg_files(repo_root)
                        co_updated_python = co_update_python_deps(
                            repo_root=repo_root,
                            system=system,
                            build_output=build_output,
                            python_targets_by_norm=python_targets_by_norm,
                            allow_downgrade=allow_downgrade,
                        )
                        if co_updated_python:
                            build_attrs = [
                                f"path:{repo_root}#{py.attr_path}" for py, _ in co_updated_python
                            ]
                            build_attrs.append(build_attr)
                            retry_proc = run_cmd(
                                ["nix", "build", *build_attrs, "--no-link"], cwd=repo_root
                            )
                            build_passed = retry_proc.returncode == 0
                            build_output = f"{retry_proc.stdout}\n{retry_proc.stderr}".strip()
                            if not build_passed:
                                restore_snapshot(before_co, snapshot_pkg_files(repo_root))
                                co_updated_python = []
                            else:
                                changed_files = git_changed_pkg_files(repo_root)

                readme_updated = False
                try:
                    readme_updated = sync_readme_file(repo_root, system)
                except Exception as exc:
                    if build_passed is False:
                        print(
                            f"warning: {target.attr_path}: skipping readme.md sync for failing build: {exc}",
                            file=sys.stderr,
                        )
                    else:
                        raise
                rel_files = [str(path.relative_to(repo_root)) for path in changed_files]
                if readme_updated:
                    rel_files.append("readme.md")
                commit_msg = f"chore({target.subset}): update {target.name} {target.version} -> {resolved_version}"
                run_cmd(["git", "add", "--", *rel_files], cwd=repo_root, check=True)
                run_cmd(["git", "commit", "-m", commit_msg], cwd=repo_root, check=True)

                is_draft = build_passed is False
                if (
                    existing_pr is not None
                    and bool(existing_pr.get("isDraft")) == is_draft
                    and remote_branch_pkgs_identical(repo_root, base_branch, branch)
                ):
                    results.append(
                        TargetResult(
                            attr_path=target.attr_path,
                            subset=target.subset,
                            name=target.name,
                            old_version=target.version,
                            new_version=resolved_version,
                            status="pr-unchanged",
                            build_passed=build_passed,
                            min_ha_updated=min_ha_updated,
                            branch=branch,
                            pr_url=str(existing_pr.get("url") or ""),
                            pr_draft=is_draft,
                        )
                    )
                    continue

                run_cmd(["git", "push", "--force-with-lease", "origin", branch], cwd=repo_root, check=True)

                body = build_pr_body(
                    target=target,
                    new_version=resolved_version,
                    build_passed=build_passed,
                    min_ha_updated=min_ha_updated,
                    readme_updated=readme_updated,
                    build_output=build_output,
                    co_updated_python=co_updated_python,
                )
                pr_url, is_draft = upsert_pull_request(
                    repo_root=repo_root,
                    base_branch=base_branch,
                    branch=branch,
                    title=commit_msg,
                    body=body,
                    build_passed=build_passed,
                    auto_merge=auto_merge,
                    existing_pr=existing_pr,
                )

                results.append(
                    TargetResult(
                        attr_path=target.attr_path,
                        subset=target.subset,
                        name=target.name,
                        old_version=target.version,
                        new_version=resolved_version,
                        status="pr-draft" if is_draft else "pr-ready",
                        build_passed=build_passed,
                        min_ha_updated=min_ha_updated,
                        branch=branch,
                        pr_url=pr_url,
                        pr_draft=is_draft,
                    )
                )
            except subprocess.CalledProcessError as exc:
                detail = tail_lines(exc.stderr or exc.stdout or str(exc), limit=20)
                print(f"error: {target.attr_path}: command failed:\n{detail}", file=sys.stderr)
                results.append(
                    TargetResult(
                        attr_path=target.attr_path,
                        subset=target.subset,
                        name=target.name,
                        old_version=target.version,
                        new_version=None,
                        status="error",
                        branch=branch,
                        message=detail,
                    )
                )
            except Exception as exc:
                print(f"error: {target.attr_path}: {exc}", file=sys.stderr)
                results.append(
                    TargetResult(
                        attr_path=target.attr_path,
                        subset=target.subset,
                        name=target.name,
                        old_version=target.version,
                        new_version=None,
                        status="error",
                        branch=branch,
                        message=str(exc),
                    )
                )
    finally:
        if not dry_run:
            run_cmd(["git", "checkout", original_ref], cwd=repo_root)
            run_cmd(["git", "reset", "--hard", original_ref], cwd=repo_root)
            run_cmd(["git", "clean", "-fd", "--", "pkgs/"], cwd=repo_root)

    return results


def print_summary(results: list[TargetResult]) -> None:
    if not results:
        print("no matching update targets found")
        return
    for item in results:
        version_part = (
            f"{item.old_version} -> {item.new_version}"
            if item.new_version and item.new_version != item.old_version
            else item.old_version
        )
        extras: list[str] = []
        if item.min_ha_updated:
            extras.append("minHA-synced")
        if item.build_passed is True:
            extras.append("build:ok")
        elif item.build_passed is False:
            extras.append("build:failed")
        if item.pr_url:
            extras.append(item.pr_url)
        suffix = f" ({', '.join(extras)})" if extras else ""
        print(f"[{item.status}] {item.subset}/{item.name}: {version_part}{suffix}")


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Update nix-hassle packages in dependency order.",
    )
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=None,
        help="Repository root directory (default: auto-detected from flake.nix).",
    )
    parser.add_argument(
        "--system",
        default=None,
        help="Nix system string (default: detected host Linux system).",
    )
    parser.add_argument(
        "--subset",
        default=None,
        help="Filter targets to a subset (for example: pythonPackages, integrations, lovelace, themes, blueprints).",
    )
    parser.add_argument(
        "--package",
        default=None,
        help="Filter targets to a single package name or attribute path.",
    )
    parser.add_argument(
        "--include-python",
        action="store_true",
        help="Include pythonPackages in unfiltered runs (excluded by default so dependencies stay aligned with integrations).",
    )
    parser.add_argument(
        "--no-build",
        action="store_true",
        help="Skip building updated packages.",
    )
    parser.add_argument(
        "--create-prs",
        action="store_true",
        help="Create or update one GitHub PR per updated package.",
    )
    parser.add_argument(
        "--auto-merge",
        action="store_true",
        help="Enable squash auto-merge for passing PRs when --create-prs is set.",
    )
    parser.add_argument(
        "--base-branch",
        default="main",
        help="Base Git branch for --create-prs mode (default: main).",
    )
    parser.add_argument(
        "--json-report",
        type=Path,
        default=None,
        help="Write a structured JSON report of all processed targets to FILE.",
    )
    parser.add_argument(
        "--allow-downgrade",
        action="store_true",
        help="Allow version downgrades instead of skipping them.",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Print planned commands without modifying files or Git branches.",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)

    repo_root = args.repo_root.resolve() if args.repo_root else detect_repo_root()
    system = args.system or detect_system()

    try:
        targets = evaluate_update_targets(repo_root, system)
        python_targets_by_norm = {
            normalize_python_name(target.name): target
            for target in targets
            if target.subset == "pythonPackages"
        }
        filtered = filter_targets(
            targets,
            subset=args.subset,
            package=args.package,
            include_python=args.include_python,
        )

        if args.create_prs:
            results = run_pr_mode(
                targets=filtered,
                python_targets_by_norm=python_targets_by_norm,
                repo_root=repo_root,
                system=system,
                base_branch=args.base_branch,
                no_build=args.no_build,
                auto_merge=args.auto_merge,
                allow_downgrade=args.allow_downgrade,
                dry_run=args.dry_run,
            )
        else:
            results = run_local_mode(
                targets=filtered,
                python_targets_by_norm=python_targets_by_norm,
                repo_root=repo_root,
                system=system,
                no_build=args.no_build,
                allow_downgrade=args.allow_downgrade,
                dry_run=args.dry_run,
            )
    except Exception as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1

    print_summary(results)

    if args.json_report:
        args.json_report.parent.mkdir(parents=True, exist_ok=True)
        payload = [asdict(item) for item in results]
        args.json_report.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")

    has_errors = any(item.status == "error" for item in results)
    return 1 if has_errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
