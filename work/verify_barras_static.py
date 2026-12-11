"""Static QA & governance verification suite for BARRAS (runs without Godot)."""

from pathlib import Path
import re
import sys
import json

ROOT = Path(__file__).resolve().parent.parent


def check_required_files() -> list[str]:
    required = [
        "AGENTS.md",
        "README.md",
        "project.godot",
        "export_presets.cfg",
        "scenes/main.tscn",
        "scenes/benchmark.tscn",
        "docs/GAME_DESIGN.md",
        "docs/ART_BIBLE.md",
        "docs/TECHNICAL_ARCHITECTURE.md",
        "docs/MOBILE_PERFORMANCE.md",
        "docs/PLAYER_PSYCHOLOGY.md",
        "docs/DECISIONS.md",
        "docs/AUDIT_LOG.md",
        "docs/PLAYTEST_LOG.md",
        "docs/THIRD_PARTY_NOTICES.md",
        "docs/BENCHMARK_PROTOCOL.md",
        "docs/QA_CHECKLIST.md",
        "docs/VERTICAL_SLICE_SCOPE.md",
        "docs/VALIDATION_REPORT.md",
    ]
    errors = []
    for rel in required:
        if not (ROOT / rel).is_file():
            errors.append(f"Missing required file: {rel}")
    return errors


def check_project_godot() -> list[str]:
    text = (ROOT / "project.godot").read_text(encoding="utf-8")
    errors = []
    checks = [
        ('config/name="BARRAS"', "project.godot must declare config/name=\"BARRAS\""),
        ('run/main_scene="res://scenes/main.tscn"', "main_scene mismatch"),
        ('window/stretch/aspect="expand"', "stretch/aspect must be expand"),
        ("pointing/emulate_mouse_from_touch=false", "emulate_mouse_from_touch must be false"),
        ('renderer/rendering_method="gl_compatibility"', "primary renderer must use Compatibility for the WebGL 2 target"),
        ('renderer/rendering_method.mobile="gl_compatibility"', "mobile renderer must remain gl_compatibility for Android"),
    ]
    for needle, msg in checks:
        if needle not in text:
            errors.append(msg)
    return errors


def check_export_presets() -> list[str]:
    text = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
    errors = []
    if "permissions/internet=false" not in text:
        errors.append("Android export preset must explicitly set permissions/internet=false")
    if "permissions/access_network_state=false" not in text:
        errors.append("Android export preset must explicitly set permissions/access_network_state=false")
    if 'name="Web"' not in text or 'export_path="outputs/web/index.html"' not in text:
        errors.append("Web export preset must generate outputs/web/index.html")
    return errors


def check_web_context_menu_guard() -> list[str]:
    text = (ROOT / "work/prepare_web_export.py").read_text(encoding="utf-8")
    errors = []
    if "addEventListener('contextmenu'" not in text or "event.preventDefault()" not in text:
        errors.append("Web export must suppress the browser context menu so right-click remains a game action")
    if '<script src="index.js"></script>' not in text:
        errors.append("Web export context-menu guard must be injected before the Godot engine script")
    html_path = ROOT / "web/index.html"
    html = html_path.read_text(encoding="utf-8") if html_path.is_file() else ""
    if not html or "addEventListener('contextmenu'" not in html:
        errors.append("Versioned Web production HTML must include the context-menu guard")
    if "arrival-windshield" not in html or "loader-ball" in html or "loader-field" in html:
        errors.append("Versioned Web page should begin with the Barracas windshield arrival, not a football loading screen")
    if "index.pck" not in html or not (ROOT / "web/index.pck").is_file():
        errors.append("Versioned Web page and Godot pack must both be present")
    return errors


def check_scenes() -> list[str]:
    errors = []
    for tscn in (ROOT / "scenes").glob("*.tscn"):
        text = tscn.read_text(encoding="utf-8")
        for match in re.findall(r'path="res://([^"]+)"', text):
            if not (ROOT / match).is_file():
                errors.append(f"{tscn.name}: missing referenced resource res://{match}")
    return errors


def check_gdscripts() -> list[str]:
    errors = []
    class_names: dict[str, str] = {}
    for gd in sorted((ROOT / "scripts").rglob("*.gd")):
        rel = gd.relative_to(ROOT).as_posix()
        text = gd.read_text(encoding="utf-8")

        # Preload checks
        for match in re.findall(r'preload\("res://([^"]+)"\)', text):
            if not (ROOT / match).is_file():
                errors.append(f"{rel}: missing preload res://{match}")

        # Duplicate class_name check
        cm = re.search(r"^class_name\s+([A-Za-z0-9_]+)", text, flags=re.MULTILINE)
        if cm:
            cname = cm.group(1)
            if cname in class_names:
                errors.append(f"{rel}: duplicate class_name {cname} (also in {class_names[cname]})")
            class_names[cname] = rel

        # Forbidden external/network/LABURANTE terms
        for bad in ("LABURANTE", "http://", "https://", "HTTPRequest", "WebSocketPeer"):
            if bad in text:
                errors.append(f"{rel}: forbidden reference '{bad}'")

        # Builtin floor shadowing check
        if re.search(r"\bvar\s+floor\s*:", text):
            errors.append(f"{rel}: shadows builtin floor()")

        # Unsafe enum cast check (strict GDScript 4.x portability)
        for bad_cast in re.findall(r"\bas\s+(?:[A-Za-z_][A-Za-z0-9_]*\.)?(Key|Mode|Archetype|InputDevice|CombatState|State)\b", text):
            errors.append(f"{rel}: unsafe 'as {bad_cast}' enum cast")

        # Verify local .connect(_handler) targets exist as functions in the same file
        defined_funcs = set(re.findall(r"^func\s+([A-Za-z0-9_]+)\s*\(", text, flags=re.MULTILINE))
        for target_fn in re.findall(r"\.connect\(\s*(_[A-Za-z0-9_]+)\s*\)", text):
            if target_fn not in defined_funcs:
                errors.append(f"{rel}: signal connected to missing local method {target_fn}")

        # Simple delimiter & indentation check
        stack: list[str] = []
        pairs = {"(": ")", "[": "]", "{": "}"}
        in_str: str | None = None
        escaped = False
        for lineno, line in enumerate(text.splitlines(), start=1):
            stripped = line.lstrip("\t")
            if stripped.startswith(" ") and not line.strip().startswith("#"):
                # Allow multiline function parameter alignment after tab-indented lines? Check mixed tabs/spaces carefully:
                leading = line[: len(line) - len(line.lstrip(" \t"))]
                if "\t" in leading and " " in leading:
                    errors.append(f"{rel}:{lineno}: mixed tabs and spaces in indentation")

            for ch in line:
                if in_str:
                    if escaped:
                        escaped = False
                    elif ch == "\\":
                        escaped = True
                    elif ch == in_str:
                        in_str = None
                    continue
                if ch == "#":
                    break
                if ch in ('"', "'"):
                    in_str = ch
                elif ch in pairs:
                    stack.append(pairs[ch])
                elif ch in pairs.values():
                    if not stack or stack.pop() != ch:
                        errors.append(f"{rel}:{lineno}: unbalanced delimiter '{ch}'")
        if stack:
            errors.append(f"{rel}: unclosed delimiters {stack}")

    return errors


def check_faction_budgets() -> list[str]:
    text = (ROOT / "scripts/core/game_state.gd").read_text(encoding="utf-8")
    pattern = re.compile(
        r'_make_faction\(&"([^"]+)",\s*"([^"]+)",.*?,\s*(\d+),\s*(\d+),\s*(\d+),\s*(\d+),\s*(\d+),',
        re.DOTALL,
    )
    matches = pattern.findall(text)
    errors = []
    if len(matches) != 8:
        errors.append(f"Expected 8 factions in game_state.gd, found {len(matches)}")
        return errors
    for fid, fname, imp, agi, end, tec, coh in matches:
        total = int(imp) + int(agi) + int(end) + int(tec) + int(coh)
        if total != 35:
            errors.append(f"Faction {fid} ({fname}) stat total is {total}, expected 35")
    return errors


def check_attack_chains_and_ui() -> list[str]:
    errors = []
    gs_text = (ROOT / "scripts/core/game_state.gd").read_text(encoding="utf-8")
    spec_ids = set(re.findall(r'&"([a-z0-9_]+)":\s*_make_attack\(', gs_text))
    for next_light, next_heavy in re.findall(r'_make_attack\([^\n]+,&"([^"]*)",\s*&"([^"]*)"\)', gs_text.replace(" ", "")):
        if next_light and next_light not in spec_ids:
            errors.append(f"game_state.gd: missing next_light AttackSpec &\"{next_light}\"")
        if next_heavy and next_heavy not in spec_ids:
            errors.append(f"game_state.gd: missing next_heavy AttackSpec &\"{next_heavy}\"")
    hud_text = (ROOT / "scripts/ui/hud_overlay.gd").read_text(encoding="utf-8")
    if "CenterContainer" not in hud_text or "ScrollContainer" not in hud_text:
        errors.append("hud_overlay.gd: modals must use CenterContainer and ScrollContainer for multi-aspect fit")
    return errors


def check_offline_barracas_map() -> list[str]:
    errors = []
    map_path = ROOT / "data/maps/barracas_station.json"
    if not map_path.is_file():
        return ["Missing offline Barracas map bundle"]
    try:
        map_data = json.loads(map_path.read_text(encoding="utf-8"))
    except (UnicodeError, json.JSONDecodeError) as exc:
        return [f"Barracas map bundle is not valid UTF-8 JSON: {exc}"]
    if len(map_data.get("streets", [])) < 20:
        errors.append("Barracas map bundle must include the clipped BA Data street network")
    if not map_data.get("buildings"):
        errors.append("Barracas map bundle must include offline OSM building footprints")
    if not map_data.get("areas"):
        errors.append("Barracas map bundle must include mapped public space and pitch shapes")
    if "CC-BY-2.5-AR" not in map_data.get("streets_source", ""):
        errors.append("Barracas streets source/license metadata is missing")
    if "OpenStreetMap" not in map_data.get("osm_source", ""):
        errors.append("Barracas OSM source metadata is missing")
    renderer = ROOT / "scripts/world/barracas_map_layer.gd"
    if not renderer.is_file():
        errors.append("Missing local Barracas map renderer")
    elif "https://" in renderer.read_text(encoding="utf-8") or "HTTPRequest" in renderer.read_text(encoding="utf-8"):
        errors.append("Barracas map layer must never fetch map data at runtime")
    return errors


def check_loading_system() -> list[str]:
    errors = []
    tracker = ROOT / "scripts/core/loading_tracker.gd"
    match = ROOT / "scripts/football/football_match.gd"
    frontend = ROOT / "scripts/football/football_frontend.gd"
    prepare = ROOT / "work/prepare_web_export.py"
    html = ROOT / "web/index.html"
    smoke = ROOT / "work/qa_loading_smoke.gd"
    required = [tracker, match, frontend, prepare, html, smoke]
    if any(not path.is_file() for path in required):
        return ["Loading System 2.0 files are incomplete"]
    tracker_text = tracker.read_text(encoding="utf-8")
    match_text = match.read_text(encoding="utf-8")
    frontend_text = frontend.read_text(encoding="utf-8")
    prepare_text = prepare.read_text(encoding="utf-8")
    html_text = html.read_text(encoding="utf-8")
    smoke_text = smoke.read_text(encoding="utf-8")
    if "class_name LoadingTracker" not in tracker_text or "signal stage_changed" not in tracker_text:
        errors.append("LoadingTracker must expose real stage diagnostics")
    for needle in ("loading_stage_changed", "_loading_stage_begin", "_loading_stage_complete", "get_loading_diagnostics"):
        if needle not in match_text:
            errors.append(f"football_match.gd: missing loading hook '{needle}'")
    if "_set_loading_progress" in frontend_text or "_loading_stage_for_progress" in frontend_text:
        errors.append("football_frontend.gd must not use the legacy artificial progress mapping")
    for needle in ("downloadProgress", "Math.min(current / total, 1)", "* 96", "INICIANDO EL MOTOR"):
        if needle not in prepare_text or needle not in html_text:
            errors.append(f"Web loader is missing honest initialization wiring '{needle}'")
    if "statusProgress.value = current / total * 100" in html_text:
        errors.append("Versioned Web loader must not expose raw download completion as 100%")
    if "loading_stage_changed" not in smoke_text or "match_ready" not in smoke_text:
        errors.append("Loading smoke must cover stage events and match_ready")
    return errors


def main() -> int:
    all_errors = (
        check_required_files()
        + check_project_godot()
        + check_export_presets()
        + check_web_context_menu_guard()
        + check_scenes()
        + check_gdscripts()
        + check_faction_budgets()
        + check_attack_chains_and_ui()
        + check_offline_barracas_map()
        + check_loading_system()
    )
    if all_errors:
        print("STATIC QA FAILED:")
        for err in all_errors:
            print(" -", err)
        return 1
    gd_count = len(list((ROOT / "scripts").rglob("*.gd")))
    doc_count = len(list((ROOT / "docs").glob("*.md")))
    print(f"STATIC QA PASSED: {gd_count} GDScript files, {doc_count} docs, 2 scenes, 8 factions (35 pts each), 0 errors.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
