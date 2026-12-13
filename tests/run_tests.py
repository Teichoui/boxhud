from pathlib import Path
import argparse
import subprocess
import sys

from lupa.luajit21 import LuaRuntime


root = Path(__file__).resolve().parent.parent
parser = argparse.ArgumentParser()
parser.add_argument("--revision")
arguments = parser.parse_args()
test_files = sorted((root / "tests").glob("test_*.lua"))
sources = {}
if arguments.revision:
    test_files = [path for path in test_files if not path.name.startswith("test_comms_")]
    filenames = subprocess.check_output(
        ["git", "ls-tree", "-r", "--name-only", arguments.revision], cwd=root, text=True
    ).splitlines()
    for filename in filenames:
        if filename.endswith(".lua"):
            sources[filename] = subprocess.check_output(
                ["git", "show", f"{arguments.revision}:{filename}"], cwd=root, text=True
            )
failures = []
for test_file in test_files:
    runtime = LuaRuntime(unpack_returned_tuples=True)
    runtime.globals().testRoot = root.as_posix()
    runtime.execute("package.path = testRoot .. '/?.lua;' .. package.path")
    if sources:
        runtime.globals().baselineSources = runtime.table_from(sources)
        runtime.execute("""
            table.insert(package.loaders, 2, function(name)
                local source = baselineSources[name:gsub('%.', '/') .. '.lua']
                if source then return assert(loadstring(source, name)) end
            end)
        """)
    try:
        runtime.execute(test_file.read_text(encoding="utf-8"))
        print(f"PASS {test_file.name}")
    except Exception as error:
        failures.append(test_file.name)
        print(f"FAIL {test_file.name}: {error}")

print(f"{len(test_files) - len(failures)}/{len(test_files)} tests passed")
sys.exit(bool(failures))
