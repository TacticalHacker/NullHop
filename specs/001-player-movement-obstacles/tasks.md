---
description: "Task list for Player Movement and Obstacles"
---

# Tasks: Player Movement and Obstacles

**Input**: Design documents from `/specs/001-player-movement-obstacles/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/](contracts/), [quickstart.md](quickstart.md)

**Tests**: Required. Constitution principle IV makes tests for every rule mandatory, so each rule is written test-first.

**Organization**: Grouped by user story so each can be built and checked on its own.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependency on unfinished tasks)
- **[Story]**: User story the task belongs to (US1, US2, US3)
- Paths are relative to the repository root

## Implementation status (2026-12-16)

**Written but never executed.** Godot was not available in the session that wrote this code, so none of it has been loaded, parsed or run: not the GDScript, not the scenes, not the tests. A task marked done means the file exists and was reviewed by hand against the plan, **not** that its tests pass.

Still open and needing the Godot 4.8 editor:

- **T004** Install GdUnit4 and settle risk R1 (no vendored third-party code was added without your say-so).
- **T026** Playtest with at least 5 people (SC-004, SC-005).
- **T028** Walk through quickstart.md.

First thing to do after opening the project: run T004, then the rule tests. Fix whatever fails before playing.

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Folders, shared settings and the test framework

- [X] T001 Create the `scenes/hazards/` and `tests/rules/` folders, each with a `.gitkeep`
- [X] T002 [P] Create the `MovementSettings` resource script with the fields, defaults and constraints from data-model.md in `scripts/rules/movement_settings.gd`
- [X] T003 [P] Create the `EventBus` autoload with signals `attempt_failed(reason: StringName)` and `attempt_completed` per contracts/events.md in `scripts/autoload/event_bus.gd`
- [ ] T004 Install the GdUnit4 v6.x addon into `addons/gdUnit4/`, enable it in `project.godot`, and run one trivial test on Godot 4.8 to settle risk R1 (needs network and the Godot editor; manual)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Input that every story needs

**⚠️ CRITICAL**: No story work starts until this phase is complete

- [X] T005 Create the `InputActions` autoload that registers `move_left`, `move_right`, `jump` and `duck` with the keyboard defaults from contracts/input-actions.md, only if missing, in `scripts/autoload/input_actions.gd`
- [X] T006 Register the `InputActions` and `EventBus` autoloads in `project.godot`

**Checkpoint**: Foundation ready

---

## Phase 3: User Story 1 - Run, jump and duck at a steady pace (Priority: P1) 🎯 MVP

**Goal**: A character that runs at a fixed speed, jumps, double jumps and ducks.

**Independent Test**: Run the empty test room. Check speed, jump height, the two-jump limit and ducking (quickstart step 2, first rows).

### Tests for User Story 1 ⚠️

> Write these first and make sure they FAIL before the implementation

- [X] T007 [P] [US1] Write `PlayerMotion` tests in `tests/rules/test_player_motion.gd`: velocity equals `run_speed` while an axis is held and 0 when released; ducking velocity equals `duck_speed`; every jump reaches the same apex whatever the press timing; a third press in one airtime does nothing; both jumps return on landing; ducking is ignored in the air; a ducked body with no headroom stays ducked and cannot jump; a jump works within `grace_time` after leaving a ledge but not after; after a ledge walk-off no more than `max_jumps` jumps are possible (FR-001 to FR-009, SC-001 to SC-003)
- [X] T008 [P] [US1] Write `JumpReach` tests in `tests/rules/test_jump_reach.gd`: `apex_height()` is about 36 px with default settings; `single_jump_reach()` is under `double_jump_reach()`; reach grows with `run_speed`; `clear_length_over()` shrinks as the height rises (SC-002)

### Implementation for User Story 1

- [X] T009 [US1] Implement `PlayerMotion` per data-model.md in `scripts/rules/player_motion.gd` (makes T007 pass)
- [X] T010 [US1] Implement `JumpReach` in `scripts/rules/jump_reach.gd` (makes T008 pass)
- [X] T011 [P] [US1] Create the player scene (`CharacterBody2D`, rectangle collision shape, colour rectangle) in `scenes/player/player.tscn`
- [X] T012 [US1] Implement the thin player script in `scripts/entities/player.gd`: read the four actions, call `PlayerMotion`, apply the velocity with `move_and_slide`, resize the collision shape and body rectangle for ducking, and test headroom with a shape query. Read `jump` with `Input.is_action_just_pressed` so a button held through a restart never causes a hidden jump (spec edge case) (depends on T009, T011)
- [X] T013 [US1] Create the empty test room (floor and player) in `scenes/levels/test_room.tscn` (depends on T012)

**Checkpoint**: US1 can be played and tested on its own in the test room

---

## Phase 4: User Story 2 - Survive a course of obstacles (Priority: P2)

**Goal**: A course with spikes, gaps and overhead hazards, where failing restarts it.

**Independent Test**: Play the course from start to end; check each obstacle and the restart (quickstart step 2, remaining rows).

### Tests for User Story 2 ⚠️

- [X] T014 [P] [US2] Write `AttemptRules` tests in `tests/rules/test_attempt_rules.gd`: starts RUNNING; `fail()` and `complete()` move it on; the first outcome wins; `is_out_of_bounds()` is true only below the limit (FR-011, FR-013)
- [X] T015 [P] [US2] Write validator tests in `tests/rules/test_course_validator.gd` for checks 1 to 5 of data-model.md: a good small layout passes; a short start area, a gap wider than the double-jump reach, over-long spikes, an overhead bar that does not require ducking (or blocks a ducked body) and two obstacles with less than 2 floor tiles between them each produce an error (FR-014, FR-015)

### Implementation for User Story 2

- [X] T016 [US2] Implement `AttemptRules` in `scripts/rules/attempt_rules.gd` (makes T014 pass)
- [X] T017 [US2] Implement `CourseLayout` (segment kinds, tiles, fixed geometry) with a short default course using all three obstacle kinds in `scripts/rules/course_layout.gd`
- [X] T018 [US2] Implement checks 1 to 5 of `CourseValidator` in `scripts/rules/course_validator.gd` (makes T015 pass; depends on T010, T017)
- [X] T019 [P] [US2] Create the hazard scene and script (`Area2D`, local `player_touched` signal, emits `EventBus.attempt_failed(&"hazard")`) in `scenes/hazards/hazard.tscn` and `scripts/entities/hazard.gd`
- [X] T020 [P] [US2] Create the end zone scene and script (`Area2D`, emits `EventBus.attempt_completed`) in `scenes/levels/end_zone.tscn` and `scripts/entities/end_zone.gd`
- [X] T021 [US2] Implement the course script in `scripts/entities/course.gd`: build floors, spikes, overhead bars and the end zone from `CourseLayout`; spawn the player at the start; fail when out of bounds; on failure reload the scene within 1 s (depends on T012, T016 to T020)
- [X] T022 [US2] Create `scenes/levels/test_course.tscn` and set it as the main scene in `project.godot`

**Checkpoint**: US1 and US2 both work; the course can be lost and won

---

## Phase 5: User Story 3 - A fair but demanding difficulty (Priority: P3)

**Goal**: A course that is demanding, always passable and gets harder.

**Independent Test**: The validator accepts the real course; playtest per quickstart step 3.

### Tests for User Story 3 ⚠️

- [X] T023 [P] [US3] Extend `tests/rules/test_course_validator.gd` with checks 6 and 7: a layout missing an obstacle kind or with under 12 obstacles fails; a layout whose last third is no tighter than its first third fails; the real default course passes every check (FR-015, FR-016, SC-006)

### Implementation for User Story 3

- [X] T024 [US3] Add checks 6 and 7 to `scripts/rules/course_validator.gd` (makes the T023 additions pass)
- [X] T025 [US3] Build the full default course in `scripts/rules/course_layout.gd`: at least 12 obstacles, a safe start area, tighter spacing and mixed obstacle combinations toward the end; keep it passing the validator
- [ ] T026 [US3] Playtest with at least 5 people who have not seen the game, record attempts per person in `specs/001-player-movement-obstacles/playtest.md`, and retune if SC-004 or SC-005 are missed (manual; needs a running build)

**Checkpoint**: All stories done

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T027 [P] Update the README: how to run the tests, current roadmap status for milestone 2
- [ ] T028 Run all of quickstart.md on Godot 4.8 and record any failures (manual)

---

## Dependencies & Execution Order

- Phase 1, then Phase 2, then the stories in priority order. US2 builds on US1 (the player) but both are independently testable: US1 in the test room, US2 in the course.
- Within a story: tests first (and failing), then rules, then scenes and scripts.
- T004 and T026 and T028 are manual: they need the Godot editor.

### Parallel opportunities

- T002 and T003 together; T007 and T008 together; T014 and T015 together; T019 and T020 together.

## Implementation Strategy

- **MVP**: Phases 1 to 3 (US1): a movement test room.
- Then US2 (obstacles and restart), then US3 (tuning and the validator's difficulty checks).
- Stop at each checkpoint and run the tests before continuing.
