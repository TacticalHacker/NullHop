# Implementation Plan: Touch Controls

**Branch**: `002-touch-controls` | **Date**: 2026-12-16 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/002-touch-controls/spec.md`

## Summary

Four on-screen buttons (left, right, jump, duck) that drive the same input actions as the keyboard, so the movement rules do not change. Where the buttons sit and how touches map to them are plain, tested rule classes (`TouchLayout`, `TouchTracker`). A single autoload scene draws the buttons, feeds touches to the tracker and applies the result with `Input.action_press` / `action_release`. It is an autoload so a finger held through an attempt restart stays held.

## Technical Context

**Language/Version**: GDScript, Godot 4.8, statically typed

**Primary Dependencies**: None

**Storage**: N/A

**Testing**: GdUnit4-style unit tests for the two rule classes; scripted multi-touch check in a real Godot run for the scene

**Target Platform**: Android phones (landscape); any touchscreen platform works unchanged (FR-017)

**Project Type**: Mobile game (single Godot project)

**Performance Goals**: Button press visible in under 100 ms (SC-002): the action is applied inside the same frame the touch event arrives

**Constraints**: Rules free of scene-tree dependencies; no change to movement rules; layout values in one place (FR-018)

**Scale/Scope**: 4 buttons, up to 3 simultaneous touches

## Constitution Check

| Principle | Status | Evidence |
| --------- | ------ | -------- |
| I. Rules in plain scripts | Pass | `TouchLayout` and `TouchTracker` have no scene-tree use; the autoload script only adapts engine events to them |
| II. One scene per thing | Pass | One `touch_controls.tscn` |
| III. Signals over coupling | Pass | The scene talks to the game only through the input actions in [contracts/input-actions.md](../001-player-movement-obstacles/contracts/input-actions.md) |
| IV. Test the rules | Pass | One suite per rule class, written first |
| V. Red CI blocks the merge | N/A now | CI is roadmap milestone 9 |
| VI. No secrets in Git | Pass | Nothing sensitive |
| VII. Small and shippable | Pass | Touch buttons are in the v1 scope |

## Design decisions

- **D1. Tracker holds touch points, not buttons.** It stores each finger's last position and works out the pressed actions from the current layout. A finger that slides, a layout that changes (screen turn) and two fingers on one button all follow from that without special cases (spec edge cases).
- **D2. Autoload.** The controls must outlive the course scene: the course reloads on every failure, and a finger that stays down must stay down (spec User Story 1, scenario 7).
- **D3. Physical size from screen density.** Button size is chosen in millimetres (13 mm, never below the 9 mm minimum of FR-010) and converted to the game's 640 × 360 units with the device's DPI, so buttons feel the same on any phone.
- **D4. Hit areas fill the gaps.** Each button's touchable area is its drawn square grown by half the gap to its neighbour, so sliding a thumb between left and right never crosses a dead zone, but a touch away from the buttons still does nothing.
- **D5. Visibility.** Shown when the device has a touchscreen or is a mobile build, or when forced with the `--touch` argument or `NULLHOP_TOUCH=1`. In forced mode on a computer, mouse clicks act as touches (FR-015).
- **D6. Safe area.** The layout is placed inside `DisplayServer.get_display_safe_area()`, converted to game units, so notches and rounded corners never cover a button (FR-013).
- **D7. Release on interruption.** App pause, focus loss and window focus loss clear every touch (FR-007).
- **D8. Drawn in code.** Round translucent buttons with arrow symbols, so there are no extra assets.

## Project Structure

```text
specs/002-touch-controls/
├── plan.md
├── spec.md
├── tasks.md
└── checklists/requirements.md
scripts/
├── rules/
│   ├── touch_layout.gd        where the four buttons sit, how big, and whether to show them
│   └── touch_tracker.gd       fingers in, pressed actions out
└── ui/
    └── touch_controls.gd      autoload adapter: input events, drawing, applying actions
scenes/ui/touch_controls.tscn  autoload scene
tests/rules/
├── test_touch_layout.gd
└── test_touch_tracker.gd
```

**Structure Decision**: Follows the repository layout in the README and constitution. No new top-level folders.
