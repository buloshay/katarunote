#!/usr/bin/env python3
"""Deterministic static release audit for KataruNote (語るノート)."""

from __future__ import annotations

import pathlib
import plistlib
import re
import struct
import subprocess
import sys
from dataclasses import dataclass

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCES_DIR = ROOT / "Sources"
WIDGET_DIR = ROOT / "WidgetExtension"
APPICON_DIR = ROOT / "Resources" / "Assets.xcassets" / "AppIcon.appiconset"
PRIVACY_MANIFEST = ROOT / "Resources" / "PrivacyInfo.xcprivacy"
MAIN_ENTITLEMENTS = ROOT / "Config" / "KataruNote.entitlements"
WIDGET_ENTITLEMENTS = ROOT / "Config" / "KataruNoteWidgets.entitlements"
INFO_PLIST = ROOT / "Config" / "KataruNote-Info.plist"
PROJECT_YML = ROOT / "project.yml"

RAW_CONTROL_PATTERNS: list[tuple[str, re.Pattern[str]]] = [
    ("List(", re.compile(r"(?<![A-Za-z0-9_])List\s*\(")),
    ("Form(", re.compile(r"(?<![A-Za-z0-9_])Form\s*\(")),
    ("TabView", re.compile(r"(?<![A-Za-z0-9_])TabView(?![A-Za-z0-9_])")),
    ("NavigationStack", re.compile(r"(?<![A-Za-z0-9_])NavigationStack(?![A-Za-z0-9_])")),
    ("NavigationSplitView", re.compile(r"(?<![A-Za-z0-9_])NavigationSplitView(?![A-Za-z0-9_])")),
    ("Toggle(", re.compile(r"(?<![A-Za-z0-9_])Toggle\s*\(")),
    ("Picker(", re.compile(r"(?<![A-Za-z0-9_])Picker\s*\(")),
    ("Slider(", re.compile(r"(?<![A-Za-z0-9_])Slider\s*\(")),
    ("Stepper(", re.compile(r"(?<![A-Za-z0-9_])Stepper\s*\(")),
    ("DatePicker(", re.compile(r"(?<![A-Za-z0-9_])DatePicker\s*\(")),
    ("ColorPicker(", re.compile(r"(?<![A-Za-z0-9_])ColorPicker\s*\(")),
]

PC_TERMS = ("クリック", "マウス", "ホバー")
JARGON_LEAKS = ("照妖鏡", "费曼")

PUBLIC_TYPE_RE = re.compile(
    r"^\s*(?:@[A-Za-z_][A-Za-z0-9_]*(?:\([^)]*\))?\s+)*public\s+(?:final\s+|indirect\s+|open\s+)?(class|struct|enum|protocol|actor)\b"
)
PUBLIC_FUNC_RE = re.compile(
    r"^\s*(?:@[A-Za-z_][A-Za-z0-9_]*(?:\([^)]*\))?\s+)*(?:@MainActor\s+|static\s+|class\s+|mutating\s+|override\s+)*public\s+(?:static\s+|class\s+|mutating\s+|override\s+)?func\b"
)
PUBLIC_INIT_RE = re.compile(
    r"^\s*(?:@[A-Za-z_][A-Za-z0-9_]*(?:\([^)]*\))?\s+)*(?:@MainActor\s+|convenience\s+|required\s+|override\s+)*public\s+(?:convenience\s+|required\s+|override\s+)?init[?!]?\s*\("
)
PUBLIC_PROP_RE = re.compile(
    r"^\s*(?:@[A-Za-z_][A-Za-z0-9_]*(?:\([^)]*\))?\s+)*(?:@MainActor\s+|static\s+|class\s+|override\s+)*public\s+(?:static\s+|class\s+|override\s+)?(?:var|let|typealias)\b"
)


@dataclass(frozen=True)
class MatchHit:
    path: str
    line: int
    snippet: str


def strip_swift_comments(text: str, strip_strings: bool) -> list[str]:
    """Return 1-to-1 line list with Swift comments (and optionally string literals) masked out."""
    out: list[str] = []
    n = len(text)
    i = 0
    block_depth = 0
    in_line_comment = False
    in_string = False
    in_multiline_string = False

    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""

        if in_line_comment:
            if ch == "\n":
                in_line_comment = False
                out.append("\n")
            else:
                out.append(" ")
            i += 1
            continue

        if block_depth > 0:
            if ch == "/" and nxt == "*":
                block_depth += 1
                out.append("  ")
                i += 2
                continue
            if ch == "*" and nxt == "/":
                block_depth -= 1
                out.append("  ")
                i += 2
                continue
            out.append("\n" if ch == "\n" else " ")
            i += 1
            continue

        if in_multiline_string:
            if text.startswith('"""', i):
                in_multiline_string = False
                out.append("   " if strip_strings else '"""')
                i += 3
                continue
            if ch == "\\":
                out.append("  " if strip_strings else text[i : i + 2])
                i += 2
                continue
            out.append("\n" if ch == "\n" else (" " if strip_strings else ch))
            i += 1
            continue

        if in_string:
            if ch == "\\" and i + 1 < n:
                out.append("  " if strip_strings else text[i : i + 2])
                i += 2
                continue
            if ch == '"':
                in_string = False
                out.append(" " if strip_strings else '"')
                i += 1
                continue
            if ch == "\n":
                in_string = False
                out.append("\n")
                i += 1
                continue
            out.append(" " if strip_strings else ch)
            i += 1
            continue

        if ch == "/" and nxt == "/":
            in_line_comment = True
            out.append("  ")
            i += 2
            continue

        if ch == "/" and nxt == "*":
            block_depth = 1
            out.append("  ")
            i += 2
            continue

        if text.startswith('"""', i):
            in_multiline_string = True
            out.append("   " if strip_strings else '"""')
            i += 3
            continue

        if ch == '"':
            in_string = True
            out.append(" " if strip_strings else '"')
            i += 1
            continue

        out.append(ch)
        i += 1

    return "".join(out).splitlines()


def extract_swift_string_literals(text: str) -> list[tuple[int, str]]:
    """Extract (1-based start line, literal content) for Swift string literals outside comments."""
    results: list[tuple[int, str]] = []
    n = len(text)
    i = 0
    line = 1
    block_depth = 0
    in_line_comment = False

    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""

        if in_line_comment:
            if ch == "\n":
                in_line_comment = False
                line += 1
            i += 1
            continue

        if block_depth > 0:
            if ch == "/" and nxt == "*":
                block_depth += 1
                i += 2
                continue
            if ch == "*" and nxt == "/":
                block_depth -= 1
                i += 2
                continue
            if ch == "\n":
                line += 1
            i += 1
            continue

        if ch == "/" and nxt == "/":
            in_line_comment = True
            i += 2
            continue

        if ch == "/" and nxt == "*":
            block_depth = 1
            i += 2
            continue

        if text.startswith('"""', i):
            start_line = line
            i += 3
            buf: list[str] = []
            while i < n and not text.startswith('"""', i):
                if text[i] == "\\" and i + 1 < n:
                    buf.append(text[i : i + 2])
                    if text[i + 1] == "\n":
                        line += 1
                    i += 2
                else:
                    if text[i] == "\n":
                        line += 1
                    buf.append(text[i])
                    i += 1
            i += 3
            results.append((start_line, "".join(buf)))
            continue

        if ch == '"':
            start_line = line
            i += 1
            buf = []
            while i < n and text[i] != '"':
                if text[i] == "\\" and i + 1 < n:
                    buf.append(text[i : i + 2])
                    i += 2
                elif text[i] == "\n":
                    line += 1
                    break
                else:
                    buf.append(text[i])
                    i += 1
            if i < n and text[i] == '"':
                i += 1
            results.append((start_line, "".join(buf)))
            continue

        if ch == "\n":
            line += 1
        i += 1

    return results


def read_png_metadata(path: pathlib.Path) -> tuple[int, int, bool]:
    """Verify PNG signature and read width, height, and alpha presence from IHDR / tRNS."""
    data = path.read_bytes()
    if not data.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError(f"Not a valid PNG: {path}")
    length, chunk_type = struct.unpack(">I4s", data[8:16])
    if chunk_type != b"IHDR" or length < 13:
        raise ValueError(f"Missing IHDR in PNG: {path}")
    width, height, _bit_depth, color_type, _comp, _filt, _inter = struct.unpack(">IIBBBBB", data[16:29])
    has_trns = b"tRNS" in data[: min(len(data), 4096)]
    has_alpha = color_type in (4, 6) or (color_type == 3 and has_trns)

    # Also cross-check with macOS sips when available for authoritative Apple Asset Catalog parity.
    try:
        proc = subprocess.run(
            ["sips", "-g", "pixelWidth", "-g", "pixelHeight", "-g", "hasAlpha", str(path)],
            capture_output=True,
            text=True,
            check=False,
        )
        if proc.returncode == 0:
            w_m = re.search(r"pixelWidth:\s*(\d+)", proc.stdout)
            h_m = re.search(r"pixelHeight:\s*(\d+)", proc.stdout)
            a_m = re.search(r"hasAlpha:\s*(yes|no)", proc.stdout, re.IGNORECASE)
            if w_m and h_m and a_m:
                return int(w_m.group(1)), int(h_m.group(1)), a_m.group(1).lower() == "yes"
    except FileNotFoundError:
        pass

    return width, height, has_alpha


def collect_doc_block(lines: list[str], decl_idx: int) -> list[str]:
    """Collect preceding `///` doc comments directly above attributes/declaration."""
    j = decl_idx - 1
    while j >= 0 and lines[j].strip().startswith("@"):
        j -= 1
    docs: list[str] = []
    while j >= 0 and lines[j].strip().startswith("///"):
        docs.append(lines[j].strip())
        j -= 1
    docs.reverse()
    return docs


def main() -> int:
    source_files = sorted(SOURCES_DIR.rglob("*.swift"))
    widget_files = sorted(WIDGET_DIR.rglob("*.swift"))
    all_swift_files = source_files + widget_files

    failures: list[str] = []
    print("=== KataruNote Release Static Audit ===")
    print(f"Root: {ROOT}")
    print(f"Swift files: Sources={len(source_files)}, WidgetExtension={len(widget_files)}, Total={len(all_swift_files)}\n")

    # 1. Raw system UI controls across Sources/
    raw_hits: dict[str, list[MatchHit]] = {name: [] for name, _ in RAW_CONTROL_PATTERNS}
    for f in source_files:
        rel = str(f.relative_to(ROOT))
        code_lines = strip_swift_comments(f.read_text(encoding="utf-8"), strip_strings=True)
        for idx, line in enumerate(code_lines, 1):
            for name, pat in RAW_CONTROL_PATTERNS:
                if pat.search(line):
                    raw_hits[name].append(MatchHit(rel, idx, line.strip()))
    total_raw = sum(len(v) for v in raw_hits.values())
    print(f"[{'PASS' if total_raw == 0 else 'FAIL'}] 1. Raw system UI controls in Sources/: {total_raw}")
    if total_raw > 0:
        failures.append(f"Raw system UI controls found: {total_raw}")
        for name, hits in raw_hits.items():
            for h in hits[:5]:
                print(f"   - {name} @ {h.path}:{h.line}: {h.snippet}")

    # 2. fatalError( in Sources/ & WidgetExtension/
    fatal_hits: list[MatchHit] = []
    for f in all_swift_files:
        rel = str(f.relative_to(ROOT))
        code_lines = strip_swift_comments(f.read_text(encoding="utf-8"), strip_strings=True)
        for idx, line in enumerate(code_lines, 1):
            if "fatalError(" in line:
                fatal_hits.append(MatchHit(rel, idx, line.strip()))
    print(f"[{'PASS' if len(fatal_hits) == 0 else 'FAIL'}] 2. fatalError( in Sources/ + WidgetExtension/: {len(fatal_hits)}")
    if fatal_hits:
        failures.append(f"fatalError( occurrences: {len(fatal_hits)}")
        for h in fatal_hits[:10]:
            print(f"   - {h.path}:{h.line}: {h.snippet}")

    # 3. PC desktop terminology in UI source strings (excluding JapaneseTokenizerEngine.swift dictionary)
    pc_hits: list[MatchHit] = []
    for f in all_swift_files:
        if f.name == "JapaneseTokenizerEngine.swift":
            continue
        rel = str(f.relative_to(ROOT))
        for line_no, literal in extract_swift_string_literals(f.read_text(encoding="utf-8")):
            for term in PC_TERMS:
                if term in literal:
                    pc_hits.append(MatchHit(rel, line_no, f"{term} in {literal[:80]!r}"))
    print(f"[{'PASS' if len(pc_hits) == 0 else 'FAIL'}] 3. PC desktop terminology ({', '.join(PC_TERMS)}) in UI strings: {len(pc_hits)}")
    if pc_hits:
        failures.append(f"PC desktop terminology leaks: {len(pc_hits)}")
        for h in pc_hits[:10]:
            print(f"   - {h.path}:{h.line}: {h.snippet}")

    # 4. Simplified Chinese / internal jargon leaks in non-comment lines across Sources/ & WidgetExtension/
    leak_hits: list[MatchHit] = []
    for f in all_swift_files:
        rel = str(f.relative_to(ROOT))
        non_comment_lines = strip_swift_comments(f.read_text(encoding="utf-8"), strip_strings=False)
        for idx, line in enumerate(non_comment_lines, 1):
            for leak in JARGON_LEAKS:
                if leak in line:
                    leak_hits.append(MatchHit(rel, idx, f"{leak} @ {line.strip()[:80]}"))
    print(f"[{'PASS' if len(leak_hits) == 0 else 'FAIL'}] 4. Internal jargon / SC leaks ({', '.join(JARGON_LEAKS)}) in non-comment lines: {len(leak_hits)}")
    if leak_hits:
        failures.append(f"Internal jargon leaks: {len(leak_hits)}")
        for h in leak_hits[:10]:
            print(f"   - {h.path}:{h.line}: {h.snippet}")

    # 5. Public Swift declarations & Chinese doc tag coverage
    pub_types_total = 0
    pub_types_missing_doc = 0
    pub_types_full_cn_tags = 0
    pub_funcs_total = 0
    pub_funcs_missing_doc = 0
    pub_funcs_with_intent = 0
    pub_inits_total = 0
    pub_inits_missing_doc = 0
    pub_props_total = 0
    pub_props_missing_doc = 0

    for f in all_swift_files:
        lines = f.read_text(encoding="utf-8").splitlines()
        for idx, line in enumerate(lines):
            if PUBLIC_TYPE_RE.match(line):
                pub_types_total += 1
                docs = collect_doc_block(lines, idx)
                if not docs:
                    pub_types_missing_doc += 1
                else:
                    doc_text = "\n".join(docs)
                    if "【职责说明】" in doc_text and "【设计模式】" in doc_text and "【设计原则】" in doc_text:
                        pub_types_full_cn_tags += 1
            elif PUBLIC_FUNC_RE.match(line):
                pub_funcs_total += 1
                docs = collect_doc_block(lines, idx)
                if not docs:
                    pub_funcs_missing_doc += 1
                elif "【业务意图】" in "\n".join(docs):
                    pub_funcs_with_intent += 1
            elif PUBLIC_INIT_RE.match(line):
                pub_inits_total += 1
                if not collect_doc_block(lines, idx):
                    pub_inits_missing_doc += 1
            elif PUBLIC_PROP_RE.match(line):
                pub_props_total += 1
                if not collect_doc_block(lines, idx):
                    pub_props_missing_doc += 1

    type_doc_ok = pub_types_total > 0 and pub_types_missing_doc == 0
    print(f"[{'PASS' if type_doc_ok else 'FAIL'}] 5. Public Swift doc coverage (Sources/ + WidgetExtension/):")
    print(
        f"   - Public types (class/struct/enum/protocol/actor): {pub_types_total} total, "
        f"{pub_types_missing_doc} missing ///, "
        f"{pub_types_full_cn_tags}/{pub_types_total} with 【职责说明】+【设计模式】+【设计原则】"
    )
    print(
        f"   - Public funcs: {pub_funcs_total} total, {pub_funcs_missing_doc} missing ///, "
        f"{pub_funcs_with_intent}/{pub_funcs_total} with 【业务意图】"
    )
    print(f"   - Public inits: {pub_inits_total} total, {pub_inits_missing_doc} missing ///")
    print(f"   - Public vars/lets/typealiases: {pub_props_total} total, {pub_props_missing_doc} missing ///")
    if not type_doc_ok:
        failures.append(f"Public type declarations missing /// doc comments: {pub_types_missing_doc}")

    # 6. Total Swift LOC (Sources/ + WidgetExtension/) > 80,000
    sources_loc = sum(len(f.read_text(encoding="utf-8").splitlines()) for f in source_files)
    widget_loc = sum(len(f.read_text(encoding="utf-8").splitlines()) for f in widget_files)
    total_loc = sources_loc + widget_loc
    loc_ok = total_loc > 80_000
    print(f"[{'PASS' if loc_ok else 'FAIL'}] 6. Total Swift LOC: {total_loc:,} (Sources={sources_loc:,}, WidgetExtension={widget_loc:,}; threshold > 80,000)")
    if not loc_ok:
        failures.append(f"Total Swift LOC {total_loc} <= 80,000")

    # 7. Release wiring checks
    print("\n--- 7. Release Wiring Checks ---")

    # 7a. WidgetCenter.shared.reloadAllTimelines >= 1
    reload_hits = 0
    for f in all_swift_files:
        for line in strip_swift_comments(f.read_text(encoding="utf-8"), strip_strings=True):
            reload_hits += line.count("WidgetCenter.shared.reloadAllTimelines")
    reload_ok = reload_hits >= 1
    print(f"[{'PASS' if reload_ok else 'FAIL'}] 7a. WidgetCenter.shared.reloadAllTimelines: {reload_hits} (>= 1)")
    if not reload_ok:
        failures.append("Missing WidgetCenter.shared.reloadAllTimelines")

    # 7b. requiresOnDeviceRecognition >= 1
    ondevice_hits = 0
    for f in source_files:
        for line in strip_swift_comments(f.read_text(encoding="utf-8"), strip_strings=True):
            ondevice_hits += line.count("requiresOnDeviceRecognition")
    ondevice_ok = ondevice_hits >= 1
    print(f"[{'PASS' if ondevice_ok else 'FAIL'}] 7b. requiresOnDeviceRecognition: {ondevice_hits} (>= 1)")
    if not ondevice_ok:
        failures.append("Missing requiresOnDeviceRecognition")

    # 7c. AppIcon 1024x1024 & hasAlpha: no
    icon_names = ["AppIcon-1024.png", "AppIcon-Dark-1024.png", "AppIcon-Tinted-1024.png"]
    icons_ok = True
    for icon_name in icon_names:
        icon_path = APPICON_DIR / icon_name
        if not icon_path.exists():
            icons_ok = False
            failures.append(f"Missing icon: {icon_path}")
            print(f"[FAIL] 7c. Missing {icon_name}")
            continue
        w, h, has_alpha = read_png_metadata(icon_path)
        valid = (w == 1024 and h == 1024 and not has_alpha)
        if not valid:
            icons_ok = False
            failures.append(f"Invalid {icon_name}: {w}x{h}, hasAlpha={has_alpha}")
        print(f"[{'PASS' if valid else 'FAIL'}] 7c. {icon_name}: {w}x{h}, hasAlpha={'yes' if has_alpha else 'no'}")

    # 7d. PrivacyInfo.xcprivacy required reason codes
    privacy_ok = False
    if PRIVACY_MANIFEST.exists():
        with PRIVACY_MANIFEST.open("rb") as fp:
            pdata = plistlib.load(fp)
        reasons = {
            r
            for item in pdata.get("NSPrivacyAccessedAPITypes", [])
            for r in item.get("NSPrivacyAccessedAPITypeReasons", [])
        }
        tracking = pdata.get("NSPrivacyTracking")
        collected = pdata.get("NSPrivacyCollectedDataTypes", [])
        required = {"CA92.1", "1C8F.1", "C617.1"}
        privacy_ok = required.issubset(reasons) and tracking is False and collected == []
        print(
            f"[{'PASS' if privacy_ok else 'FAIL'}] 7d. PrivacyInfo.xcprivacy: reasons={sorted(reasons)}, "
            f"NSPrivacyTracking={tracking}, NSPrivacyCollectedDataTypes={collected}"
        )
    else:
        print("[FAIL] 7d. Resources/PrivacyInfo.xcprivacy missing")
    if not privacy_ok:
        failures.append("PrivacyInfo.xcprivacy missing required reasons (CA92.1, 1C8F.1, C617.1) or invalid tracking/collected flags")

    # 7e. Both entitlements files have group.jp.katarunote.shared
    for ent_path in (MAIN_ENTITLEMENTS, WIDGET_ENTITLEMENTS):
        ent_ok = False
        groups: list[str] = []
        if ent_path.exists():
            with ent_path.open("rb") as fp:
                edata = plistlib.load(fp)
            groups = edata.get("com.apple.security.application-groups", [])
            ent_ok = "group.jp.katarunote.shared" in groups
        print(f"[{'PASS' if ent_ok else 'FAIL'}] 7e. {ent_path.relative_to(ROOT)}: app-groups={groups}")
        if not ent_ok:
            failures.append(f"{ent_path.name} missing group.jp.katarunote.shared")

    # 7f. project.yml has SWIFT_STRICT_CONCURRENCY: complete & ITSAppUsesNonExemptEncryption: false
    proj_text = PROJECT_YML.read_text(encoding="utf-8") if PROJECT_YML.exists() else ""
    strict_ok = bool(re.search(r"^\s*SWIFT_STRICT_CONCURRENCY:\s*complete\b", proj_text, re.MULTILINE))
    enc_yml_ok = bool(re.search(r"^\s*ITSAppUsesNonExemptEncryption:\s*false\b", proj_text, re.MULTILINE))
    enc_plist_ok = False
    if INFO_PLIST.exists():
        with INFO_PLIST.open("rb") as fp:
            ipdata = plistlib.load(fp)
        enc_plist_ok = ipdata.get("ITSAppUsesNonExemptEncryption") is False
    print(f"[{'PASS' if strict_ok else 'FAIL'}] 7f. project.yml SWIFT_STRICT_CONCURRENCY: complete = {strict_ok}")
    print(f"[{'PASS' if (enc_yml_ok and enc_plist_ok) else 'FAIL'}] 7g. ITSAppUsesNonExemptEncryption: false (project.yml={enc_yml_ok}, Info.plist={enc_plist_ok})")
    if not strict_ok:
        failures.append("project.yml missing SWIFT_STRICT_CONCURRENCY: complete")
    if not (enc_yml_ok and enc_plist_ok):
        failures.append("ITSAppUsesNonExemptEncryption: false missing in project.yml or Info.plist")

    print("\n=== Audit Summary ===")
    if failures:
        print(f"RESULT: FAIL ({len(failures)} issue(s))")
        for item in failures:
            print(f"  * {item}")
        return 1
    print("RESULT: ALL CHECKS PASSED (0 failures)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
