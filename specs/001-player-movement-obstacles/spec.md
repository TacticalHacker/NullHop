# Feature Specification: Player Movement and Obstacles

**Feature Branch**: `001-player-movement-obstacles`

**Created**: 2026-12-16

**Status**: Draft

**Input**: User description: "player should be able to jump and duck, there should be obstacles, player should have a set speed, game should be moderately difficult, not very easy."

## Clarifications

### Session 2026-12-16

These were resolved by adopting the recommended answer for each question, since the full speckit flow was run in one pass. They were not individually confirmed with the project owner, so change them here if they are wrong.

- Q: Does the character run forward automatically, or only while the player holds a direction? → A: Only while a direction is held, always at the same fixed speed (not an auto-runner).
- Q: Can the character move while ducking? → A: Yes, at a fixed ducking speed slower than the run speed (FR-007).
- Q: Is ducking hold-to-duck or tap-to-toggle? → A: Hold-to-duck. The character stands as soon as the input is released and there is room (FR-006, FR-008).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Run, jump and duck at a steady pace (Priority: P1)

The player controls a character that moves left and right at one fixed speed, can jump (and double jump), and can duck. Movement is predictable: the same input always gives the same result, so the player can learn to judge distances and timing.

**Why this priority**: Everything else in the game depends on the character feeling responsive and consistent. With only this story built, a player can already run around a test room and enjoy the movement.

**Independent Test**: Place the character in an empty test room with a floor. Run, jump, double jump and duck using the keyboard, and measure the speed and jump size. Delivers a playable "movement toy" with no obstacles at all.

**Acceptance Scenarios**:

1. **Given** the character is standing still on the ground, **When** the player holds a direction, **Then** the character moves in that direction at the fixed run speed immediately and stops when the input is released, with no speeding up or slowing down over time.
2. **Given** the character is on the ground, **When** the player presses jump, **Then** the character leaves the ground and rises to the same height every time. Holding the button for longer does not change the height.
3. **Given** the character is in mid-air after a jump, **When** the player presses jump once more, **Then** the character jumps a second time. A third press in the same airtime does nothing.
4. **Given** the character has used its double jump, **When** it lands on the ground, **Then** both jumps are available again.
5. **Given** the character is on the ground, **When** the player holds duck, **Then** the character's body becomes visibly shorter and stays that way until the player releases duck.
6. **Given** the character is ducking, **When** the player holds a direction, **Then** the character moves at the fixed slower ducking speed.
7. **Given** the character has just walked off a ledge, **When** the player presses jump within a short grace period, **Then** the jump still works as if the character were on the ground.

---

### User Story 2 - Survive a course of obstacles (Priority: P2)

The player crosses a test course that contains three kinds of obstacle, each demanding a different skill: floor spikes (jump over them), gaps in the floor (jump or double jump across them), and overhead hazards (duck under them). Touching a spike or overhead hazard, or falling into a gap, costs the player the attempt, and the course restarts.

**Why this priority**: Obstacles are what turn the movement into a game, and they are the reason ducking exists. This story depends on User Story 1.

**Independent Test**: Load the test course and play from the start to the end flag. Each obstacle type can also be checked on its own in a short test corridor.

**Acceptance Scenarios**:

1. **Given** a floor spike is ahead, **When** the character touches it, **Then** the attempt ends and the player restarts from the beginning of the course.
2. **Given** a floor spike is ahead, **When** the player jumps over it, **Then** the character passes safely.
3. **Given** a gap in the floor, **When** the character falls below the bottom of the course, **Then** the attempt ends and the player restarts.
4. **Given** a gap that is wider than a single jump can cross, **When** the player uses a double jump, **Then** the character reaches the far side.
5. **Given** an overhead hazard at head height, **When** the character walks into it standing up, **Then** the attempt ends.
6. **Given** an overhead hazard at head height, **When** the player ducks and moves under it, **Then** the character passes safely.
7. **Given** the character is ducked under an overhead hazard, **When** the player releases duck, **Then** the character stays ducked until there is room to stand, and is not harmed by the hazard.
8. **Given** the player restarts after a failed attempt, **When** the new attempt begins, **Then** the course is back in its original state and the character is at the start with both jumps available.

---

### User Story 3 - A fair but demanding difficulty (Priority: P3)

The course is tuned so that a new player usually fails a few times before finishing. Obstacles are placed in combinations that need quick decisions (for example, a jump straight into a duck), but every obstacle can always be beaten using only the character's normal abilities.

**Why this priority**: Difficulty is tuned last, once movement and obstacles exist, and can be adjusted without changing how anything works.

**Independent Test**: Have people who have not seen the game play the course and record how many attempts each needs to finish.

**Acceptance Scenarios**:

1. **Given** a first-time player, **When** they play the course from the start, **Then** they usually fail a few times before finishing, as measured by SC-004 and SC-005.
2. **Given** any obstacle or combination of obstacles in the course, **When** the player makes the correct inputs with sensible timing, **Then** the obstacle is always passable with no luck involved and no unavoidable hit.
3. **Given** the course gets harder toward its end, **When** a player reaches the later sections, **Then** they meet tighter spacing and combinations of different obstacle types, not just more of the same.

---

### Edge Cases

- **Jump while ducking:** the character stands and jumps if there is room above it. If an overhead hazard or low ceiling blocks standing, the jump does nothing.
- **Duck in mid-air:** ignored. The character can only duck when on the ground.
- **Duck held during a jump:** the character stays full height in the air. If duck is still held when it lands, it lands ducked.
- **Left and right pressed together:** the character does not move.
- **Jump held down:** a held button does not repeat jumps. Each jump needs a fresh press.
- **Landing exactly on the edge of a gap or a spike:** the result must be the same every time for the same position. A character fully standing on solid floor is safe.
- **Gap and spike at the very start of a course:** the player always has a safe starting area long enough to try the controls before the first obstacle.
- **Falling while ducked:** the character recovers its full height on landing if there is room.
- **Restart while an input is held:** the held input applies normally to the new attempt and does not cause a hidden jump.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The player MUST be able to move the character left and right at one fixed run speed. Speed does not depend on how long the input has been held and is the same on every level.
- **FR-002**: The character MUST stop moving when no direction input is held.
- **FR-003**: The player MUST be able to jump. Jump height MUST be the same on every jump regardless of how long the button is held.
- **FR-004**: The player MUST be able to perform one additional jump while in the air (double jump), and MUST NOT be able to perform more than two jumps before landing.
- **FR-005**: Both jumps MUST be restored when the character lands on the ground.
- **FR-006**: The player MUST be able to duck while on the ground. Ducking MUST make the character's solid body shorter, and the change MUST be visible to the player.
- **FR-007**: While ducking, the character MUST move at a fixed ducking speed, slower than the run speed.
- **FR-008**: The character MUST NOT stand up while there is not enough room above it. It stays ducked until there is room.
- **FR-009**: A short grace period MUST allow the player to jump after walking off a ledge.
- **FR-010**: The course MUST contain floor spikes that end the attempt on touch.
- **FR-011**: The course MUST contain gaps in the floor that end the attempt if the character falls into them.
- **FR-012**: The course MUST contain overhead hazards that end the attempt on touch with a standing character and are safe to pass while ducking.
- **FR-013**: When an attempt ends, the course MUST restart from its beginning in its original state, with the character at the start and both jumps available.
- **FR-014**: The course MUST include a start area with no hazards and an end point that the player reaches to complete the course.
- **FR-015**: Every obstacle and every combination of obstacles in the course MUST be passable using only the abilities defined in this spec (run, jump, double jump, duck) at the fixed speeds.
- **FR-016**: The course MUST get harder from start to end through tighter spacing and combinations of obstacle types.
- **FR-017**: All movement values (run speed, ducking speed, jump height, grace period) MUST be easy to find and change in one place, so difficulty can be tuned without changing how the game works.
- **FR-018**: The same controls MUST be available on keyboard now, and MUST be defined so that on-screen touch buttons (left, right, jump, duck) can later trigger the same actions without changes to the movement rules.

### Key Entities

- **Player character**: the controlled hero. Has a position, a facing direction, a state (standing, ducking, in the air), the number of jumps left, and a body whose height changes when ducking.
- **Movement settings**: the tunable numbers that define how the character feels: run speed, ducking speed, jump height, number of jumps allowed and the ledge grace period.
- **Obstacle**: anything that can end an attempt. Types: floor spike, gap, overhead hazard. Each has a location and the ability needed to pass it.
- **Course**: an ordered layout of a start area, obstacles and an end point. Restarts to its original state.
- **Attempt**: one run through the course from start until it ends in failure or completion.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Run speed is identical across 100% of measured samples. Over repeated measurements of crossing a fixed distance, results differ by no more than 2%.
- **SC-002**: Jump height is identical on every jump. Over 20 jumps with different button hold times, results differ by no more than 2%.
- **SC-003**: No character state allows more than two jumps between landings, across all tested sequences of rapid presses.
- **SC-004**: In a playtest of at least 5 people who have not seen the game, the median number of attempts to complete the course is between 3 and 8.
- **SC-005**: In the same playtest, at least 80% of players finish the course within 15 attempts, and no more than 1 in 5 finish on their very first attempt.
- **SC-006**: A tester who knows the course can complete it with no failed attempt, proving every obstacle can be passed with correct inputs.
- **SC-007**: A change to any movement value takes effect in the game by editing that one value, with no other change needed.
- **SC-008**: A failed attempt returns the player to the start of a fresh course in under 1 second.

## Assumptions

- **Fixed speed means constant, not automatic.** The character moves only while the player holds a direction (the game is not an auto-runner), but always at the same speed, with no acceleration. This follows the project's plan of left and right buttons.
- **Starting values are tunable guesses.** Run speed of roughly one screen width in about 3 seconds; ducking speed about half the run speed; a single jump clears an obstacle about 2 tiles high and a gap about 4 tiles wide; a double jump clears a gap of about 7 tiles; a ledge grace period of about a tenth of a second. All are expected to change during tuning (FR-017).
- **Difficulty is judged by attempts.** "Moderately difficult, not very easy" is defined as the playtest numbers in SC-004 and SC-005.
- **Failure restarts the whole course.** There are no checkpoints yet. They arrive in a later feature, which will change the restart point but not these rules.
- **Scope of obstacles.** This feature covers only static obstacles: floor spikes, gaps and overhead hazards. Moving platforms, the patrolling enemy, coins, the end flag's score and menus are separate features. The end point here only has to end the course.
- **Overhead hazards and ducking are v1 additions.** They are not in the original v1 scope and were added by amending the constitution (v1.1.0).
- **Input.** Keyboard is used for this feature (arrow keys or A/D to move, Space to jump, Down arrow or S to duck). Touch buttons come in a later feature and MUST include a duck button.
- **Single player, one character, landscape view, side-on 2D.** No health bar: one hit ends the attempt.
- **Dependency:** the project scaffold from the repository setup (Godot project, constitution) is in place.
