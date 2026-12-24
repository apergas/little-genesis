"""Local, fixed-command MCP bridge for Little Genesis. One JSON message per line."""
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
PROTOCOLS = ("2024-11-05", "2025-03-26", "2025-06-18", "2025-11-25")
TOOLS = {
    "blender_info": "Report the installed Blender version.",
    "godot_import": "Import the project's assets using headless Godot.",
    "godot_validate": "Run the headless smoke, orbit camera, simulation and session tests plus construction, model, worker, selection and building tests.",
}


def binary(name):
    app, executable, command = {
        "blender": ("Blender", "Blender", "blender"),
        "godot": ("Godot", "Godot", "godot"),
    }[name]
    candidate = Path.home() / "Applications" / (app + ".app") / "Contents/MacOS" / executable
    if candidate.is_file():
        return str(candidate)
    found = shutil.which(command)
    if not found:
        raise FileNotFoundError(f"{app} executable not found")
    return found


def run_tool(name):
    if name == "blender_info":
        command = [binary("blender"), "--version"]
    elif name == "godot_import":
        command = [binary("godot"), "--headless", "--editor", "--import", "--path", str(ROOT)]
    elif name == "godot_validate":
        base = [binary("godot"), "--headless", "--path", str(ROOT)]
        tests = ["tests/smoke.gd", "tests/unit/orbit_camera_test.gd", "tests/unit/simulation_test.gd",
                 "tests/unit/construction_test.gd", "tests/unit/farm_test.gd", "tests/unit/sawmill_test.gd", "tests/unit/research_test.gd",
                 "tests/unit/goal_test.gd",
                 "tests/unit/advice_test.gd", "tests/unit/save_test.gd",
                 "tests/unit/game_session_test.gd", "tests/models_test.gd",
                 "tests/worker_test.gd", "tests/selection_test.gd", "tests/build_test.gd",
                 "tests/farm_view_test.gd", "tests/sawmill_view_test.gd", "tests/workshop_view_test.gd",
                 "tests/save_view_test.gd",
                 "tests/tips_view_test.gd"]
        return "\n".join(run_command(base + ["--script", test], check_godot=True)
                         for test in tests)
    else:
        raise ValueError("Unknown tool")
    return run_command(command, check_godot=name == "godot_import")


def run_command(command, check_godot=False):
    result = subprocess.run(command, cwd=ROOT, capture_output=True, text=True, timeout=180)
    output = (result.stdout + "\n" + result.stderr).strip()
    if result.returncode or (check_godot and re.search(r"(?m)^\s*(?:SCRIPT ERROR|ERROR):", output)):
        raise RuntimeError(f"Exit {result.returncode}\n{output}")
    return output


def dispatch(message):
    request_id = message.get("id")
    method = message.get("method")
    params = message.get("params") or {}

    def result(value):
        return {"jsonrpc": "2.0", "id": request_id, "result": value}

    def error(code, detail):
        return {"jsonrpc": "2.0", "id": request_id,
                "error": {"code": code, "message": detail}}

    if "id" not in message:
        return None
    if method == "initialize":
        requested = params.get("protocolVersion")
        return result({"protocolVersion": requested if requested in PROTOCOLS else PROTOCOLS[-1],
                       "capabilities": {"tools": {}},
                       "serverInfo": {"name": "little-genesis-editor", "version": "1.0.0"}})
    if method == "ping":
        return result({})
    if method == "tools/list":
        return result({"tools": [
            {"name": name, "description": description,
             "inputSchema": {"type": "object", "properties": {}, "additionalProperties": False}}
            for name, description in TOOLS.items()
        ]})
    if method == "tools/call":
        name = params.get("name")
        arguments = params.get("arguments", {})
        try:
            if name not in TOOLS or not isinstance(arguments, dict) or arguments:
                raise ValueError("Unknown tool or unsupported arguments")
            output = run_tool(name)
            return result({"content": [{"type": "text", "text": output or "Completed"}]})
        except (ValueError, OSError, RuntimeError, subprocess.SubprocessError) as exc:
            return result({"isError": True, "content": [{"type": "text", "text": str(exc)}]})
    return error(-32601, "Method not found")


def main():
    for line in sys.stdin:
        try:
            message = json.loads(line)
            if not isinstance(message, dict):
                raise ValueError("Expected an object")
            response = dispatch(message)
        except (ValueError, TypeError, AttributeError):
            response = {"jsonrpc": "2.0", "id": None,
                        "error": {"code": -32700, "message": "Invalid request"}}
        if response is not None:
            print(json.dumps(response), flush=True)


if __name__ == "__main__":
    main()
