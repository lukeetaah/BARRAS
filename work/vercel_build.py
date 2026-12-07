"""Build the current offline Godot project as Vercel's static Web output."""

from __future__ import annotations

import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path


VERSION = "4.7.2-stable"
BASE_URL = f"https://github.com/godotengine/godot/releases/download/{VERSION}"
ENGINE_ZIP = f"Godot_v{VERSION}_linux.x86_64.zip"
TEMPLATES_TPZ = f"Godot_v{VERSION}_export_templates.tpz"


def download(url: str, target: Path) -> None:
    request = urllib.request.Request(url, headers={"User-Agent": "BARRAS-Godot-Web-Build"})
    with urllib.request.urlopen(request, timeout=90) as response, target.open("wb") as output:
        shutil.copyfileobj(response, output)


def verify_checksum(target: Path, expected: str) -> None:
    digest = hashlib.sha512()
    with target.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    if digest.hexdigest() != expected:
        raise RuntimeError(f"SHA-512 mismatch for {target.name}")


def run(command: list[str], timeout: int) -> None:
    print("BARRAS build:", " ".join(command), flush=True)
    subprocess.run(command, check=True, timeout=timeout, env=os.environ | {"GODOT_SILENCE_ROOT_WARNING": "1"})


def prepare_godot(cache: Path) -> Path:
    sums_file = cache / "SHA512-SUMS.txt"
    engine_file = cache / ENGINE_ZIP
    templates_file = cache / TEMPLATES_TPZ
    for url, target in (
        (f"{BASE_URL}/{ENGINE_ZIP}", engine_file),
        (f"{BASE_URL}/{TEMPLATES_TPZ}", templates_file),
        (f"{BASE_URL}/SHA512-SUMS.txt", sums_file),
    ):
        if not target.is_file():
            download(url, target)
    sums = sums_file.read_text(encoding="utf-8")
    for filename, target in ((ENGINE_ZIP, engine_file), (TEMPLATES_TPZ, templates_file)):
        match = re.search(rf"^([0-9a-fA-F]{{128}})\s+\*?{re.escape(filename)}$", sums, re.M)
        if match is None:
            raise RuntimeError(f"Official checksum for {filename} was not found")
        verify_checksum(target, match.group(1).lower())

    engine_dir = cache / "engine"
    template_dir = cache / "templates"
    engine_dir.mkdir(parents=True, exist_ok=True)
    template_dir.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(engine_file) as archive:
        archive.extractall(engine_dir)
    with zipfile.ZipFile(templates_file) as archive:
        archive.extractall(template_dir)
    executable = next(engine_dir.rglob("Godot_v4.7.2-stable_linux.x86_64"), None)
    if executable is None:
        raise RuntimeError("Godot 4.7.2 Linux executable is missing from the official package")
    executable.chmod(0o755)
    template_source = next(template_dir.rglob("web_release.zip"), None)
    if template_source is None:
        raise RuntimeError("Godot Web release template is missing")
    template_destination = Path.home() / ".local/share/godot/export_templates/4.7.2.stable"
    template_destination.mkdir(parents=True, exist_ok=True)
    shutil.copy2(template_source, template_destination / "web_release.zip")
    return executable


def main() -> None:
    repository = Path(__file__).resolve().parents[1]
    output = repository / "outputs/web"
    with tempfile.TemporaryDirectory(prefix="barras-godot-") as temporary:
        godot = prepare_godot(Path(temporary))
        run([str(godot), "--headless", "--path", str(repository), "--import"], 240)
        output.mkdir(parents=True, exist_ok=True)
        run([str(godot), "--headless", "--path", str(repository), "--export-release", "Web", str(output / "index.html")], 240)
    from prepare_web_export import prepare

    prepare(output / "index.html")
    required = ("index.html", "index.js", "index.wasm", "index.pck")
    missing = [name for name in required if not (output / name).is_file() or (output / name).stat().st_size == 0]
    if missing:
        raise RuntimeError(f"Godot Web export is incomplete: {', '.join(missing)}")
    print(f"BARRAS production web export ready: {output}", flush=True)


if __name__ == "__main__":
    main()
