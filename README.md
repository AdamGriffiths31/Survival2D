# Desert Survival

**Status:** Work In Progress

A 2D survival game built using the **Godot Engine**, focused on fast-paced gameplay and progression mechanics.  
Survive escalating enemy waves in three arenas: Sun Court (5 minutes), Ember Canyon (7:30), and Royal Crypt (10 minutes). Clear all remaining enemies to win, including a final boss in Sun Court and Royal Crypt or a final horde in Ember Canyon. Level up and choose weapon specializations along the way.

This project showcases gameplay programming, character progression systems, and reward design in a real-time environment.

## Features

- Smooth and responsive **player movement**
- Dynamic **player leveling system** with experience gain
- **Reward system** for progression and upgrades
- Three distinct arenas with separate enemy pacing: Sun Court, Ember Canyon and Royal Crypt
- Ember Canyon features winding lanes, four entrances and a final 200-enemy horde instead of a boss
- Royal Crypt features four doorway spawns, resurgent mummies, animated torchlight and its own soundtrack

## Technologies Used

- [Godot Engine](https://godotengine.org/) (Game development)
- GDScript (Programming)
- [GUT](https://github.com/bitwes/Gut) 9.4.0 for automated tests

## Tests

GUT 9.4.0 is vendored in `addons/gut/`. Tests are grouped by feature inside `test/unit/` (rules and values) and `test/integration/` (real scenes, input and physics). Shared setup lives in `test/helpers/`. Weapon tests use a controlled arena with normal spawning and unrelated attacks disabled.

Godot 4.4 and Python 3 are required. From the project root:

```bash
GODOT=/path/to/godot PYTHON=python3 ./test/run_tests.sh
```

The runner imports the project, runs the feature-based GUT unit and integration suites at a fixed 60 FPS, checks actual viewport-dispatched desktop and touch input, and runs seeded full games in all three arenas. A natural defeat is valid in a full-game smoke test; victory must meet the real clearance conditions.

Each GUT run writes JUnit XML under `tmp/logs/`. The runner compares executed test identities against the source inventory, rejects pending or assertion-free tests, and rejects runtime errors except exact known Godot 4.4 import/teardown diagnostics. Tests run locally; test-only resources are excluded from Android exports. See [test conventions](test/README.md) for focused runs and how to write new tests.

## Gameplay

![Desert Survival title screen](images/readme/start-menu.png)

A 45-second showcase of Sun Court and Royal Crypt, weapon upgrades, bosses and experimental touch controls.

https://github.com/user-attachments/assets/09ccf8d6-8491-486b-a692-93da8d72f5b1
