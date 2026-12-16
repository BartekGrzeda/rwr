"""Check the headless source project and the exact Web package GitHub Pages serves."""
import hashlib
import json
from pathlib import Path
import re
import struct
import subprocess

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
PROJECT = ROOT / "project_files"
TEST = Path(__file__).with_name("check_xr.gd").resolve()


def godot(*args):
    result = subprocess.run(["godot", "--headless", "--xr-mode", "off", *args],
                            cwd=ROOT, timeout=90, text=True, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT)
    if result.returncode or "ERROR:" in result.stdout or "WARNING:" in result.stdout:
        raise SystemExit(result.stdout or f"Godot failed with code {result.returncode}")
    if str(TEST) in args:
        if "XR checks:" not in result.stdout:
            raise SystemExit("Test did not reach the last check")
        print(result.stdout.strip().splitlines()[-1])


def verify_package():
    html = (DOCS / "index.html").read_text(encoding="utf-8")
    config = json.loads(re.search(r"const GODOT_CONFIG = (.+);", html)[1])
    if "const GODOT_THREADS_ENABLED = false;" not in html:
        raise SystemExit("Web build must be single-threaded")
    for name in ("index.wasm", "index.pck"):
        if (DOCS / name).stat().st_size != config["fileSizes"][name]:
            raise SystemExit(f"Wrong size for {name}")
    pack = (DOCS / "index.pck").read_bytes()
    magic, version, major, minor, patch, flags, base = struct.unpack_from("<4s5IQ", pack)
    if (magic, version, major, minor, patch, flags) != (b"GDPC", 2, 4, 3, 0, 0):
        raise SystemExit("Expected an unencrypted Godot 4.3 PCK")
    count, = struct.unpack_from("<I", pack, 96)
    offset = 100
    files = set()
    for _ in range(count):
        length, = struct.unpack_from("<I", pack, offset)
        offset += 4
        path = pack[offset:offset+length].rstrip(b"\0").decode()
        offset += length
        start, size, digest, _flags = struct.unpack_from("<QQ16sI", pack, offset)
        offset += 36
        data = pack[base+start:base+start+size]
        if len(data) != size or hashlib.md5(data).digest() != digest:
            raise SystemExit(f"Corrupted PCK entry: {path}")
        files.add(path)
    required = {"res://main.tscn.remap", "res://main.gdc", "res://locomotion.gdc",
                "res://teleport.gdc", "res://assets/materials/paving.gdshader"}
    required.update("res://assets/models/" + path.name + ".import"
                    for path in (PROJECT / "assets/models").glob("*.glb"))
    if required - files:
        raise SystemExit(f"Missing resources: {required-files}")
    print(f"Web export: {count} verified entries, threads off")


if __name__ == "__main__":
    if not subprocess.check_output(["godot", "--version"], text=True).startswith("4.3.stable"):
        raise SystemExit("Use Godot 4.3 stable")
    godot("--path", str(PROJECT), "--import")
    for script in PROJECT.glob("*.gd"):
        godot("--path", str(PROJECT), "--check-only", "--script", "res://" + script.name)
    godot("--path", str(PROJECT), "--quit-after", "5")
    print("Source project")
    godot("--path", str(PROJECT), "--script", str(TEST))
    verify_package()
    godot("--main-pack", str(DOCS / "index.pck"), "--script", str(TEST))
