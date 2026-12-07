#!/usr/bin/env python3
"""Run the Godot test scene with isolated user data and persistent logs."""

import argparse
import json
import math
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import tempfile


PROJECT = Path(__file__).resolve().parents[1]
RESULT = re.compile(r"^(OK|FAILED) — (\d+)/(\d+) passed; (\d+) engine errors\s*$", re.MULTILINE)
ENGINE_ERROR = re.compile(r"^[ \t]*(?:SCRIPT ERROR:|ERROR:|\[ENGINE ERROR\])", re.MULTILINE)


def positive_timeout(value: str) -> float:
    try:
        seconds = float(value)
    except ValueError as error:
        raise argparse.ArgumentTypeError("timeout must be a positive number") from error
    if not math.isfinite(seconds) or seconds <= 0:
        raise argparse.ArgumentTypeError("timeout must be a positive, finite number")
    return seconds


def isolated_environment(run_dir: Path, parent: dict) -> dict:
    env = parent.copy()
    data_dir = str(run_dir / "userdata")
    env["APPDATA"] = data_dir
    env["XDG_DATA_HOME"] = data_dir
    env["XDG_CONFIG_HOME"] = str(run_dir / "config")
    env["XDG_CACHE_HOME"] = str(run_dir / "cache")
    env["RUSTGRAVE_NO_UPDATE_CHECK"] = "1"
    node = shutil.which("node", path=parent.get("PATH"))
    if node and not env.get("RUSTGRAVE_TEST_NODE"):
        env["RUSTGRAVE_TEST_NODE"] = node
    return env


def evaluate_run(stdout: str, stderr: str, exit_code: int, timed_out: bool = False) -> dict:
    output = stdout + "\n" + stderr
    result = RESULT.search(stdout)
    passed_count, total_count, error_count = map(int, result.groups()[1:]) if result else (0, 0, 0)
    engine_errors = error_count > 0 or bool(ENGINE_ERROR.search(output))
    complete = total_count > 0
    passed = (
        complete and result[1] == "OK" and passed_count == total_count
        and exit_code == 0 and not timed_out
        and not engine_errors and not re.search(r"^\[FAIL\]", output, re.MULTILINE)
    )
    return {
        "passed": passed,
        "timed_out": timed_out,
        "exit_code": exit_code,
        "engine_errors": engine_errors,
        "completed": complete,
        "passed_count": passed_count,
        "total_count": total_count,
    }


def stop_process_tree(process: subprocess.Popen) -> None:
    if os.name == "nt":
        subprocess.run(
            ["taskkill", "/F", "/T", "/PID", str(process.pid)],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False,
        )
        if process.poll() is None:
            process.kill()
    else:
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
    process.wait()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot", help="Godot executable or command name")
    parser.add_argument("--case-filter", help="Filter test files by substring")
    parser.add_argument("--cases", help="Comma-separated test file names")
    parser.add_argument("--shard", help="Zero-based test shard as INDEX/COUNT")
    parser.add_argument("--include-e2e", action="store_true", help="Include tests/e2e suites")
    parser.add_argument("--timeout", type=positive_timeout, default=300.0)
    parser.add_argument("--artifacts-dir", type=Path, help="New directory for logs and summary")
    args = parser.parse_args()
    executable = shutil.which(args.godot)
    if executable is None:
        parser.error(f"Godot executable not found: {args.godot}")
    if args.shard:
        shard = re.fullmatch(r"(\d+)/(\d+)", args.shard)
        if not shard or int(shard[1]) >= int(shard[2]):
            parser.error("--shard requires 0 <= INDEX < COUNT")

    if args.artifacts_dir is None:
        run_dir = Path(tempfile.mkdtemp(prefix="rustgrave-tests-"))
    else:
        run_dir = args.artifacts_dir.resolve()
        try:
            run_dir.mkdir(parents=True)
        except OSError as error:
            parser.error(str(error))
    command = [
        str(Path(executable).resolve()), "--headless", "--path", str(PROJECT),
        "res://tests/run_tests.tscn", "--",
    ]
    for key in ("case_filter", "cases", "shard"):
        value = getattr(args, key)
        if value is not None:
            command.append(f"--{key.replace('_', '-')}={value}")
    if args.include_e2e:
        command.append("--include-e2e")

    stdout_path = run_dir / "stdout.log"
    stderr_path = run_dir / "stderr.log"
    env = isolated_environment(run_dir, dict(os.environ))
    timed_out = False
    with stdout_path.open("wb") as stdout_file, stderr_path.open("wb") as stderr_file:
        try:
            process = subprocess.Popen(
                command, cwd=PROJECT, env=env, stdout=stdout_file, stderr=stderr_file,
                start_new_session=os.name != "nt",
            )
        except OSError as error:
            stderr_file.write(f"ERROR: {error}\n".encode("utf-8"))
            exit_code = 1
        else:
            try:
                exit_code = process.wait(timeout=args.timeout)
            except subprocess.TimeoutExpired:
                timed_out = True
                stop_process_tree(process)
                exit_code = process.returncode
            except KeyboardInterrupt:
                stop_process_tree(process)
                raise

    stdout = stdout_path.read_text(encoding="utf-8", errors="replace")
    stderr = stderr_path.read_text(encoding="utf-8", errors="replace")
    result = evaluate_run(stdout, stderr, exit_code, timed_out)
    result["case_filter"] = args.case_filter
    (run_dir / "summary.json").write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print(stdout, end="")
    print(stderr, end="", file=sys.stderr)
    if timed_out:
        print(f"[FAIL] process timeout after {args.timeout:g} seconds", file=sys.stderr)
    print(f"Test artifacts: {run_dir}")
    return 0 if result["passed"] else 1


if __name__ == "__main__":
    sys.exit(main())
