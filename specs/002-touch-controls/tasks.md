---
description: "Task list for Touch Controls"
---

# Tasks: Touch Controls

**Input**: [plan.md](plan.md), [spec.md](spec.md)

**Tests**: Required (constitution principle IV): rule tests first.

## Format: `[ID] [P?] [Story] Description`

## Phase 1: Foundational

- [X] T001 [P] Write layout tests in `tests/rules/test_touch_layout.gd`: four buttons inside the safe area; left and right on the left half, jump and duck on the right half; no two overlap; each at least 9 mm; shrinks only when the screen is too small; hit areas fill the gaps without overlapping; visibility rule (touchscreen, mobile, forced, none) (FR-001, FR-009, FR-010, FR-013, FR-014, FR-015, SC-005, SC-007)
- [X] T002 Implement `TouchLayout` in `scripts/rules/touch_layout.gd` (makes T001 pass)
- [X] T003 [P] Write tracker tests in `tests/rules/test_touch_tracker.gd`: a touch presses the button under it; lifting releases; sliding from one button to another releases the first and presses the second; sliding off releases; two fingers on one button stay pressed until the last lifts; left plus right both pressed; touches away from buttons do nothing; three simultaneous touches; `clear()` releases everything; a layout change re-evaluates held touches; changes are reported once (FR-003 to FR-008, SC-003)
- [X] T004 Implement `TouchTracker` in `scripts/rules/touch_tracker.gd` (makes T003 pass)

## Phase 2: User Story 1 - Play with two thumbs (P1) 🎯 MVP

- [X] T005 [US1] Create the autoload scene and script: draw the four buttons, handle screen touch and drag, apply changes with `Input.action_press` and `Input.action_release`, release everything on pause or focus loss, in `scenes/ui/touch_controls.tscn` and `scripts/ui/touch_controls.gd`
- [X] T006 [US1] Register the `TouchControls` autoload in `project.godot`
- [X] T007 [US1] Check in a real Godot run with synthetic multi-touch: hold right, tap jump, slide to duck, interrupt (FR-002 to FR-008)

## Phase 3: User Story 2 - Easy to hit and read (P2)

- [X] T008 [US2] Pressed-state look, translucency, symbols, safe-area and screen-density placement in `scripts/ui/touch_controls.gd` (FR-010 to FR-013)
- [ ] T009 [US2] Check on a real phone: button size, thumb reach, notch clearance, SC-001 and SC-006 with testers (manual). Checked so far on an Android 15 emulator (Pixel 6 profile, 420 dpi) and a Samsung Galaxy S25 Ultra (Android 17): buttons appear by themselves, are sized and placed as designed, and real touches drive the game. Still open: the tester-based criteria (SC-001, SC-004, SC-006) with several people.

## Phase 4: User Story 3 - Right controls on the right device (P3)

- [X] T010 [US3] Show on touch devices, hide on computers, force on with `--touch` or `NULLHOP_TOUCH=1` with mouse clicks as touches (FR-014 to FR-016)

## Phase 5: Polish

- [X] T011 [P] README controls table and testing section updated

## Notes

T009 and the tester-based success criteria (SC-001, SC-004, SC-006) need a real phone and real people. Everything else was checked in Godot 4.8 on a computer with synthetic touches.
