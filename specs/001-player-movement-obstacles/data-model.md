# Data Model: Player Movement and Obstacles

**Feature**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md)

All types below are plain GDScript classes under `scripts/rules/` unless stated. None depends on the scene tree.

## MovementSettings (`Resource`)

| Field | Type | Default | Constraint |
| ----- | ---- | ------- | ---------- |
| `run_speed` | float (px/s) | 200.0 | > 0 |
| `duck_speed` | float (px/s) | 100.0 | > 0 and < `run_speed` |
| `gravity` | float (px/s²) | 1600.0 | > 0 |
| `max_fall_speed` | float (px/s) | 700.0 | > 0 |
| `jump_velocity` | float (px/s) | 340.0 | > 0 |
| `double_jump_velocity` | float (px/s) | 300.0 | > 0 |
| `max_jumps` | int | 2 | ≥ 1; the spec fixes it at 2 |
| `grace_time` | float (s) | 0.10 | ≥ 0 |
| `standing_height` | float (px) | 24.0 | > `ducking_height` |
| `ducking_height` | float (px) | 12.0 | > 0 |
| `body_width` | float (px) | 12.0 | > 0 |
| `tile_size` | int (px) | 18 | > 0 |

Relationship: referenced by `PlayerMotion`, `JumpReach` and `CourseValidator`.

## PlayerMotion

State: `ducking: bool`, `jumps_left: int`, `grace_left: float`, `velocity_y: float`.

Input per step: `axis` (-1, 0 or 1), `jump_pressed` (true only on the frame of a fresh press), `duck_held`, `on_floor`, `has_headroom` (true when there is room to stand), `delta`.

Output per step: the new velocity (`Vector2`).

### State transitions

```
GROUNDED_STANDING --duck held--------------------> GROUNDED_DUCKING
GROUNDED_DUCKING  --duck released & headroom-----> GROUNDED_STANDING
GROUNDED_DUCKING  --duck released & no headroom--> GROUNDED_DUCKING   (stays ducked)
GROUNDED_*        --jump (standing or headroom)---> AIRBORNE          (jumps_left = max_jumps - 1)
GROUNDED_*        --leaves floor, no jump--------> AIRBORNE           (grace period open)
AIRBORNE          --jump pressed, jumps_left > 0--> AIRBORNE          (jumps_left -= 1)
AIRBORNE          --lands-------------------------> GROUNDED_*        (jumps_left = max_jumps)
```

Rules:
- Ducking can only begin on the floor. In the air the body is standing height unless there is no headroom.
- A jump from a ducked body needs headroom; otherwise it is ignored.
- The grace period lets a jump work after leaving a ledge. When the grace period ends without a jump, that ground jump is spent, so no more than `max_jumps` jumps are possible between landings.

## JumpReach

Pure functions derived from `MovementSettings`:

| Function | Meaning |
| -------- | ------- |
| `apex_height()` | Highest point of a single jump above the takeoff level |
| `single_jump_reach()` | Horizontal distance of a single jump landing on the same level |
| `double_jump_reach()` | Largest horizontal distance of a double jump, over all second-press timings |
| `clear_length_over(height)` | Horizontal distance during which a single jump stays above `height` |

## CourseLayout

An ordered list of `Segment` values.

| Field | Type | Notes |
| ----- | ---- | ----- |
| `kind` | enum `FLOOR`, `GAP`, `SPIKES`, `OVERHEAD` | |
| `tiles` | int | Length along the course; ≥ 1 |

Fixed geometry (in pixels): spike height 12; overhead bar underside 16 above the floor and 36 thick (top at 52).

## CourseValidator

`validate(layout, settings) -> Array[String]`: a list of problems, empty when valid. Checks (each is a requirement):

| # | Check | Requirement |
| - | ----- | ----------- |
| 1 | First segment is `FLOOR` of at least 8 tiles; last is `FLOOR` of at least 4 tiles | FR-014, edge case |
| 2 | Every `GAP` is between two floor-bearing segments and no wider than 90% of `double_jump_reach()` | FR-011, FR-015 |
| 3 | Every `SPIKES` segment plus the body width fits within 90% of `clear_length_over(spike height)` | FR-010, FR-015 |
| 4 | Overhead bars are at least 2 tiles long, their underside is above the ducking body and below the standing body, and their top is above the jump apex (so ducking is the only way past) | FR-012, FR-015 |
| 5 | Consecutive obstacles are separated by at least 2 `FLOOR` tiles | FR-015 |
| 6 | All three obstacle kinds appear, with at least 12 obstacles in total | spec User Story 2 |
| 7 | Mean floor spacing between obstacles in the last third is smaller than in the first third, and the last third has at least 2 distinct obstacle kinds | FR-016 |

## AttemptRules

State: `RUNNING`, `FAILED`, `COMPLETED`.

| From | Event | To |
| ---- | ----- | -- |
| RUNNING | `fail()` | FAILED |
| RUNNING | `complete()` | COMPLETED |
| FAILED, COMPLETED | any event | unchanged (first outcome wins) |

`is_out_of_bounds(y, limit)` is true when the character has fallen below the bottom of the course.

## Scene-side entities (not unit tested; adapters only)

| Entity | Kind | Role |
| ------ | ---- | ---- |
| Player | `CharacterBody2D` | Reads input, calls `PlayerMotion`, resizes its collision shape, reports hits |
| Hazard | `Area2D` | Emits `player_touched` when the player enters |
| EndZone | `Area2D` | Emits `player_touched` at the course end |
| Course | `Node2D` | Builds floors and hazards from `CourseLayout`, owns the attempt |
