"""Run the shipped EXE, alone, from a clean folder and reject a blank 3D frame.

Windows QA only; Pillow and NumPy are development dependencies, not game dependencies.
"""
from pathlib import Path
import argparse
import ctypes
import json
import os
import shutil
import struct
import subprocess
import tempfile
import time
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]

def verify(exe: Path) -> dict:
    data = exe.read_bytes()
    assert data[-4:] == b"GDPC", "Game data is not embedded: standalone launches would fail"
    pack_size = struct.unpack_from("<Q", data, len(data) - 12)[0]
    pack_start = len(data) - 12 - pack_size
    assert data[pack_start:pack_start + 4] == b"GDPC", "Embedded pack footer points to invalid data"
    kernel = ctypes.WinDLL("kernel32", use_last_error=True)
    kernel.LoadLibraryExW.argtypes = [ctypes.c_wchar_p, ctypes.c_void_p, ctypes.c_uint]
    kernel.LoadLibraryExW.restype = ctypes.c_void_p
    kernel.FindResourceW.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p]
    kernel.FindResourceW.restype = ctypes.c_void_p
    kernel.FreeLibrary.argtypes = [ctypes.c_void_p]
    library = kernel.LoadLibraryExW(str(exe.resolve()), None, 2)
    try:
        assert kernel.FindResourceW(library, 1, 14), "Native icon is missing"
    finally:
        kernel.FreeLibrary(library)
    evidence = ROOT / "evidence"
    evidence.mkdir(exist_ok=True)
    log = evidence / "v3-isolated-exe.log"
    screenshot = Path(os.environ["APPDATA"]) / "Godot/app_userdata/The Legendary Mosquito/diagnostics/startup.png"
    with tempfile.TemporaryDirectory(prefix="legendary-mosquito-v3-") as directory:
        isolated = Path(directory) / exe.name
        shutil.copy2(exe, isolated)
        assert len(list(Path(directory).iterdir())) == 1
        start = time.time()
        result = subprocess.run(
            [str(isolated), "--log-file", str(log), "--", "--capture", "--quit-after-capture"],
            cwd=directory, capture_output=True, timeout=60,
        )
        elapsed = time.time() - start
        assert result.returncode == 0, f"Standalone game exited with {result.returncode}"
    text = log.read_text(encoding="utf-8", errors="replace")
    assert "ROOM_READY renderer=gl_compatibility" in text, "Default renderer/startup is incorrect"
    assert "CAPTURED startup" in text, "Game never rendered the menu"
    assert not any(marker in text for marker in ("SCRIPT ERROR", "SHADER ERROR", "Parse Error")), text
    assert screenshot.exists() and screenshot.stat().st_mtime >= start - 1, "No fresh rendered image"
    image = Image.open(screenshot).convert("RGB")
    width, height = image.size
    pixels = np.array(image.crop((int(width*.25), int(height*.30), int(width*.80), int(height*.78))), dtype=float) / 255
    brightness = pixels.mean(axis=2)
    assert brightness.mean() > .025 and (brightness > .06).mean() > .20, "3D desk is black or absent"
    shutil.copy2(screenshot, evidence / "v3-standalone-menu.png")
    receipt = {"standalone": True, "external_pck": False, "default_renderer": "gl_compatibility",
               "exit_code": result.returncode, "seconds_including_capture": round(elapsed, 2),
               "rendered_size": image.size, "desk_mean_brightness": round(float(brightness.mean()), 3),
               "embedded_pack_bytes": pack_size}
    (evidence / "v3-standalone-check.json").write_text(json.dumps(receipt, indent=2))
    return receipt

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("exe", type=Path)
    args = parser.parse_args()
    print(json.dumps(verify(args.exe.resolve()), indent=2))
