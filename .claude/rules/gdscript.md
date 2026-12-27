---
paths:
  - "game/**/*.gd"
---

# GDScript and GECS

- After adding or renaming a `class_name`, run `godot --headless --path game --import` (the `make` commands do this) or Godot will not find the class.
- Commit the `.gd.uid` file that Godot creates next to each new script.
- New modules under `game/` must be added to `FORBIDDEN_DEPENDENCIES` in `game/tests/unit/test_project_structure.gd`.
- Read settings only in `*/bootstrap/*_config.gd`, through `EnvironmentReader`. Document each new variable in `docs/DEVELOPMENT.md`.
- Log through `AppLog` with a constant message and values as fields.
- Component constructors need default values for all parameters; GECS duplicates components when entities are added.
