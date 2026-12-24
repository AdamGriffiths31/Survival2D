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

Godot 4.4 is required. From the project root:

```bash
GODOT=/path/to/godot ./test/run_tests.sh
```

The script imports the project, then runs the unit tests and the integration tests. Pause, key, and focus checks inject input, which reaches the game under Godot 4.4 `--headless`. Touch focus-loss and Android Back are covered in the integration tests. A final launch with `--touch-controls` checks that the flag turns touch mode on. GUT treats that flag as an unknown option, so the flag check runs outside GUT.

A run fails if Godot exits non-zero, if the log contains a script error, or if either suite has no passing tests or assertions. Godot 4.4 can require a second import on a clean checkout; the runner retries only the known custom-theme bootstrap error. Tests run at a fixed 60 FPS. Pending issue placeholders run no assertions and do not count as passing tests. Test-only resources are excluded from Android exports.

## Gameplay

![Desert Survival title screen](images/readme/start-menu.png)

A 45-second showcase of Sun Court and Royal Crypt, weapon upgrades, bosses and experimental touch controls.

https://github.com/user-attachments/assets/09ccf8d6-8491-486b-a692-93da8d72f5b1
