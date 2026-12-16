extends Node
## Minimal cross-scene event bus. See specs/001-player-movement-obstacles/contracts/events.md.
##
## Scenes emit these signals and never call each other directly.
## Add a signal only when two unrelated scenes need it.

## The player touched a hazard (&"hazard") or fell out of the course (&"fell").
signal attempt_failed(reason: StringName)

## The player reached the end of the course.
signal attempt_completed
