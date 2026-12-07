"""Contract tests for the cross-platform Godot suite launcher."""

import argparse
import importlib.util
from pathlib import Path
import unittest

SPEC = importlib.util.spec_from_file_location(
    "rustgrave_run_tests", Path(__file__).resolve().parents[1] / "tools" / "run_tests.py")
runner = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(runner)


class RunTestsContract(unittest.TestCase):
    def test_success_requires_nonempty_equal_counts(self):
        result = runner.evaluate_run("OK — 17/17 passed; 0 engine errors\n", "", 0)
        self.assertTrue(result["passed"])
        for output in ("", "OK — 0/0 passed; 0 engine errors",
                       "OK — 1/2 passed; 0 engine errors",
                       "FAILED — 1/2 passed; 0 engine errors"):
            with self.subTest(output=output):
                self.assertFalse(runner.evaluate_run(output, "", 0)["passed"])

    def test_errors_override_success_in_either_stream(self):
        success = "OK — 1/1 passed; 0 engine errors\n"
        for error in ("SCRIPT ERROR: broken", "ERROR: failed", "[ENGINE ERROR] invalid"):
            for stdout, stderr in ((error + "\n" + success, ""), (success, error)):
                with self.subTest(error=error, stderr=bool(stderr)):
                    result = runner.evaluate_run(stdout, stderr, 0)
                    self.assertFalse(result["passed"])
                    self.assertTrue(result["engine_errors"])

    def test_timeout_and_nonzero_exit_override_success(self):
        success = "OK — 1/1 passed; 0 engine errors\n"
        self.assertFalse(runner.evaluate_run(success, "", 1)["passed"])
        self.assertFalse(runner.evaluate_run(success, "", 0, True)["passed"])

    def test_environment_isolates_user_data_without_mutating_source(self):
        original = {"HOME": "/real/home", "APPDATA": "real-data", "KEEP": "yes"}
        env = runner.isolated_environment(Path("/tmp/isolated"), original)
        for key in ("APPDATA", "XDG_DATA_HOME"):
            self.assertEqual(env[key], str(Path("/tmp/isolated/userdata")))
        self.assertEqual(env["HOME"], "/real/home")
        self.assertEqual(env["KEEP"], "yes")
        self.assertEqual(env["RUSTGRAVE_NO_UPDATE_CHECK"], "1")
        self.assertEqual(original["HOME"], "/real/home")
        self.assertNotIn("XDG_DATA_HOME", original)

    def test_timeout_rejects_nonpositive_and_nonfinite_values(self):
        self.assertEqual(runner.positive_timeout("2.5"), 2.5)
        for value in ("0", "-1", "nan", "inf", "-inf"):
            with self.subTest(value=value), self.assertRaises(argparse.ArgumentTypeError):
                runner.positive_timeout(value)


if __name__ == "__main__":
    unittest.main()
