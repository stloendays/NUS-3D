#!/usr/bin/env python3
"""Run the actual Godot release executable in isolated CI user-data directories."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time


def digest(path: Path) -> str:
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def launch(exe: Path, args: list[str], name: str, output: Path, env: dict[str, str]) -> dict:
    engine_log = output / f"{name}-engine.log"
    command = [str(exe), "--headless", "--audio-driver", "Dummy", "--log-file", str(engine_log), "--", *args]
    started = time.monotonic()
    result = {"name": name, "exit_code": None, "timed_out": False}
    console = ""
    try:
        proc = subprocess.run(command, cwd=exe.parent, env=env, capture_output=True, text=True, errors="replace", timeout=120)
        result["exit_code"] = proc.returncode
        console = proc.stdout + "\n" + proc.stderr
    except subprocess.TimeoutExpired as exc:
        result["timed_out"] = True
        console = str(exc.stdout or "") + "\n" + str(exc.stderr or "")
    except OSError as exc:
        result["error"] = str(exc)
    (output / f"{name}-console.log").write_text(console, encoding="utf-8")
    logs = console + "\n" + (engine_log.read_text(encoding="utf-8", errors="replace") if engine_log.exists() else "")
    result["seconds"] = round(time.monotonic() - started, 2)
    result["script_errors"] = [line.strip() for line in logs.splitlines() if "SCRIPT ERROR:" in line or "Parse Error:" in line]
    result["engine_errors"] = list(dict.fromkeys(line.strip() for line in logs.splitlines() if line.lstrip().startswith("ERROR:")))
    marker = "NUS3D_COLD_BOOT_OK" if name == "cold-boot" else "NUS3D_EXPORT_SMOKE_OK"
    result["marker"] = marker
    result["marker_found"] = marker in logs
    result["passed"] = result["exit_code"] == 0 and not result["timed_out"] and result["marker_found"] and not result["script_errors"] and not result["engine_errors"]
    print(json.dumps(result), flush=True)
    return result


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--directory", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    directory = args.directory.resolve()
    windows = sys.platform == "win32"
    exe = directory / ("NUS3D-UTown.exe" if windows else "NUS3D-UTown.x86_64")
    pck = directory / "NUS3D-UTown.pck"
    report = {"schema_version": 1, "platform": sys.platform, "checks": [], "passed": False}
    try:
        if not exe.is_file() or not pck.is_file() or not exe.stat().st_size or not pck.stat().st_size:
            raise FileNotFoundError("missing executable or PCK")
        if not windows:
            exe.chmod(exe.stat().st_mode | 0o111)
        report["files"] = {p.name: {"size": p.stat().st_size, "sha256": digest(p)} for p in [exe, pck]}
        env = os.environ.copy()
        # Keep account/locale/game state separate from any existing profile.
        for key in ["APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME", "XDG_CONFIG_HOME", "XDG_CACHE_HOME"]:
            isolated = output / "profile" / key
            isolated.mkdir(parents=True, exist_ok=True)
            env[key] = str(isolated)
        report["checks"].append(launch(exe, ["--nus3d-boot-check"], "cold-boot", output, env))
        runtime = output / "runtime-contract.json"
        report["checks"].append(launch(exe, ["--nus3d-self-test", "--nus3d-self-test-report=" + runtime.as_posix()], "runtime-contract", output, env))
        data = json.loads(runtime.read_text(encoding="utf-8")) if runtime.exists() else {}
        expected = {"result": "pass", "npc_count": 24, "story_npc_count": 6, "ambient_npc_count": 18,
                    "interior_count": 7, "interior_activity_count": 6, "shuttle_loaded": True}
        mismatches = {key: {"expected": value, "actual": data.get(key)} for key, value in expected.items() if data.get(key) != value}
        report["checks"].append({"name": "runtime-report", "passed": not mismatches, "mismatches": mismatches})
        report["passed"] = all(check["passed"] for check in report["checks"])
    except Exception as exc:
        report["error"] = str(exc)
    finally:
        (output / "native-launch.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    return 0 if report["passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
