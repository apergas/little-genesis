import unittest
from unittest.mock import patch
import editor_mcp as mcp


class ProtocolTests(unittest.TestCase):
    def test_initialize_negotiates(self):
        reply = mcp.dispatch({"jsonrpc": "2.0", "id": 1, "method": "initialize",
                              "params": {"protocolVersion": "2025-03-26"}})
        self.assertEqual(reply["result"]["protocolVersion"], "2025-03-26")
        self.assertIn("tools", reply["result"]["capabilities"])

    def test_list_and_reject_arguments(self):
        reply = mcp.dispatch({"jsonrpc": "2.0", "id": 2, "method": "tools/list"})
        self.assertEqual(len(reply["result"]["tools"]), 4)
        with patch.object(mcp, "run_tool") as run:
            reply = mcp.dispatch({"jsonrpc": "2.0", "id": 3, "method": "tools/call",
                                  "params": {"name": "blender_info", "arguments": {"path": "/tmp"}}})
            self.assertTrue(reply["result"]["isError"])
            run.assert_not_called()

    def test_unknown_tool_and_notification(self):
        reply = mcp.dispatch({"jsonrpc": "2.0", "id": 4, "method": "tools/call",
                              "params": {"name": "exec"}})
        self.assertTrue(reply["result"]["isError"])
        self.assertIsNone(mcp.dispatch({"jsonrpc": "2.0", "method": "notifications/initialized"}))

    def test_fixed_commands(self):
        for name in mcp.TOOLS:
            with patch.object(mcp, "binary", return_value="/fixed/bin"), patch.object(mcp.HOUSE.__class__, "is_file", return_value=True), patch.object(mcp.subprocess, "run") as run:
                run.return_value.returncode = 0
                run.return_value.stdout = "ok"
                run.return_value.stderr = ""
                mcp.run_tool(name)
                args = run.call_args.args[0]
                self.assertIsInstance(args, list)
                self.assertEqual(args[0], "/fixed/bin")
                self.assertNotIn("shell", run.call_args.kwargs)


    def test_godot_error_with_zero_exit(self):
        with patch.object(mcp.subprocess, "run") as run:
            run.return_value.returncode = 0
            run.return_value.stdout = ""
            run.return_value.stderr = "SCRIPT ERROR: Parse Error"
            with self.assertRaises(RuntimeError):
                mcp.run_command(["/fixed/godot"], check_godot=True)

    def test_validation_runs_fixed_tests(self):
        with patch.object(mcp, "binary", return_value="/fixed/godot"), patch.object(
            mcp, "run_command", return_value="ok"
        ) as run:
            mcp.run_tool("godot_validate")
            commands = [call.args[0] for call in run.call_args_list]
            self.assertEqual(commands[0][-2:], ["--script", "tests/smoke.gd"])
            self.assertEqual(commands[1][-2:], ["--script", "tests/unit/orbit_camera_test.gd"])
            self.assertTrue(all(call.kwargs["check_godot"] for call in run.call_args_list))
