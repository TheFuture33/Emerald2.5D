# Littleroot Rebuild Implementation Plan

> For agentic workers: use superpowers:subagent-driven-development for independent tasks and review checkpoints.

**Goal:** A playable, source-grounded Littleroot 2.5D test on the user's PC.

**Architecture:** Python imports immutable source records; Godot separates grid rules, pixel characters, environment geometry, and game UI. Native Godot renders actual 3D geometry; source map collision remains authoritative.

**Tech Stack:** Godot 4.7.1, GDScript, Python standard library.

**Spec:** `docs/superpowers/specs/2026-09-05-littleroot-design.md`

## Global constraints
- Branch `littleroot-rebuild`; original characters and exact map coordinates.
- 47 degree pitch, zero yaw; ground Z compensation 1/sin(47 degrees).
- No invented claims of full Emerald logic, no original ROM upload.
- Test and visually inspect on the user's running Godot engine.

## Task 1: Source import and rules
- [x] Create `tests/test_source_import.py` checking all 400 Littleroot cell values against source, door destinations, PNG hashes, missing-file failure.
- [x] Run the tests before implementation to observe failure.
- [x] Implement `tools/import_emerald.py`, preserving source bytes and provenance.
- [x] Implement `scripts/map_data.gd` for bounds, collision, elevation, source warps and sign lookups.
- [x] Test collision and warp roundtrips through actual imported data.

## Task 2: 3D art assets
- [x] Implement `scripts/environment_art.gd` with geometry builders for homes, lab, trees, flowers and signs; no gameplay ownership.
- [x] Use `build_house(parent, door_cell, mirrored)`, `build_lab(parent, door_cell)`, `build_tree(parent, position, seed)`, `build_flower(parent, position, seed)`, `build_sign(parent, position)`.
- [x] All input positions are world coordinates. Doors lie on building front, at y=0, z=door_cell.z; buildings extend toward negative Z. House width 5, physical depth 3, wall height 1.6, roof rise 1.0. Lab width 7, depth 3, wall height 1.7. Avoid clipping walkable cells.
- [x] Review geometry and inspect in rendered town; fix proportions and artifacts.

## Task 3: Playable integration
- [x] Build `scripts/pixel_actor.gd`, `scripts/littleroot.gd`, `scripts/hud.gd`, and `scenes/littleroot.tscn`.
- [x] Create cardinal stepping with collision, original walk/run frame sequences, pause-on-focus-loss and source NPC wander limits.
- [x] Connect signs/dialogue and source door destination/return transitions. Interior props align to imported blocked cells.
- [x] Replace `project.godot` entry point and remove old tracked benchmark stages/assets from this branch.

## Task 4: Verification and delivery
- [x] Run Python import tests and Godot headless rules tests.
- [x] Boot rendered game, move through town, interact, enter and exit buildings, capture screenshots.
- [x] Review code and screenshots; fix concrete defects and rerun affected verification.
- [x] Commit source, provenance, tests, documentation and checkpoint screenshots; push branch and launch visible game.

