#!/usr/bin/env python3
from __future__ import annotations

import argparse
from dataclasses import dataclass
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
from urllib.parse import quote, urlparse
from urllib.request import Request, urlopen

GITHUB_API = "https://api.github.com"
GITHUB_RAW = "https://raw.githubusercontent.com"
PYPI_API = "https://pypi.org/pypi"

PEP508_NAME_RE = re.compile(r"^\s*([A-Za-z0-9](?:[A-Za-z0-9._-]*[A-Za-z0-9])?)")
NIX_IDENT_RE = re.compile(r"^[A-Za-z_][A-Za-z0-9_'-]*$")
NON_LINUX_MARKER_RE = re.compile(
    r'(?:sys_platform|platform_system|os_name)\s*==\s*["\'](?:win32|cygwin|darwin|Windows|Darwin|nt)["\']',
    re.IGNORECASE,
)
EXTRA_MARKER_RE = re.compile(r"\bextra\s*==", re.IGNORECASE)

SPDX_TO_NIX_LICENSE: dict[str, str] = {
    "AGPL-3.0": "lib.licenses.agpl3Only",
    "AGPL-3.0-only": "lib.licenses.agpl3Only",
    "AGPL-3.0-or-later": "lib.licenses.agpl3Plus",
    "Apache-2.0": "lib.licenses.asl20",
    "BSD-2-Clause": "lib.licenses.bsd2",
    "BSD-3-Clause": "lib.licenses.bsd3",
    "CC0-1.0": "lib.licenses.cc0",
    "GPL-2.0": "lib.licenses.gpl2Only",
    "GPL-2.0-only": "lib.licenses.gpl2Only",
    "GPL-2.0-or-later": "lib.licenses.gpl2Plus",
    "GPL-3.0": "lib.licenses.gpl3Only",
    "GPL-3.0-only": "lib.licenses.gpl3Only",
    "GPL-3.0-or-later": "lib.licenses.gpl3Plus",
    "ISC": "lib.licenses.isc",
    "LGPL-2.1-only": "lib.licenses.lgpl21Only",
    "LGPL-2.1-or-later": "lib.licenses.lgpl21Plus",
    "LGPL-3.0-only": "lib.licenses.lgpl3Only",
    "LGPL-3.0-or-later": "lib.licenses.lgpl3Plus",
    "MIT": "lib.licenses.mit",
    "MPL-2.0": "lib.licenses.mpl20",
    "Unlicense": "lib.licenses.unlicense",
}


@dataclass(frozen=True)
class RepoRef:
    owner: str
    repo: str
    default_branch: str
    description: str
    homepage: str
    license_expr: str | None
    version: str
    ref: str
    tag: str | None
    untagged: bool
    release_assets: list[dict[str, Any]]


@dataclass(frozen=True)
class ScaffoldFile:
    path: Path
    content: str
    notes: list[str]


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


def build_headers(for_github: bool = False) -> dict[str, str]:
    headers = {"User-Agent": "nix-hassle-scaffolder"}
    if not for_github:
        return headers

    headers["Accept"] = "application/vnd.github+json"
    token = os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN")
    if token:
        headers["Authorization"] = f"Bearer {token}"
    return headers


def fetch_text(url: str, for_github: bool = False, timeout: int = 30) -> str:
    req = Request(url, headers=build_headers(for_github=for_github))
    with urlopen(req, timeout=timeout) as resp:
        return resp.read().decode("utf-8")


def fetch_json(url: str, for_github: bool = False, timeout: int = 30) -> Any:
    return json.loads(fetch_text(url, for_github=for_github, timeout=timeout))


def fetch_json_optional(url: str, for_github: bool = False) -> Any | None:
    try:
        return fetch_json(url, for_github=for_github)
    except HTTPError as exc:
        if exc.code == 404:
            return None
        raise


def nix_escape(value: str) -> str:
    cleaned = " ".join(value.split())
    return cleaned.replace("\\", "\\\\").replace('"', '\\"').replace("${", "\\${")


def map_license_expr(raw_license: str | None) -> str | None:
    if not raw_license:
        return None
    trimmed = raw_license.strip()
    if trimmed in SPDX_TO_NIX_LICENSE:
        return SPDX_TO_NIX_LICENSE[trimmed]

    upper = trimmed.upper()
    if "MIT" in upper:
        return "lib.licenses.mit"
    if "APACHE" in upper and "2" in upper:
        return "lib.licenses.asl20"
    if "GPL-3" in upper or "GPLV3" in upper:
        return "lib.licenses.gpl3Plus"
    if "BSD-3" in upper:
        return "lib.licenses.bsd3"
    if "BSD-2" in upper:
        return "lib.licenses.bsd2"
    return None


def normalize_nix_pname(name: str) -> str:
    normalized = re.sub(r"[^A-Za-z0-9]+", "-", name.strip()).strip("-").lower()
    return normalized or "package"


def normalize_python_attr(name: str) -> str:
    return re.sub(r"[-_.]+", "-", name.strip()).lower()


def parse_pep508_requirement(req: str, skip_optional: bool = True) -> str | None:
    text = req.strip()
    if not text or text.startswith("#"):
        return None

    marker = ""
    if ";" in text:
        text, marker = text.split(";", 1)
    if skip_optional and EXTRA_MARKER_RE.search(marker):
        return None
    if NON_LINUX_MARKER_RE.search(marker):
        return None

    match = PEP508_NAME_RE.match(text)
    if not match:
        return None
    return normalize_python_attr(match.group(1))


def parse_github_target(target: str) -> tuple[str, str]:
    raw = target.strip()
    if raw.startswith(("http://", "https://")):
        parsed = urlparse(raw)
        if parsed.netloc.lower() not in {"github.com", "www.github.com"}:
            raise ValueError(f"unsupported git host in target URL: {target}")
        parts = [part for part in parsed.path.strip("/").split("/") if part]
        if len(parts) < 2:
            raise ValueError(f"expected https://github.com/owner/repo, got: {target}")
        owner, repo = parts[0], parts[1]
    else:
        parts = [part for part in raw.strip("/").split("/") if part]
        if len(parts) != 2:
            raise ValueError(f"expected owner/repo or GitHub URL, got: {target}")
        owner, repo = parts[0], parts[1]

    if repo.endswith(".git"):
        repo = repo[:-4]
    return owner, repo


def prefetch_sri_hash(url: str, unpack: bool) -> str:
    cmd = ["nix", "store", "prefetch-file", "--json", "--hash-type", "sha256"]
    if unpack:
        cmd.append("--unpack")
    cmd.append(url)
    proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if proc.returncode != 0:
        raise RuntimeError(
            f"nix store prefetch-file failed for {url}:\n{proc.stderr.strip()}"
        )
    data = json.loads(proc.stdout)
    sri_hash = data.get("hash")
    if not isinstance(sri_hash, str) or not sri_hash:
        raise RuntimeError(f"prefetch output missing hash for {url}")
    return sri_hash


def format_nix(content: str) -> str:
    if not shutil.which("nixfmt"):
        return content
    proc = subprocess.run(
        ["nixfmt"],
        input=content,
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode == 0 and proc.stdout:
        return proc.stdout
    return content


def strip_tag_version(tag: str) -> tuple[str, str]:
    if len(tag) > 1 and tag[0] in {"v", "V"} and tag[1].isdigit():
        prefix = tag[0]
        return tag[1:], f'"{prefix}${{version}}"'
    return tag, "version"


def resolve_github_repo(owner: str, repo: str) -> RepoRef:
    repo_data = fetch_json(f"{GITHUB_API}/repos/{owner}/{repo}", for_github=True)
    default_branch = str(repo_data.get("default_branch") or "main")
    description = str(repo_data.get("description") or "")
    homepage = str(repo_data.get("homepage") or repo_data.get("html_url") or f"https://github.com/{owner}/{repo}")
    license_info = repo_data.get("license")
    spdx_id = license_info.get("spdx_id") if isinstance(license_info, dict) else None
    license_expr = map_license_expr(spdx_id if isinstance(spdx_id, str) and spdx_id != "NOASSERTION" else None)

    latest_release = fetch_json_optional(
        f"{GITHUB_API}/repos/{owner}/{repo}/releases/latest",
        for_github=True,
    )
    if isinstance(latest_release, dict) and latest_release.get("tag_name"):
        tag = str(latest_release["tag_name"])
        version, _ = strip_tag_version(tag)
        assets = latest_release.get("assets")
        return RepoRef(
            owner=owner,
            repo=repo,
            default_branch=default_branch,
            description=description,
            homepage=homepage,
            license_expr=license_expr,
            version=version,
            ref=tag,
            tag=tag,
            untagged=False,
            release_assets=assets if isinstance(assets, list) else [],
        )

    tags = fetch_json_optional(
        f"{GITHUB_API}/repos/{owner}/{repo}/tags?per_page=10",
        for_github=True,
    )
    if isinstance(tags, list) and tags and isinstance(tags[0], dict) and tags[0].get("name"):
        tag = str(tags[0]["name"])
        version, _ = strip_tag_version(tag)
        return RepoRef(
            owner=owner,
            repo=repo,
            default_branch=default_branch,
            description=description,
            homepage=homepage,
            license_expr=license_expr,
            version=version,
            ref=tag,
            tag=tag,
            untagged=False,
            release_assets=[],
        )

    commit = fetch_json(
        f"{GITHUB_API}/repos/{owner}/{repo}/commits/{quote(default_branch, safe='')}",
        for_github=True,
    )
    sha = str(commit["sha"])
    commit_date = str(
        commit.get("commit", {}).get("committer", {}).get("date")
        or commit.get("commit", {}).get("author", {}).get("date")
        or "1970-01-01"
    )[:10]
    return RepoRef(
        owner=owner,
        repo=repo,
        default_branch=default_branch,
        description=description,
        homepage=homepage,
        license_expr=license_expr,
        version=f"0-unstable-{commit_date}",
        ref=sha,
        tag=None,
        untagged=True,
        release_assets=[],
    )


def fetch_repo_tree(repo_ref: RepoRef) -> list[str]:
    encoded_ref = quote(repo_ref.ref, safe="")
    tree_data = fetch_json(
        f"{GITHUB_API}/repos/{repo_ref.owner}/{repo_ref.repo}/git/trees/{encoded_ref}?recursive=1",
        for_github=True,
    )
    tree = tree_data.get("tree")
    if not isinstance(tree, list):
        return []
    return [
        str(entry["path"])
        for entry in tree
        if isinstance(entry, dict) and entry.get("type") == "blob" and entry.get("path")
    ]


def fetch_raw_file(repo_ref: RepoRef, rel_path: str) -> str | None:
    encoded_ref = quote(repo_ref.ref, safe="")
    encoded_path = quote(rel_path, safe="/")
    url = f"{GITHUB_RAW}/{repo_ref.owner}/{repo_ref.repo}/{encoded_ref}/{encoded_path}"
    try:
        return fetch_text(url)
    except HTTPError as exc:
        if exc.code == 404:
            return None
        raise


def fetch_hacs_json(repo_ref: RepoRef, tree_paths: list[str]) -> dict[str, Any]:
    if "hacs.json" not in tree_paths:
        return {}
    raw = fetch_raw_file(repo_ref, "hacs.json")
    if not raw:
        return {}
    try:
        parsed = json.loads(raw)
        return parsed if isinstance(parsed, dict) else {}
    except json.JSONDecodeError:
        return {}


def detect_subset(tree_paths: list[str]) -> str:
    for path in tree_paths:
        if path == "manifest.json":
            return "integrations"
        parts = path.split("/")
        if len(parts) == 3 and parts[0] == "custom_components" and parts[2] == "manifest.json":
            return "integrations"

    for path in tree_paths:
        if path.startswith("themes/") and path.endswith((".yaml", ".yml")):
            return "themes"

    return "lovelace"


def find_manifest_path(tree_paths: list[str]) -> str | None:
    candidates = [
        path
        for path in tree_paths
        if len(path.split("/")) == 3
        and path.startswith("custom_components/")
        and path.endswith("/manifest.json")
    ]
    if candidates:
        return sorted(candidates)[0]
    if "manifest.json" in tree_paths:
        return "manifest.json"
    return None


def check_ha_python_packages(
    repo_root: Path,
    system: str,
    names: list[str],
) -> dict[str, bool] | None:
    if not names:
        return {}

    nix_names = " ".join(f'"{nix_escape(name)}"' for name in names)
    expr = (
        f'let flake = builtins.getFlake "path:{repo_root}"; '
        f'pkgs = flake.inputs.nixpkgs.legacyPackages."{system}"; '
        f"ps = pkgs.home-assistant.python3Packages; "
        f"in builtins.listToAttrs (map (name: {{ inherit name; value = ps ? ${{name}}; }}) [ {nix_names} ])"
    )
    proc = subprocess.run(
        ["nix", "eval", "--json", "--impure", "--expr", expr],
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        print(
            "warning: could not evaluate home-assistant.python3Packages via nix eval; "
            f"skipping nixpkgs availability check ({proc.stderr.strip().splitlines()[-1] if proc.stderr.strip() else 'unknown error'})",
            file=sys.stderr,
        )
        return None
    parsed = json.loads(proc.stdout)
    if not isinstance(parsed, dict):
        return None
    return {str(key): bool(val) for key, val in parsed.items()}


def render_meta_block(description: str, homepage: str, license_expr: str | None) -> str:
    lines = [
        "  meta = {",
        f'    description = "{nix_escape(description)}";',
        f'    homepage = "{nix_escape(homepage)}";',
    ]
    if license_expr:
        lines.append(f"    license = {license_expr};")
    lines.append("  };")
    return "\n".join(lines)


def render_github_src_block(repo_ref: RepoRef, sri_hash: str) -> str:
    lines = [
        "  src = fetchFromGitHub {",
        f'    owner = "{nix_escape(repo_ref.owner)}";',
        f'    repo = "{nix_escape(repo_ref.repo)}";',
    ]
    if repo_ref.untagged:
        lines.append(f'    rev = "{nix_escape(repo_ref.ref)}";')
    else:
        assert repo_ref.tag is not None
        _, tag_expr = strip_tag_version(repo_ref.tag)
        lines.append(f"    tag = {tag_expr};")
    lines.append(f'    hash = "{sri_hash}";')
    lines.append("  };")
    return "\n".join(lines)


def render_passthru_block(entries: list[str]) -> str:
    if not entries:
        return ""
    body = "\n".join(entries)
    return f"  passthru = {{\n{body}\n  }};\n"


def scaffold_python_package(
    package_name: str,
    repo_root: Path,
) -> ScaffoldFile:
    data = fetch_json(f"{PYPI_API}/{quote(package_name, safe='')}/json")
    info = data.get("info")
    if not isinstance(info, dict):
        raise ValueError(f"unexpected PyPI response for {package_name}")

    real_name = str(info.get("name") or package_name)
    nix_pname = normalize_python_attr(real_name)
    version = str(info["version"])
    summary = str(info.get("summary") or f"Python package {real_name}")

    project_urls = info.get("project_urls") if isinstance(info.get("project_urls"), dict) else {}
    homepage = str(
        info.get("home_page")
        or project_urls.get("Homepage")
        or project_urls.get("Source")
        or project_urls.get("Repository")
        or f"https://pypi.org/project/{real_name}/"
    )
    raw_license = info.get("license_expression") or info.get("license")
    license_expr = map_license_expr(str(raw_license) if isinstance(raw_license, str) else None)

    urls = data.get("urls") if isinstance(data.get("urls"), list) else []
    sdist = next(
        (item for item in urls if isinstance(item, dict) and item.get("packagetype") == "sdist"),
        None,
    )
    if sdist is None or not sdist.get("url"):
        raise RuntimeError(f"PyPI package {real_name} ({version}) has no sdist archive")

    sdist_url = str(sdist["url"])
    filename = str(sdist.get("filename") or "")
    sdist_pname = real_name
    extension: str | None = None
    for ext in (".tar.gz", ".zip", ".tar.bz2", ".tar.xz"):
        suffix = f"-{version}{ext}"
        if filename.endswith(suffix):
            sdist_pname = filename[: -len(suffix)]
            if ext != ".tar.gz":
                extension = ext.lstrip(".")
            break

    # fetchPypi hashes the archive file itself rather than an unpacked tree
    sri_hash = prefetch_sri_hash(sdist_url, unpack=False)

    requires_dist = info.get("requires_dist") if isinstance(info.get("requires_dist"), list) else []
    deps: list[str] = []
    seen: set[str] = set()
    for req in requires_dist:
        if not isinstance(req, str):
            continue
        dep_name = parse_pep508_requirement(req, skip_optional=True)
        if not dep_name or dep_name == nix_pname or dep_name in seen:
            continue
        if not NIX_IDENT_RE.match(dep_name):
            continue
        seen.add(dep_name)
        deps.append(dep_name)
    deps.sort()

    base_args = ["lib", "buildPythonPackage", "fetchPypi", "setuptools"]
    fn_args = [*base_args, *(dep for dep in deps if dep not in base_args)]
    args_block = ",\n".join(f"  {arg}" for arg in fn_args)

    src_lines = ["  src = fetchPypi {"]
    if sdist_pname == nix_pname:
        src_lines.append("    inherit pname version;")
    else:
        src_lines.append(f'    pname = "{nix_escape(sdist_pname)}";')
        src_lines.append("    inherit version;")
    if extension:
        src_lines.append(f'    extension = "{extension}";')
    src_lines.append(f'    hash = "{sri_hash}";')
    src_lines.append("  };")
    src_block = "\n".join(src_lines)

    deps_block = ""
    if deps:
        dep_lines = "\n".join(f"    {dep}" for dep in deps)
        deps_block = f"\n  dependencies = [\n{dep_lines}\n  ];\n"

    import_name = nix_pname.replace("-", "_")
    meta_block = render_meta_block(summary, homepage, license_expr)

    content = (
        f"{{\n{args_block},\n}}:\n\n"
        f"buildPythonPackage rec {{\n"
        f'  pname = "{nix_escape(nix_pname)}";\n'
        f'  version = "{nix_escape(version)}";\n'
        f"  pyproject = true;\n\n"
        f"{src_block}\n\n"
        f"  build-system = [\n"
        f"    setuptools\n"
        f"  ];\n"
        f"{deps_block}\n"
        f"  doCheck = false;\n\n"
        f'  pythonImportsCheck = [ "{nix_escape(import_name)}" ];\n\n'
        f"{meta_block}\n"
        f"}}\n"
    )
    return ScaffoldFile(
        path=repo_root / "pkgs" / "python" / nix_pname / "package.nix",
        content=format_nix(content),
        notes=[],
    )


def scaffold_integration(
    repo_ref: RepoRef,
    tree_paths: list[str],
    hacs_data: dict[str, Any],
    repo_root: Path,
    system: str,
) -> list[ScaffoldFile]:
    manifest_path = find_manifest_path(tree_paths)
    if manifest_path is None:
        raise RuntimeError(f"could not locate manifest.json in {repo_ref.owner}/{repo_ref.repo}")

    manifest_raw = fetch_raw_file(repo_ref, manifest_path)
    if manifest_raw is None:
        raise RuntimeError(f"could not download {manifest_path}")
    manifest = json.loads(manifest_raw)

    domain = str(manifest.get("domain") or "").strip()
    if not domain:
        parts = manifest_path.split("/")
        domain = parts[1] if len(parts) == 3 else normalize_nix_pname(repo_ref.repo).replace("-", "_")

    description = repo_ref.description or str(manifest.get("name") or f"Home Assistant {domain} integration")
    homepage = repo_ref.homepage or str(manifest.get("documentation") or f"https://github.com/{repo_ref.owner}/{repo_ref.repo}")

    raw_reqs = manifest.get("requirements") if isinstance(manifest.get("requirements"), list) else []
    py_reqs: list[str] = []
    seen_reqs: set[str] = set()
    for req in raw_reqs:
        if not isinstance(req, str):
            continue
        attr = parse_pep508_requirement(req, skip_optional=True)
        if not attr or attr in seen_reqs or not NIX_IDENT_RE.match(attr):
            continue
        seen_reqs.add(attr)
        py_reqs.append(attr)
    py_reqs.sort()

    generated_files: list[ScaffoldFile] = []
    notes: list[str] = []

    local_py_dir = repo_root / "pkgs" / "python"
    unknown_reqs = [req for req in py_reqs if not (local_py_dir / req / "package.nix").is_file()]
    availability = check_ha_python_packages(repo_root, system, unknown_reqs)

    if availability is not None:
        missing_reqs = [req for req in unknown_reqs if not availability.get(req, False)]
        for missing in missing_reqs:
            try:
                py_file = scaffold_python_package(missing, repo_root)
                generated_files.append(py_file)
                notes.append(f"scaffolded missing Python dependency: {missing}")
            except Exception as exc:
                notes.append(f"failed to scaffold Python dependency {missing}: {exc}")
    elif unknown_reqs:
        notes.append(
            "unchecked Python requirements (verify availability in home-assistant.python3Packages): "
            + ", ".join(unknown_reqs)
        )

    raw_deps = manifest.get("dependencies") if isinstance(manifest.get("dependencies"), list) else []
    ha_components = sorted({str(dep).strip() for dep in raw_deps if isinstance(dep, str) and dep.strip()})
    needs_bluetooth = "bluetooth" in ha_components or "bluetooth_adapters" in ha_components

    archive_url = f"https://github.com/{repo_ref.owner}/{repo_ref.repo}/archive/{quote(repo_ref.ref, safe='')}.tar.gz"
    sri_hash = prefetch_sri_hash(archive_url, unpack=True)

    base_args = ["lib", "buildHomeAssistantComponent", "fetchFromGitHub"]
    fn_args = [*base_args, *(req for req in py_reqs if req not in base_args)]
    args_block = ",\n".join(f"  {arg}" for arg in fn_args)
    src_block = render_github_src_block(repo_ref, sri_hash)

    deps_block = ""
    if py_reqs:
        dep_lines = "\n".join(f"    {req}" for req in py_reqs)
        deps_block = f"\n  dependencies = [\n{dep_lines}\n  ];\n"

    passthru_entries: list[str] = []
    min_ha = hacs_data.get("homeassistant")
    if isinstance(min_ha, str) and min_ha.strip():
        passthru_entries.append(f'    minHomeAssistantVersion = "{nix_escape(min_ha.strip())}";')
    if ha_components:
        comp_lines = "\n".join(f'      "{nix_escape(comp)}"' for comp in ha_components)
        passthru_entries.append(f"    requiredComponents = [\n{comp_lines}\n    ];")
    if needs_bluetooth:
        passthru_entries.append("    hassPermissions = {\n      bluetooth = true;\n    };")
    if repo_ref.untagged:
        passthru_entries.append('    nixUpdateArgs = [ "--version=branch" ];')
    passthru_block = render_passthru_block(passthru_entries)

    meta_block = render_meta_block(description, homepage, repo_ref.license_expr)

    content = (
        f"{{\n{args_block},\n}}:\n\n"
        f"buildHomeAssistantComponent rec {{\n"
        f'  owner = "{nix_escape(repo_ref.owner)}";\n'
        f'  domain = "{nix_escape(domain)}";\n'
        f'  version = "{nix_escape(repo_ref.version)}";\n\n'
        f"{src_block}\n"
        f"{deps_block}\n"
        f"{passthru_block}"
        f"{meta_block}\n"
        f"}}\n"
    )
    generated_files.append(
        ScaffoldFile(
            path=repo_root / "pkgs" / "integrations" / domain / "package.nix",
            content=format_nix(content),
            notes=notes,
        )
    )
    return generated_files


def select_single_js_asset(
    release_assets: list[dict[str, Any]],
    hacs_data: dict[str, Any],
) -> dict[str, Any] | None:
    js_assets = [
        asset
        for asset in release_assets
        if isinstance(asset, dict)
        and isinstance(asset.get("name"), str)
        and asset["name"].endswith(".js")
        and isinstance(asset.get("browser_download_url"), str)
    ]
    if len(js_assets) == 1:
        return js_assets[0]

    preferred = hacs_data.get("filename")
    if isinstance(preferred, str) and preferred.endswith(".js"):
        for asset in js_assets:
            if asset["name"] == preferred:
                return asset
    return None


def scaffold_lovelace(
    repo_ref: RepoRef,
    tree_paths: list[str],
    hacs_data: dict[str, Any],
    repo_root: Path,
    system: str,
) -> ScaffoldFile:
    pname = normalize_nix_pname(repo_ref.repo)
    description = repo_ref.description or f"Home Assistant Lovelace card {pname}"
    meta_block = render_meta_block(description, repo_ref.homepage, repo_ref.license_expr)

    passthru_entries: list[str] = []
    min_ha = hacs_data.get("homeassistant")
    if isinstance(min_ha, str) and min_ha.strip():
        passthru_entries.append(f'    minHomeAssistantVersion = "{nix_escape(min_ha.strip())}";')
    if repo_ref.untagged:
        passthru_entries.append('    nixUpdateArgs = [ "--version=branch" ];')
    passthru_block = render_passthru_block(passthru_entries)

    js_asset = select_single_js_asset(repo_ref.release_assets, hacs_data)
    if js_asset is not None and repo_ref.tag is not None:
        download_url = str(js_asset["browser_download_url"])
        sri_hash = prefetch_sri_hash(download_url, unpack=False)
        _, tag_expr = strip_tag_version(repo_ref.tag)
        tag_segment = "${version}" if tag_expr == "version" else nix_escape(tag_expr.strip('"'))
        raw_asset_name = str(js_asset["name"])
        escaped_asset = nix_escape(raw_asset_name).replace(nix_escape(repo_ref.version), "${version}")
        encoded_asset = quote(raw_asset_name, safe="._-").replace(quote(repo_ref.version, safe="._-"), "${version}")
        entrypoint_line = (
            f'  entrypoint = "{escaped_asset}";\n\n'
            if raw_asset_name != f"{pname}.js"
            else ""
        )
        nix_url = (
            f"https://github.com/{quote(repo_ref.owner, safe='')}/{quote(repo_ref.repo, safe='')}"
            f"/releases/download/{tag_segment}/{encoded_asset}"
        )
        content = (
            "{\n"
            "  lib,\n"
            "  buildLovelaceAsset,\n"
            "  fetchurl,\n"
            "}:\n\n"
            "buildLovelaceAsset rec {\n"
            f'  pname = "{nix_escape(pname)}";\n'
            f'  version = "{nix_escape(repo_ref.version)}";\n\n'
            f"{entrypoint_line}"
            "  src = fetchurl {\n"
            f'    url = "{nix_url}";\n'
            f'    hash = "{sri_hash}";\n'
            "  };\n\n"
            f"{passthru_block}"
            f"{meta_block}\n"
            "}\n"
        )
        return ScaffoldFile(
            path=repo_root / "pkgs" / "lovelace" / pname / "package.nix",
            content=format_nix(content),
            notes=[],
        )

    archive_url = f"https://github.com/{repo_ref.owner}/{repo_ref.repo}/archive/{quote(repo_ref.ref, safe='')}.tar.gz"
    sri_hash = prefetch_sri_hash(archive_url, unpack=True)
    src_block = render_github_src_block(repo_ref, sri_hash)

    if "package-lock.json" in tree_paths:
        content = (
            "{\n"
            "  lib,\n"
            "  buildLovelaceNpmPackage,\n"
            "  fetchFromGitHub,\n"
            "}:\n\n"
            "buildLovelaceNpmPackage rec {\n"
            f'  pname = "{nix_escape(pname)}";\n'
            f'  version = "{nix_escape(repo_ref.version)}";\n\n'
            f"{src_block}\n\n"
            "  npmDepsHash = lib.fakeHash;\n\n"
            f"{passthru_block}"
            f"{meta_block}\n"
            "}\n"
        )
        note = (
            f"replace lib.fakeHash by running: "
            f"nix-update --flake legacyPackages.{system}.lovelace.{pname} --version=skip"
        )
        return ScaffoldFile(
            path=repo_root / "pkgs" / "lovelace" / pname / "package.nix",
            content=format_nix(content),
            notes=[note],
        )

    has_dist_js = any(path.startswith("dist/") and path.endswith(".js") for path in tree_paths)
    copy_glob = "dist/*.js" if has_dist_js else "*.js"
    content = (
        "{\n"
        "  lib,\n"
        "  stdenvNoCC,\n"
        "  fetchFromGitHub,\n"
        "}:\n\n"
        "stdenvNoCC.mkDerivation rec {\n"
        f'  pname = "{nix_escape(pname)}";\n'
        f'  version = "{nix_escape(repo_ref.version)}";\n\n'
        f"{src_block}\n\n"
        "  dontBuild = true;\n\n"
        "  installPhase = ''\n"
        "    runHook preInstall\n"
        "    mkdir -p $out\n"
        f"    cp {copy_glob} $out/\n"
        "    runHook postInstall\n"
        "  '';\n\n"
        f"{passthru_block}"
        f"{meta_block}\n"
        "}\n"
    )
    return ScaffoldFile(
        path=repo_root / "pkgs" / "lovelace" / pname / "package.nix",
        content=format_nix(content),
        notes=[],
    )


def scaffold_theme(
    repo_ref: RepoRef,
    hacs_data: dict[str, Any],
    repo_root: Path,
) -> ScaffoldFile:
    pname = normalize_nix_pname(repo_ref.repo)
    description = repo_ref.description or f"Home Assistant theme {pname}"
    archive_url = f"https://github.com/{repo_ref.owner}/{repo_ref.repo}/archive/{quote(repo_ref.ref, safe='')}.tar.gz"
    sri_hash = prefetch_sri_hash(archive_url, unpack=True)
    src_block = render_github_src_block(repo_ref, sri_hash)

    passthru_entries = ["    isHomeAssistantTheme = true;"]
    min_ha = hacs_data.get("homeassistant")
    if isinstance(min_ha, str) and min_ha.strip():
        passthru_entries.append(f'    minHomeAssistantVersion = "{nix_escape(min_ha.strip())}";')
    if repo_ref.untagged:
        passthru_entries.append('    nixUpdateArgs = [ "--version=branch" ];')
    passthru_block = render_passthru_block(passthru_entries)
    meta_block = render_meta_block(description, repo_ref.homepage, repo_ref.license_expr)

    content = (
        "{\n"
        "  lib,\n"
        "  stdenvNoCC,\n"
        "  fetchFromGitHub,\n"
        "}:\n\n"
        "stdenvNoCC.mkDerivation rec {\n"
        f'  pname = "{nix_escape(pname)}";\n'
        f'  version = "{nix_escape(repo_ref.version)}";\n\n'
        f"{src_block}\n\n"
        "  dontBuild = true;\n\n"
        "  installPhase = ''\n"
        "    runHook preInstall\n"
        "    find themes -type f \\( -name '*.yaml' -o -name '*.yml' \\) -exec install -Dm0644 -t \"$out/themes\" {} +\n"
        "    runHook postInstall\n"
        "  '';\n\n"
        f"{passthru_block}"
        f"{meta_block}\n"
        "}\n"
    )
    return ScaffoldFile(
        path=repo_root / "pkgs" / "themes" / pname / "package.nix",
        content=format_nix(content),
        notes=[],
    )


def write_scaffold_files(files: list[ScaffoldFile], force: bool, dry_run: bool) -> None:
    if not dry_run and not force:
        existing = [item.path for item in files if item.path.exists()]
        if existing:
            joined = ", ".join(str(path) for path in existing)
            raise FileExistsError(f"refusing to overwrite existing file(s): {joined} (pass --force to overwrite)")

    for item in files:
        if dry_run:
            print(f"--- {item.path} ---")
            sys.stdout.write(item.content)
        else:
            item.path.parent.mkdir(parents=True, exist_ok=True)
            item.path.write_text(item.content, encoding="utf-8")
            print(f"wrote {item.path}")

        for note in item.notes:
            print(f"note: {note}")


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Scaffold a nix-hassle package from GitHub or PyPI.",
    )
    parser.add_argument(
        "target",
        help="GitHub owner/repo, https://github.com/owner/repo, or a PyPI package name with --subset python / --pypi.",
    )
    parser.add_argument(
        "--subset",
        choices=["auto", "integrations", "lovelace", "themes", "python"],
        default="auto",
        help="Target package subset (default: auto).",
    )
    parser.add_argument(
        "--pypi",
        action="store_true",
        help="Treat target as a PyPI package name (shorthand for --subset python).",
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
        "--force",
        action="store_true",
        help="Overwrite existing package.nix files.",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Print generated Nix files without writing to disk.",
    )
    parser.add_argument(
        "--no-readme",
        action="store_true",
        help="Skip updating readme.md after scaffolding.",
    )
    return parser


def sync_readme(repo_root: Path, system: str) -> None:
    readme_path = repo_root / "readme.md"
    if not readme_path.is_file():
        return
    sibling = Path(__file__).resolve().parent / "sync-readme.py"
    sync_script = sibling if sibling.is_file() else repo_root / "scripts" / "sync-readme.py"
    if not sync_script.is_file():
        print("warning: sync-readme.py not found; skipping readme.md sync", file=sys.stderr)
        return

    proc = subprocess.run(
        [
            sys.executable,
            str(sync_script),
            "--repo-root",
            str(repo_root),
            "--system",
            system,
        ],
        cwd=repo_root,
        capture_output=True,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout).strip()
        print(
            f"warning: could not update readme.md automatically (run `nix run .#sync-readme` after fixing):\n{detail}",
            file=sys.stderr,
        )
        return
    if proc.stdout.strip():
        print(proc.stdout.strip())


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)

    subset = args.subset
    if args.pypi:
        if subset not in {"auto", "python"}:
            parser.error("--pypi cannot be combined with --subset other than python")
        subset = "python"

    repo_root = args.repo_root.resolve() if args.repo_root else detect_repo_root()
    system = args.system or detect_system()

    try:
        if subset == "python":
            files = [scaffold_python_package(args.target, repo_root)]
        else:
            owner, repo = parse_github_target(args.target)
            repo_ref = resolve_github_repo(owner, repo)
            tree_paths = fetch_repo_tree(repo_ref)
            hacs_data = fetch_hacs_json(repo_ref, tree_paths)
            resolved_subset = detect_subset(tree_paths) if subset == "auto" else subset

            if resolved_subset == "integrations":
                files = scaffold_integration(repo_ref, tree_paths, hacs_data, repo_root, system)
            elif resolved_subset == "themes":
                files = [scaffold_theme(repo_ref, hacs_data, repo_root)]
            else:
                files = [scaffold_lovelace(repo_ref, tree_paths, hacs_data, repo_root, system)]

        write_scaffold_files(files, force=args.force, dry_run=args.dry_run)
        if not args.dry_run and not args.no_readme:
            sync_readme(repo_root, system)
    except (HTTPError, URLError) as exc:
        hint = ""
        if isinstance(exc, HTTPError) and exc.code in {403, 429} and not (
            os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN")
        ):
            hint = " (set GITHUB_TOKEN or GH_TOKEN to avoid GitHub API rate limits)"
        print(f"error: HTTP request failed: {exc}{hint}", file=sys.stderr)
        return 1
    except Exception as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
