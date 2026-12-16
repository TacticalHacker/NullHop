# Phase 0 Research: Player Movement and Obstacles

**Feature**: [spec.md](spec.md) | **Date**: 2026-12-16

## Verified facts (checked 2026-12-16)

| Fact | Source |
| ---- | ------ |
| Godot 4.8-stable was published 2026-12-10 (newest stable; 4.7.2 is the newest of the older line). | GitHub releases API, `godotengine/godot` |
| GdUnit4 latest stable is v6.2.3 (2026-11-01). The repository moved from `MikeSchulze/gdUnit4` to `godot-gdunit-labs/gdUnit4`; the old URL redirects. | GitHub releases API |
| GdUnit4 v6.x requires at least Godot 4.5. Release notes mention 4.7; none of the notes I read mention 4.8. | GdUnit4 docs and release notes |

**Not verified:** that GdUnit4 v6.2.3 runs on Godot 4.8. Web search results still described 4.8 as a pre-release, so the gap is documented rather than assumed away. This is the plan's main risk (see R1).

## Decisions

### D1. Rules are plain classes; the player script is a thin adapter
- **Decision:** Movement is computed by `PlayerMotion` (a `RefCounted` class with no scene-tree dependency). It takes explicit inputs (axis, jump pressed, duck held, on floor, headroom, delta) and returns a velocity. The `CharacterBody2D` script only reads input, calls it and applies the result.
- **Rationale:** Constitution I and IV. Jump limits and duck rules can be unit tested without physics or a running scene.
- **Alternatives:** Putting the logic inside the `CharacterBody2D` script (rejected: testable only with a scene runner and real physics); a state-machine node tree (rejected: more nodes than three states justify).

### D2. Tuning lives in one `MovementSettings` resource script
- **Decision:** A `Resource` script with exported fields and in-code defaults holds run speed, ducking speed, gravity, jump velocities, jump count, grace period and body heights.
- **Rationale:** FR-017 and SC-007: one place to change. A resource can later be overridden by a `.tres` without code changes.
- **Alternatives:** Scattered constants (rejected, violates FR-017); a JSON file (rejected, no benefit over a typed resource).

### D3. Fixed jump height, so no variable jump
- **Decision:** A jump always applies the same launch velocity; holding the button never changes the height.
- **Rationale:** FR-003 and SC-002 require identical jump height whatever the hold time.
- **Alternatives:** Short-hop on early release (rejected: contradicts the spec).

### D4. Starting physics values, derived to match the spec's assumptions
Tile size is 18 px (Kenney Pixel Platformer). Viewport is 640 px wide.

| Setting | Value | Result |
| ------- | ----- | ------ |
| Run speed | 200 px/s | One screen width (640 px) in 3.2 s |
| Ducking speed | 100 px/s | Half of run speed |
| Gravity | 1600 px/s² | |
| Jump launch velocity | 340 px/s | Apex height 36 px = 2.0 tiles; airtime 0.425 s; flat reach 85 px = 4.7 tiles |
| Double jump launch velocity | 300 px/s | Reach is 137 px (7.6 tiles) with the second jump at the apex, and up to 160 px (8.9 tiles) with the second jump just before landing |
| Spike clearance | 12 px high | A jump stays above 12 px for 69 px of travel. A spike of length L needs L plus the 12 px body width to fit inside that, so 2-tile spikes (48 px) leave a comfortable window and 3-tile spikes (66 px) leave almost none |
| Ledge grace period | 0.10 s | |
| Standing body | 12 × 24 px | |
| Ducking body | 12 × 12 px | |

These land inside the spec's assumed ranges (single-jump gap about 4 tiles, double-jump gap about 7 tiles). `JumpReach` computes the real reach from the settings, so a retune never silently breaks the course.

### D5. Course is data, and a validator proves it is passable
- **Decision:** The course is an ordered list of segments (floor, gap, spikes, overhead) in tiles, held in a `CourseLayout` rule class. A `CourseValidator` checks it against `MovementSettings` and `JumpReach`.
- **Rationale:** FR-015 (always passable), FR-016 (gets harder) and SC-006 become automated tests instead of manual checks. A failing validator means a retune made the course impossible.
- **Alternatives:** A hand-built tile map (rejected for this feature: cannot be unit tested, and tile-set resources cannot be reliably hand-written or checked without the editor).

### D6. Input actions are registered in code
- **Decision:** An autoload registers the actions `move_left`, `move_right`, `jump` and `duck` (with keyboard defaults) at start-up if they are missing.
- **Rationale:** FR-018. Touch buttons later call the same actions. Code registration avoids hand-writing Godot's serialized key-event format, which cannot be checked without the editor.
- **Alternatives:** An `[input]` block in `project.godot` (rejected as fragile to hand-write).

### D7. Placeholder visuals
- **Decision:** Solid-colour rectangles stand in for art in this feature. Kenney sprites arrive with the level milestone.
- **Rationale:** Art is not part of the spec. Colour-coded shapes are enough to judge movement and difficulty.

### D8. No checkpoints; restart reloads the course
- **Decision:** On failure, reload the course scene after a short delay (under 1 s).
- **Rationale:** Matches the spec's assumption and SC-008.

## Risks

| ID | Risk | Mitigation |
| -- | ---- | ---------- |
| R1 | GdUnit4 v6.2.3 may not support Godot 4.8. | Install it first (task T004) and run one trivial test before relying on the suite. If it fails, try the newest v6.x or the GdUnit4 `master` branch before changing anything else. |
| R2 | The hand-written GDScript and scene files have never been loaded by Godot. | Rules are pure and heavily tested; scenes are kept minimal. The quickstart lists the first things to check on opening the project. |
| R3 | "Moderately difficult" depends on human feel, not code. | The validator keeps the course passable and ramping; SC-004 and SC-005 are only settled by playtesting. Values are tunable in one place. |
