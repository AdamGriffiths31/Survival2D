Keep temporary playtest files under `tmp/`. Write logs to `tmp/logs/`, screenshots to `tmp/screenshots/`, and one-off test scripts to `tmp/tools/`. Create subfolders as needed. Use Godot's `--log-file` option for local test runs.

Before committing, run the full local test suite with `./test/run_tests.sh` and resolve any failures (see `test/README.md` for setup).
