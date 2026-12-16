# Contract: Game Events

**Satisfies**: constitution principle III (signals over coupling) | **Owner**: `scripts/autoload/event_bus.gd`

A minimal autoload that carries cross-scene events. Scenes emit them; they never call each other.

| Signal | Arguments | Emitted by | Listened to by | Meaning |
| ------ | --------- | ---------- | -------------- | ------- |
| `attempt_failed` | `reason: StringName` | Hazard, Course | Course | The player touched a hazard (`&"hazard"`) or fell out of the course (`&"fell"`) |
| `attempt_completed` | none | EndZone | Course | The player reached the end of the course |

## Local signals (not on the bus)

| Node | Signal | Meaning |
| ---- | ------ | ------- |
| Hazard | `player_touched` | The player's body entered the hazard area |
| EndZone | `player_touched` | The player's body entered the end area |

The bus is limited to the two signals above. Add a signal only when two unrelated scenes need it.
