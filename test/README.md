# Tests

Use Godot 4.4 and the pinned GUT 9.4.0 addon. The local runner also requires Python 3 and Bash (Git Bash on Windows).

## Running

From the repository root, run the full gate before a release or change that affects shared systems:

```bash
GODOT=/path/to/godot PYTHON=python3 ./test/run_tests.sh
```

For day-to-day development, append `unit`, `integration`, or `smoke` to run only that layer. Run the full gate before committing. To iterate on one GUT file after importing the project:

```bash
godot --headless --fixed-fps 60 -s res://addons/gut/gut_cmdln.gd -gconfig= -gtest=res://test/unit/weapons/test_weapon_stats.gd -gexit
```

Individual GUT runs are useful for diagnosis; only the local runner independently validates complete suite reports and unexpected engine errors. Reports are under `tmp/logs/`. There is no GitHub Actions workflow.

The smoke layer also exports the Android Debug resource pack with `--export-pack` and loads that pack headlessly. The check requires all 7 enemies, all 8 starting upgrades, all 7 upgrade guide paths, and one successful arena spawn. `--export-pack` does not need platform export templates; if a future preset does and the templates are missing, the runner skips only that pack check.

## Adding a test

- Put deterministic rules and values in `unit/<feature>/test_*.gd`; use a fresh object or resource instead of a full arena whenever possible.
- Put scene wiring, physics, signals, collisions, player input and real weapon interactions in `integration/<feature>/test_*.gd`. Instantiate real nodes; isolate unrelated spawning or attacks only when needed.
- Use GUT lifecycle hooks and automatic cleanup for test-owned nodes. Shared arena fixtures own the active scene and restore global state; cleanup failures are reported without counting successful cleanup as feature assertions.
- Name each test after one observable behavior. Arrange a fixture, exercise the real behavior, then assert its result. Verify design values against independently specified expectations rather than the same constants used to compute a result.
- Prefer signals, bounded condition waits, or physics frames to arbitrary sleeps. Seed random scenarios and check invariants rather than requiring a particular victory or exact survival time.
- Keep actual viewport-dispatched input and natural progression in `smoke/`; targeted integration tests may invoke a handler directly to isolate a specific rule, not to prove input routing.
- Our strict discovery check currently supports top-level named test methods. Prefer descriptive separate cases or table-driven cases inside one method. Keep helper scripts outside the test discovery directories.
- Physical Android input, visual presentation, audible balance and real hardware performance still require exported builds and manual or rendered checks. Headless passes do not prove these.

## Reading results

A test method is a scenario; assertions are individual expectations within it. More assertions do not necessarily indicate broader coverage. The full-run smoke checks accept a natural defeat and require that any victory satisfies the real clearance rules. Deliberately breaking a feature and observing a test fail is useful when reviewing a regression test.

## References

- [GUT 9.4.0 Quick Start](https://gut.readthedocs.io/en/v9.4.0/Quick-Start.html): suite separation, lifecycle hooks, waits and automatic cleanup.
- [GUT 9.4.0 memory management](https://gut.readthedocs.io/en/v9.4.0/Memory-Management.html): ownership and orphan detection.
- [Ashfall](https://github.com/GPTmadeit/ashfall): separate numerical combat tests and real movement/combat scene checks.
- [Top Cheese](https://github.com/ehlersio/top-cheese): fresh match state fixtures and a real physics-based scoring regression.
- [Sparta](https://github.com/Lacaedemon/sparta/blob/main/test/README.md): isolated tests and dedicated coverage reporting.
