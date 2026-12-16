# Quickstart: Validate Player Movement and Obstacles

**Feature**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md)

## Prerequisites

- Godot 4.8 (standard build), with the project opened once so `.godot/` is generated.
- The GdUnit4 addon installed into `addons/gdUnit4/` and enabled (task T004). Check the version works on 4.8 first; see risk R1 in [research.md](research.md).

## 1. Run the rule tests

From the repository root (path to your Godot executable as needed):

```sh
godot --headless --path . -s -d res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests
```

Expected: all suites under `tests/rules/` pass. Covers FR-001 to FR-009 and FR-013 to FR-017 and SC-001 to SC-003 and SC-006 (course passability).

If the command flags differ in your GdUnit4 version, run the tests from the GdUnit4 panel in the editor instead.

## 2. Play the course

1. Open the project in Godot and press **F5**.
2. The course scene starts. Use the keys from [contracts/input-actions.md](contracts/input-actions.md).

| Check | Expected | Requirement |
| ----- | -------- | ----------- |
| Hold right, release | Moves at a constant speed, stops at once | FR-001, FR-002 |
| Tap jump twice in the air | Two jumps, a third press does nothing | FR-003, FR-004 |
| Land, jump twice again | Both jumps are back | FR-005 |
| Hold duck on the ground | Body visibly half height, moves slower | FR-006, FR-007 |
| Walk into the overhead bar standing | Attempt ends, course restarts | FR-012, FR-013 |
| Duck under it | Passes safely | FR-012 |
| Release duck under the bar | Stays ducked until clear | FR-008 |
| Touch spikes / fall in a gap | Attempt ends, restart in under 1 s | FR-010, FR-011, SC-008 |
| Walk off a ledge and jump just after | The jump still works | FR-009 |
| Reach the end zone | The attempt completes | FR-014 |

## 3. Playtest for difficulty (SC-004, SC-005)

Give the game to at least 5 people who have not seen it. Count attempts to finish. Target: median 3 to 8; at least 80% finish within 15; no more than 1 in 5 finish first try. If it is too easy or too hard, change values in `scripts/rules/movement_settings.gd` or the course in `scripts/rules/course_layout.gd`, then re-run step 1: the validator keeps the course passable.

## 4. Tune check (SC-007)

Change `run_speed` in `movement_settings.gd`, rerun step 1 and step 2. The change applies everywhere with no other edit. If the course becomes impossible, the validator test names the obstacle that no longer fits.
