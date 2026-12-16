# Contract: Input Actions

**Satisfies**: FR-018 | **Owner**: `scripts/autoload/input_actions.gd`

Everything that controls the player (keyboard now, on-screen touch buttons in a later feature) goes through these named actions. Game code reads only the action names, never raw keys or touches.

| Action | Meaning | Keyboard default | Read as |
| ------ | ------- | ---------------- | ------- |
| `move_left` | Move left | Left arrow, A | held (strength) |
| `move_right` | Move right | Right arrow, D | held (strength) |
| `jump` | Jump / double jump | Space, Up arrow, W | pressed (a fresh press only) |
| `duck` | Duck | Down arrow, S | held |

## Rules

1. The actions are registered at start-up if absent, so the project works with an empty input map.
2. `move_left` and `move_right` held together give an axis of 0 (FR edge case "left and right together").
3. `jump` is read as a fresh press. Holding it never repeats jumps.
4. A touch button triggers an action with `Input.action_press(name)` and `Input.action_release(name)`. No movement rule changes to support touch.
5. Adding or renaming an action is a contract change and needs this file updated first.
