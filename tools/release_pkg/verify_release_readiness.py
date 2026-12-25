#!/usr/bin/env python3
"""Windows Standalone Release Packaging Readiness Verifier for RealmGDX.

Deterministic, read-only CLI audit that verifies everything required to export
and ship a clean Windows x86_64 standalone build of RealmGDX:

  1. project_godot       game/project.godot parses cleanly and run/main_scene exists
  2. export_presets      game/export_presets.cfg defines runnable "Windows Desktop" x86_64
                         preset with clean exclude_filter / include_filter rules
  3. gdextensions        Native C++ Chronicle (*.gdextension + Windows x86_64 PE .dll)
                         and sibling GDExtensions exist on disk and match configured paths
  4. playable_scenes     All 7 playable scenes (launcher, menu, valley, hamlet, inn,
                         dungeon, slice) exist, parse as [gd_scene], and reference valid scripts
  5. data_roots          Required data/ config, input, UI skin, culture, magic, and surfacing
                         JSON files exist and parse cleanly
  6. hygiene             Zero leaked secrets/credentials or hardcoded user/absolute paths in
                         game/export_presets.cfg, game/project.godot, and game/*.gdextension

Usage:
  python tools/release_pkg/verify_release_readiness.py --root . --strict
  python tools/release_pkg/verify_release_readiness.py --root . --strict --json report.json --out report.md

Exit codes:
  0  Audit passed (0 error findings, or --strict not set)
  1  --strict enabled and at least one error-severity finding was reported
  2  Invalid CLI arguments or missing repository root directory

Python 3.11+ standard library only. Read-only unless --json / --out is supplied.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Any

sys.dont_write_bytecode = True

TOOL_VERSION = "1.0.0"

PLAYABLE_SCENES: dict[str, str] = {
    "launcher": "game/scenes/launcher.tscn",
    "menu": "game/scenes/menu/main_menu.tscn",
    "valley": "game/scenes/valley/living_valley.tscn",
    "hamlet": "game/scenes/hamlet/hamlet_demo.tscn",
    "inn": "game/scenes/inn/inn_evening.tscn",
    "dungeon": "game/scenes/dungeon/dungeon.tscn",
    "slice": "game/scenes/slice/slice.tscn",
}

REQUIRED_DATA_FILES: tuple[str, ...] = (
    "data/config/schema.json",
    "data/config/client_prefs.json",
    "data/input/actions.json",
    "data/surfacing/channels.json",
    "data/magic/materials.json",
    "data/combat/profiles.json",
    "data/combat/voxel_gear_volumes.json",
    "data/world/roadside_vignettes.json",
)

REQUIRED_DATA_GLOBS: dict[str, tuple[str, tuple[str, ...]]] = {
    "ui_skins": ("data/themes/fantasy/ui", ("neutral.json", "dark.json")),
    "cultures": ("data/cultures", ("_index.json", "hearthfolk.json")),
    "ai_tables": (
        "data/ai",
        (
            "valley_clock.json",
            "belorgard_places.json",
            "belorgard_residents.json",
            "combat_enemies.json",
            "road_traffic.json",
            "wildlife.json",
        ),
    ),
}

REQUIRED_EXCLUDE_TOKENS: tuple[str, ...] = (
    "*/tests/*",
    "*/tools/*",
    "*.uid",
    "*.import",
)

FORBIDDEN_EXCLUDE_TOKENS: tuple[str, ...] = (
    "*.gd",
    "*.tscn",
    "*.tres",
    "*.gdextension",
    "*.dll",
    "*.json",
    "*.ttf",
    "*.otf",
    "*.mp3",
    "*.wav",
)

# Regex patterns for hardcoded personal/absolute paths and secret leakage
ABS_PATH_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    ("windows_drive_path", re.compile(r"""(?<![A-Za-z0-9_])[A-Za-z]:[/\\]""")),
    ("windows_unc_path", re.compile(r"""\\\\[A-Za-z0-9_.-]+\\[A-Za-z0-9_.-]+""")),
    ("macos_user_path", re.compile(r"""/Users/[A-Za-z0-9._-]+""")),
    ("linux_home_path", re.compile(r"""/home/[A-Za-z0-9._-]+""")),
    ("windows_user_env", re.compile(r"""%USERPROFILE%|%HOMEPATH%|\$HOME""", re.IGNORECASE)),
)

SECRET_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    ("private_key_block", re.compile(r"BEGIN [A-Z0-9 ]*PRIVATE KEY")),
    ("github_pat", re.compile(r"\b(?:ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})\b")),
    ("aws_access_key", re.compile(r"\bAKIA[0-9A-Z]{16}\b")),
    ("openai_or_api_sk", re.compile(r"\bsk-[A-Za-z0-9]{20,}\b")),
    ("slack_token", re.compile(r"\bxox[baprs]-[A-Za-z0-9-]{10,}\b")),
    ("google_api_key", re.compile(r"\bAIza[0-9A-Za-z_-]{35}\b")),
    (
        "nonempty_credential_key",
        re.compile(
            r"""^\s*(?:[A-Za-z0-9_./-]*(?:password|secret|token|api_key|encryption_key|codesign/identity|codesign/password))\s*=\s*"([^"]+)"\s*$""",
            re.IGNORECASE,
        ),
    ),
    (
        "nonempty_ssh_host",
        re.compile(r"""^\s*ssh_remote_deploy/host\s*=\s*"([^"]+)"\s*$""", re.IGNORECASE),
    ),
)

SECTION_RE = re.compile(r"^\s*\[([^\]]+)\]\s*$")
KV_RE = re.compile(r"^\s*([A-Za-z0-9_./-]+)\s*=\s*(.*?)\s*$")
EXT_RES_PATH_RE = re.compile(r"""\[ext_resource\b[^\]]*\bpath="([^"]+)"[^\]]*\]""")


@dataclass
class Finding:
    check: str
    severity: str  # "error" | "warning" | "info"
    subject: str
    message: str


@dataclass
class CheckResult:
    name: str
    ok: bool
    summary: str
    details: dict[str, Any] = field(default_factory=dict)


def _strip_quotes(raw: str) -> str:
    val = raw.strip()
    if len(val) >= 2 and val[0] == '"' and val[-1] == '"':
        return val[1:-1]
    return val


def parse_godot_cfg(text: str) -> dict[str, dict[str, str]]:
    """Parse Godot-style INI/CFG files (project.godot, export_presets.cfg, *.gdextension).

    Handles multiline quoted strings gracefully without failing on Godot-specific types
    like PackedStringArray(...) or Vector4(...).
    """
    sections: dict[str, dict[str, str]] = {"": {}}
    current = ""
    lines = text.splitlines()
    i = 0
    while i < len(lines):
        raw_line = lines[i]
        stripped = raw_line.strip()
        if not stripped or stripped.startswith(";") or stripped.startswith("#"):
            i += 1
            continue
        sec_m = SECTION_RE.match(stripped)
        if sec_m:
            current = sec_m.group(1).strip()
            sections.setdefault(current, {})
            i += 1
            continue
        kv_m = KV_RE.match(raw_line)
        if kv_m:
            key = kv_m.group(1).strip()
            val = kv_m.group(2).strip()
            # Accumulate multiline quoted string or multiline brace block
            if val.startswith('"') and (len(val) == 1 or not val.endswith('"')):
                parts = [val]
                i += 1
                while i < len(lines):
                    parts.append(lines[i])
                    if lines[i].rstrip().endswith('"'):
                        break
                    i += 1
                val = "\n".join(parts)
            elif val.startswith("{") and not val.endswith("}"):
                parts = [val]
                depth = val.count("{") - val.count("}")
                i += 1
                while i < len(lines) and depth > 0:
                    parts.append(lines[i])
                    depth += lines[i].count("{") - lines[i].count("}")
                    i += 1
                val = "\n".join(parts)
            sections.setdefault(current, {})[key] = val
        i += 1
    return sections


def _split_filter_tokens(raw_filter: str) -> list[str]:
    return [tok.strip() for tok in raw_filter.split(",") if tok.strip()]


def _res_to_disk(game_dir: Path, res_path: str) -> Path | None:
    if not res_path.startswith("res://"):
        return None
    rel = res_path[len("res://") :].lstrip("/\\")
    if not rel:
        return None
    return (game_dir / Path(rel)).resolve()


def _is_within(child: Path, parent: Path) -> bool:
    try:
        child.resolve().relative_to(parent.resolve())
        return True
    except ValueError:
        return False


def _is_windows_pe(path: Path) -> bool:
    try:
        with path.open("rb") as fh:
            return fh.read(2) == b"MZ"
    except OSError:
        return False


def check_project_godot(root: Path, findings: list[Finding]) -> CheckResult:
    game_dir = root / "game"
    proj_path = game_dir / "project.godot"
    if not proj_path.is_file():
        findings.append(
            Finding("project_godot", "error", "game/project.godot", "Missing game/project.godot")
        )
        return CheckResult("project_godot", False, "Missing game/project.godot")

    try:
        raw = proj_path.read_text(encoding="utf-8")
    except OSError as exc:
        findings.append(
            Finding("project_godot", "error", "game/project.godot", f"Unable to read file: {exc}")
        )
        return CheckResult("project_godot", False, "Unreadable game/project.godot")

    cfg = parse_godot_cfg(raw)
    config_ver = cfg.get("", {}).get("config_version", "")
    app = cfg.get("application", {})
    app_name = _strip_quotes(app.get("config/name", ""))
    main_scene = _strip_quotes(app.get("run/main_scene", ""))

    ok = True
    if config_ver != "5":
        findings.append(
            Finding(
                "project_godot",
                "error",
                "game/project.godot",
                f"Expected config_version=5 for Godot 4.x, found '{config_ver or '<missing>'}'",
            )
        )
        ok = False

    if not app_name:
        findings.append(
            Finding("project_godot", "error", "game/project.godot", "Missing [application] config/name")
        )
        ok = False

    main_scene_disk = ""
    if not main_scene:
        findings.append(
            Finding("project_godot", "error", "game/project.godot", "Missing [application] run/main_scene")
        )
        ok = False
    else:
        resolved = _res_to_disk(game_dir, main_scene)
        if resolved is None or not _is_within(resolved, game_dir) or not resolved.is_file():
            findings.append(
                Finding(
                    "project_godot",
                    "error",
                    "game/project.godot",
                    f"run/main_scene '{main_scene}' does not exist on disk",
                )
            )
            ok = False
        elif resolved.suffix.lower() != ".tscn":
            findings.append(
                Finding(
                    "project_godot",
                    "error",
                    "game/project.godot",
                    f"run/main_scene '{main_scene}' is not a .tscn scene file",
                )
            )
            ok = False
        else:
            main_scene_disk = resolved.relative_to(root.resolve()).as_posix()

    return CheckResult(
        name="project_godot",
        ok=ok,
        summary=(
            f"Valid Godot 4 project '{app_name}' (main_scene={main_scene})"
            if ok
            else "game/project.godot validation failed"
        ),
        details={
            "config_version": config_ver,
            "app_name": app_name,
            "main_scene": main_scene,
            "main_scene_disk": main_scene_disk,
        },
    )


def check_export_presets(root: Path, findings: list[Finding]) -> CheckResult:
    cfg_path = root / "game" / "export_presets.cfg"
    if not cfg_path.is_file():
        findings.append(
            Finding("export_presets", "error", "game/export_presets.cfg", "Missing game/export_presets.cfg")
        )
        return CheckResult("export_presets", False, "Missing game/export_presets.cfg")

    try:
        raw = cfg_path.read_text(encoding="utf-8")
    except OSError as exc:
        findings.append(
            Finding("export_presets", "error", "game/export_presets.cfg", f"Unable to read file: {exc}")
        )
        return CheckResult("export_presets", False, "Unreadable game/export_presets.cfg")

    cfg = parse_godot_cfg(raw)
    win_preset_key: str | None = None
    for sec_name, sec_vals in cfg.items():
        if re.fullmatch(r"preset\.\d+", sec_name):
            name = _strip_quotes(sec_vals.get("name", ""))
            platform = _strip_quotes(sec_vals.get("platform", ""))
            if name == "Windows Desktop" and platform == "Windows Desktop":
                win_preset_key = sec_name
                break

    if win_preset_key is None:
        findings.append(
            Finding(
                "export_presets",
                "error",
                "game/export_presets.cfg",
                'Missing runnable preset with name="Windows Desktop" and platform="Windows Desktop"',
            )
        )
        return CheckResult("export_presets", False, 'Missing "Windows Desktop" preset')

    preset = cfg[win_preset_key]
    options = cfg.get(f"{win_preset_key}.options", {})
    ok = True

    runnable = preset.get("runnable", "").strip().lower()
    if runnable != "true":
        findings.append(
            Finding("export_presets", "error", win_preset_key, f"Expected runnable=true, found '{runnable}'")
        )
        ok = False

    arch = _strip_quotes(options.get("binary_format/architecture", ""))
    if arch != "x86_64":
        findings.append(
            Finding(
                "export_presets",
                "error",
                f"{win_preset_key}.options",
                f'Expected binary_format/architecture="x86_64", found "{arch}"',
            )
        )
        ok = False

    export_filter = _strip_quotes(preset.get("export_filter", ""))
    if export_filter != "all_resources":
        findings.append(
            Finding(
                "export_presets",
                "error",
                win_preset_key,
                f'Expected export_filter="all_resources", found "{export_filter}"',
            )
        )
        ok = False

    export_path = _strip_quotes(preset.get("export_path", ""))
    if not export_path or not export_path.lower().endswith(".exe"):
        findings.append(
            Finding(
                "export_presets",
                "error",
                win_preset_key,
                f'Expected relative Windows .exe export_path, found "{export_path}"',
            )
        )
        ok = False
    elif Path(export_path).is_absolute() or re.match(r"^[A-Za-z]:[/\\]", export_path):
        findings.append(
            Finding(
                "export_presets",
                "error",
                win_preset_key,
                f'export_path must be relative, not absolute: "{export_path}"',
            )
        )
        ok = False

    exclude_tokens = _split_filter_tokens(_strip_quotes(preset.get("exclude_filter", "")))
    exclude_set = set(exclude_tokens)
    missing_excludes = [tok for tok in REQUIRED_EXCLUDE_TOKENS if tok not in exclude_set]
    if missing_excludes:
        findings.append(
            Finding(
                "export_presets",
                "error",
                f"{win_preset_key}.exclude_filter",
                f"exclude_filter missing required dev/test exclusion patterns: {', '.join(missing_excludes)}",
            )
        )
        ok = False

    bad_excludes = [tok for tok in FORBIDDEN_EXCLUDE_TOKENS if tok in exclude_set]
    if bad_excludes:
        findings.append(
            Finding(
                "export_presets",
                "error",
                f"{win_preset_key}.exclude_filter",
                f"exclude_filter strips required runtime asset patterns: {', '.join(bad_excludes)}",
            )
        )
        ok = False

    include_tokens = _split_filter_tokens(_strip_quotes(preset.get("include_filter", "")))
    if "*.json" not in include_tokens:
        findings.append(
            Finding(
                "export_presets",
                "error",
                f"{win_preset_key}.include_filter",
                'include_filter must include "*.json" so runtime JSON assets in game/ are packed',
            )
        )
        ok = False

    return CheckResult(
        name="export_presets",
        ok=ok,
        summary=(
            f'Valid "Windows Desktop" x86_64 preset ({win_preset_key}, {len(exclude_tokens)} exclusions)'
            if ok
            else "game/export_presets.cfg validation failed"
        ),
        details={
            "preset_section": win_preset_key,
            "architecture": arch,
            "export_filter": export_filter,
            "export_path": export_path,
            "include_filter": include_tokens,
            "exclude_filter": exclude_tokens,
        },
    )


def check_gdextensions(root: Path, findings: list[Finding]) -> CheckResult:
    game_dir = root / "game"
    ext_files = sorted(game_dir.glob("*.gdextension"))
    chronicle_ext = game_dir / "chronicle.gdextension"

    ok = True
    checked_extensions: dict[str, dict[str, Any]] = {}

    if not chronicle_ext.is_file():
        findings.append(
            Finding(
                "gdextensions",
                "error",
                "game/chronicle.gdextension",
                "Missing required Chronicle GDExtension descriptor game/chronicle.gdextension",
            )
        )
        ok = False

    for ext_path in ext_files:
        rel_ext = ext_path.relative_to(root).as_posix()
        is_chronicle = ext_path.name == "chronicle.gdextension"
        try:
            cfg = parse_godot_cfg(ext_path.read_text(encoding="utf-8"))
        except OSError as exc:
            findings.append(Finding("gdextensions", "error", rel_ext, f"Unreadable descriptor: {exc}"))
            ok = False
            continue

        entry_symbol = _strip_quotes(cfg.get("configuration", {}).get("entry_symbol", ""))
        libs = cfg.get("libraries", {})
        if not entry_symbol:
            findings.append(
                Finding("gdextensions", "error", rel_ext, "Missing [configuration] entry_symbol")
            )
            ok = False

        win_libs = {
            k: _strip_quotes(v)
            for k, v in libs.items()
            if k.startswith("windows.") and "x86_64" in k
        }
        if not win_libs:
            findings.append(
                Finding(
                    "gdextensions",
                    "error",
                    rel_ext,
                    "Missing Windows x86_64 [libraries] entries",
                )
            )
            ok = False

        present_dlls: dict[str, dict[str, Any]] = {}
        missing_targets: dict[str, str] = {}

        for target_key, res_dll in sorted(win_libs.items()):
            resolved = _res_to_disk(game_dir, res_dll)
            if resolved is None or not _is_within(resolved, game_dir):
                findings.append(
                    Finding(
                        "gdextensions",
                        "error",
                        f"{rel_ext}:{target_key}",
                        f"Library path '{res_dll}' is not a valid res:// path inside game/",
                    )
                )
                ok = False
                continue

            if not resolved.is_file():
                missing_targets[target_key] = res_dll
            else:
                size = resolved.stat().st_size
                valid_pe = size > 0 and _is_windows_pe(resolved)
                if not valid_pe:
                    findings.append(
                        Finding(
                            "gdextensions",
                            "error",
                            f"{rel_ext}:{target_key}",
                            f"Windows DLL '{res_dll}' is empty or not a valid PE (MZ) binary",
                        )
                    )
                    ok = False
                else:
                    present_dlls[target_key] = {
                        "res_path": res_dll,
                        "disk_path": resolved.relative_to(root.resolve()).as_posix(),
                        "bytes": size,
                    }

        if is_chronicle:
            for target_key, res_dll in sorted(missing_targets.items()):
                findings.append(
                    Finding(
                        "gdextensions",
                        "error",
                        f"{rel_ext}:{target_key}",
                        f"Required Chronicle DLL missing on disk: {res_dll}",
                    )
                )
                ok = False
        else:
            if not present_dlls and win_libs:
                findings.append(
                    Finding(
                        "gdextensions",
                        "error",
                        rel_ext,
                        f"No Windows x86_64 DLL exists on disk for {ext_path.name}",
                    )
                )
                ok = False
            elif missing_targets:
                for target_key, res_dll in sorted(missing_targets.items()):
                    findings.append(
                        Finding(
                            "gdextensions",
                            "warning",
                            f"{rel_ext}:{target_key}",
                            (
                                f"Optional/release target DLL not yet built on disk: {res_dll} "
                                f"(debug/editor DLL present; build_windows_release.ps1 stages available DLLs)"
                            ),
                        )
                    )

        checked_extensions[ext_path.name] = {
            "entry_symbol": entry_symbol,
            "present_targets": sorted(present_dlls.keys()),
            "missing_targets": sorted(missing_targets.keys()),
            "dlls": present_dlls,
        }

    return CheckResult(
        name="gdextensions",
        ok=ok,
        summary=(
            f"Verified {len(checked_extensions)} GDExtension(s) with Windows x86_64 PE DLLs"
            if ok
            else "GDExtension descriptor/DLL verification failed"
        ),
        details={"extensions": checked_extensions},
    )


def check_playable_scenes(root: Path, findings: list[Finding]) -> CheckResult:
    game_dir = root / "game"
    ok = True
    verified: dict[str, dict[str, Any]] = {}

    for scene_id, rel_path in PLAYABLE_SCENES.items():
        scene_path = root / Path(rel_path)
        if not scene_path.is_file():
            findings.append(
                Finding(
                    "playable_scenes",
                    "error",
                    rel_path,
                    f"Missing required playable scene '{scene_id}' at {rel_path}",
                )
            )
            ok = False
            verified[scene_id] = {"exists": False, "path": rel_path}
            continue

        try:
            text = scene_path.read_text(encoding="utf-8")
        except OSError as exc:
            findings.append(
                Finding("playable_scenes", "error", rel_path, f"Unreadable scene file: {exc}")
            )
            ok = False
            verified[scene_id] = {"exists": True, "readable": False, "path": rel_path}
            continue

        header_ok = text.lstrip().startswith("[gd_scene")
        if not header_ok:
            findings.append(
                Finding(
                    "playable_scenes",
                    "error",
                    rel_path,
                    f"Scene '{scene_id}' does not start with [gd_scene header",
                )
            )
            ok = False

        ext_paths = EXT_RES_PATH_RE.findall(text)
        missing_refs: list[str] = []
        for ep in ext_paths:
            if ep.startswith("res://"):
                disk_ref = _res_to_disk(game_dir, ep)
                if disk_ref is None or not _is_within(disk_ref, game_dir) or not disk_ref.is_file():
                    missing_refs.append(ep)

        if missing_refs:
            findings.append(
                Finding(
                    "playable_scenes",
                    "error",
                    rel_path,
                    f"Scene '{scene_id}' references missing ext_resource(s): {', '.join(missing_refs)}",
                )
            )
            ok = False

        verified[scene_id] = {
            "exists": True,
            "header_ok": header_ok,
            "path": rel_path,
            "ext_resources": len(ext_paths),
            "missing_refs": missing_refs,
        }

    present_count = sum(1 for v in verified.values() if v.get("exists") and v.get("header_ok") and not v.get("missing_refs"))
    return CheckResult(
        name="playable_scenes",
        ok=ok,
        summary=f"Verified {present_count}/{len(PLAYABLE_SCENES)} playable scenes and ext_resource scripts",
        details={"scenes": verified},
    )


def _validate_json_file(root: Path, path: Path, findings: list[Finding]) -> bool:
    rel = path.relative_to(root).as_posix()
    if not path.is_file():
        findings.append(Finding("data_roots", "error", rel, f"Missing required data file: {rel}"))
        return False
    try:
        parsed = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        findings.append(Finding("data_roots", "error", rel, f"Invalid JSON in {rel}: {exc}"))
        return False
    if parsed is None:
        findings.append(Finding("data_roots", "error", rel, f"JSON file {rel} decoded to null"))
        return False
    return True


def check_data_roots(root: Path, findings: list[Finding]) -> CheckResult:
    ok = True
    json_checked = 0
    glob_counts: dict[str, int] = {}

    for rel_file in REQUIRED_DATA_FILES:
        file_ok = _validate_json_file(root, root / Path(rel_file), findings)
        json_checked += 1
        if not file_ok:
            ok = False

    for label, (rel_dir, required_names) in REQUIRED_DATA_GLOBS.items():
        dir_path = root / Path(rel_dir)
        if not dir_path.is_dir():
            findings.append(
                Finding("data_roots", "error", rel_dir, f"Missing required data directory: {rel_dir}/")
            )
            ok = False
            glob_counts[label] = 0
            continue

        json_files = sorted(dir_path.rglob("*.json"))
        glob_counts[label] = len(json_files)
        if not json_files:
            findings.append(
                Finding("data_roots", "error", rel_dir, f"No .json files found under {rel_dir}/")
            )
            ok = False
            continue

        present_names = {p.name for p in json_files}
        for req_name in required_names:
            if req_name not in present_names:
                findings.append(
                    Finding(
                        "data_roots",
                        "error",
                        f"{rel_dir}/{req_name}",
                        f"Missing required {label} JSON file: {rel_dir}/{req_name}",
                    )
                )
                ok = False

        for jf in json_files:
            json_checked += 1
            if not _validate_json_file(root, jf, findings):
                ok = False

    return CheckResult(
        name="data_roots",
        ok=ok,
        summary=(
            f"Validated {json_checked} required data JSON file(s) "
            f"(ui_skins={glob_counts.get('ui_skins', 0)}, cultures={glob_counts.get('cultures', 0)}, "
            f"ai_tables={glob_counts.get('ai_tables', 0)})"
        ),
        details={"json_files_checked": json_checked, "group_counts": glob_counts},
    )


def check_hygiene(root: Path, findings: list[Finding]) -> CheckResult:
    game_dir = root / "game"
    scan_paths: list[Path] = []
    for candidate in (game_dir / "project.godot", game_dir / "export_presets.cfg"):
        if candidate.is_file():
            scan_paths.append(candidate)
    scan_paths.extend(sorted(game_dir.glob("*.gdextension")))

    ok = True
    scanned: list[str] = []
    hits = 0

    for path in scan_paths:
        rel = path.relative_to(root).as_posix()
        scanned.append(rel)
        try:
            lines = path.read_text(encoding="utf-8").splitlines()
        except OSError as exc:
            findings.append(Finding("hygiene", "error", rel, f"Unable to scan file: {exc}"))
            ok = False
            continue

        for lineno, line in enumerate(lines, start=1):
            stripped = line.strip()
            if not stripped or stripped.startswith(";") or stripped.startswith("#"):
                continue
            for pat_name, rx in ABS_PATH_PATTERNS:
                if rx.search(line):
                    findings.append(
                        Finding(
                            "hygiene",
                            "error",
                            f"{rel}:{lineno}",
                            f"Hardcoded absolute/personal path detected ({pat_name})",
                        )
                    )
                    ok = False
                    hits += 1
            for pat_name, rx in SECRET_PATTERNS:
                if rx.search(line):
                    findings.append(
                        Finding(
                            "hygiene",
                            "error",
                            f"{rel}:{lineno}",
                            f"Potential leaked secret/credential or remote host detected ({pat_name})",
                        )
                    )
                    ok = False
                    hits += 1

    return CheckResult(
        name="hygiene",
        ok=ok,
        summary=f"Scanned {len(scanned)} config file(s): {hits} secret/path hygiene hit(s)",
        details={"files_scanned": scanned, "hits": hits},
    )


def run_audit(root: Path) -> dict[str, Any]:
    root_resolved = root.resolve()
    findings: list[Finding] = []
    checks = [
        check_project_godot(root_resolved, findings),
        check_export_presets(root_resolved, findings),
        check_gdextensions(root_resolved, findings),
        check_playable_scenes(root_resolved, findings),
        check_data_roots(root_resolved, findings),
        check_hygiene(root_resolved, findings),
    ]

    error_count = sum(1 for f in findings if f.severity == "error")
    warning_count = sum(1 for f in findings if f.severity == "warning")
    passed_checks = sum(1 for c in checks if c.ok)

    canonical_payload = {
        "tool_version": TOOL_VERSION,
        "ok": error_count == 0,
        "checks": [asdict(c) for c in checks],
        "findings": [asdict(f) for f in findings],
        "summary": {
            "checks_passed": passed_checks,
            "checks_total": len(checks),
            "errors": error_count,
            "warnings": warning_count,
        },
    }
    digest = hashlib.sha256(
        json.dumps(canonical_payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
    ).hexdigest()
    canonical_payload["report_sha256"] = digest
    return canonical_payload


def render_json(report: dict[str, Any]) -> str:
    return json.dumps(report, indent=2, sort_keys=True) + "\n"


def render_markdown(report: dict[str, Any]) -> str:
    summary = report["summary"]
    status = "PASS" if report["ok"] else "FAIL"
    lines: list[str] = [
        "# RealmGDX Windows Release Readiness Report",
        "",
        f"- **Status:** `{status}`",
        f"- **Checks Passed:** `{summary['checks_passed']}/{summary['checks_total']}`",
        f"- **Errors:** `{summary['errors']}`",
        f"- **Warnings:** `{summary['warnings']}`",
        f"- **Report Digest (SHA-256):** `{report['report_sha256']}`",
        "",
        "## Checks",
        "",
        "| Check | Status | Summary |",
        "| --- | --- | --- |",
    ]
    for chk in report["checks"]:
        badge = "PASS" if chk["ok"] else "FAIL"
        lines.append(f"| `{chk['name']}` | `{badge}` | {chk['summary']} |")

    if report["findings"]:
        lines.extend(["", "## Findings", ""])
        for f in report["findings"]:
            lines.append(
                f"- **[{f['severity'].upper()}]** `{f['check']}` (`{f['subject']}`): {f['message']}"
            )
    else:
        lines.extend(["", "## Findings", "", "- None (0 errors, 0 warnings)."])

    lines.append("")
    return "\n".join(lines)


def build_arg_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        description="Verify RealmGDX Windows standalone release packaging readiness."
    )
    p.add_argument(
        "--root",
        default=".",
        help="Repository root containing game/ and data/ (default: current directory)",
    )
    p.add_argument(
        "--strict",
        action="store_true",
        help="Exit 1 if any error-severity finding is detected",
    )
    p.add_argument(
        "--json",
        dest="json_path",
        default="",
        help="Write structured JSON report to this path (use '-' for stdout)",
    )
    p.add_argument(
        "--out",
        dest="md_path",
        default="",
        help="Write Markdown report to this path",
    )
    p.add_argument(
        "--format",
        choices=("markdown", "json", "both"),
        default="markdown",
        help="Stdout report format when not suppressed by --quiet (default: markdown)",
    )
    p.add_argument(
        "--quiet",
        action="store_true",
        help="Suppress stdout report output",
    )
    return p


def main(argv: list[str] | None = None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)
    root = Path(args.root)
    if not root.is_dir():
        print(f"ERROR: repository root does not exist: {root}", file=sys.stderr)
        return 2

    report = run_audit(root)
    md_text = render_markdown(report)
    json_text = render_json(report)

    if args.md_path:
        out_p = Path(args.md_path)
        out_p.parent.mkdir(parents=True, exist_ok=True)
        out_p.write_text(md_text, encoding="utf-8")

    if args.json_path:
        if args.json_path == "-":
            sys.stdout.write(json_text)
        else:
            jp = Path(args.json_path)
            jp.parent.mkdir(parents=True, exist_ok=True)
            jp.write_text(json_text, encoding="utf-8")

    if not args.quiet and args.json_path != "-":
        if args.format == "json":
            sys.stdout.write(json_text)
        elif args.format == "both":
            sys.stdout.write(md_text)
            sys.stdout.write("\n```json\n")
            sys.stdout.write(json_text)
            sys.stdout.write("```\n")
        else:
            sys.stdout.write(md_text)

    if args.strict and not report["ok"]:
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
