# Feature Specification: Touch Controls

**Feature Branch**: `002-touch-controls`

**Created**: 2026-12-16

**Status**: Draft

**Input**: User description: "yes" to the next-step offer: on-screen touch buttons (left, right, jump, duck) so the game can be played on a phone, written so it is not tied to one phone platform.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Play the whole game with two thumbs (Priority: P1)

On a phone, the player sees four buttons on the screen: left and right on the left side, jump and duck on the right side. Holding a button does what the matching key does: moving, ducking, and (on each fresh touch) jumping. The player can hold a direction with one thumb while tapping jump or duck with the other, and can finish the course without touching the keyboard.

**Why this priority**: Without this the game cannot be played on a phone at all. This is the single blocker between "works on a computer" and "works on a phone".

**Independent Test**: On a touchscreen device, start the course and finish it using only the on-screen buttons.

**Acceptance Scenarios**:

1. **Given** the course is running on a touchscreen, **When** the player holds the right button, **Then** the character runs right at the same fixed speed as with the keyboard, and stops when the finger lifts.
2. **Given** the character is on the ground, **When** the player taps jump, **Then** it jumps exactly as it does with the keyboard.
3. **Given** the character is in the air after a jump, **When** the player taps jump again, **Then** it double jumps, and a third tap in the same airtime does nothing.
4. **Given** the character is on the ground, **When** the player holds duck, **Then** it ducks until the finger lifts (and stays ducked under a low bar until there is room, as before).
5. **Given** one thumb holds right, **When** the other thumb taps jump repeatedly, **Then** the character keeps moving right and each tap is a separate jump press.
6. **Given** the player holds right and also holds duck, **When** both are down, **Then** the character moves right at the ducking speed.
7. **Given** a button is held down, **When** the attempt ends and the course restarts, **Then** the held button still counts as held and a held jump does not cause a hidden jump.

---

### User Story 2 - Buttons that are easy to hit and easy to read (Priority: P2)

The buttons are large enough to hit reliably with a thumb, are clearly marked with an arrow or symbol, show when they are pressed, and are placed so they do not cover what the player needs to see. They look right on tall and wide phone screens and clear any notch or rounded corner.

**Why this priority**: The game is demanding, so unreliable or hidden buttons would make it feel unfair. This can be polished after the buttons work.

**Independent Test**: Show the buttons on several phone screen shapes and ask people to name each button's job without instruction and to hit each one ten times in a row.

**Acceptance Scenarios**:

1. **Given** any supported phone screen, **When** the buttons appear, **Then** each is at least 9 mm across on a typical phone and none overlaps another.
2. **Given** a button is pressed, **When** the finger is down, **Then** the button looks visibly different (for example brighter or larger) until it is released.
3. **Given** a screen with a notch or rounded corners, **When** the buttons appear, **Then** all of them are fully visible and fully touchable.
4. **Given** the character is anywhere in the course, **When** the player looks at the screen, **Then** the buttons sit at the bottom corners and do not cover the middle of the play area.
5. **Given** the buttons are semi-transparent, **When** an obstacle passes behind one, **Then** the player can still see it.

---

### User Story 3 - Right controls on the right device (Priority: P3)

On a touchscreen device the buttons appear automatically. On a computer with a keyboard and no touchscreen they stay hidden so they never get in the way. A developer can switch them on at will to test the layout on a computer.

**Why this priority**: It keeps the desktop development experience clean and makes testing possible without a phone.

**Independent Test**: Run the game on a computer (buttons hidden), then switch the testing option on (buttons shown and clickable with a mouse).

**Acceptance Scenarios**:

1. **Given** a device with a touchscreen, **When** the game starts, **Then** the buttons are shown without any setting.
2. **Given** a computer with no touchscreen, **When** the game starts, **Then** the buttons are hidden and the keyboard works as before.
3. **Given** the testing option is switched on, **When** the game starts on a computer, **Then** the buttons are shown and respond to mouse clicks the same way as touches.
4. **Given** a touchscreen device with a keyboard attached, **When** the player presses a key, **Then** the key works as well, and neither input method disables the other.

---

### Edge Cases

- **Finger slides between buttons:** moving a held finger from the left button to the right button releases left and presses right, with no gap that leaves the character stuck moving the old way.
- **Finger slides off a button:** the button is released as soon as the finger leaves it.
- **Left and right held together:** the character does not move (the same rule as the keyboard).
- **Lost touch:** if the game is interrupted (a phone call, a system gesture, switching apps, locking the screen), every button counts as released when the game returns. No input stays stuck.
- **A touch the system cancels:** treated as a release.
- **Three or more fingers, or a resting palm:** extra touches outside the buttons are ignored. They never press a button.
- **Two fingers on one button:** the button stays pressed until the last finger lifts.
- **Rapid jump taps:** each tap is one jump press; a held finger never repeats jumps.
- **A touch that starts on the screen background and slides onto a button:** the button is pressed when the finger enters it.
- **Screen turns:** the game is landscape only, so the buttons stay put.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The game MUST show four on-screen buttons while playing: left, right, jump and duck.
- **FR-002**: Each button MUST trigger exactly the same game action as its keyboard equivalent, using the same actions defined in `specs/001-player-movement-obstacles/contracts/input-actions.md`. Movement rules MUST NOT change.
- **FR-003**: Left, right and duck MUST count as held for as long as a finger is on them. Jump MUST count as a fresh press for every new touch and MUST NOT repeat while held.
- **FR-004**: The game MUST handle at least 3 simultaneous touches (for example one thumb on a direction while the other taps jump, then duck).
- **FR-005**: A finger that slides from one button to another MUST release the first and press the second.
- **FR-006**: A finger that leaves a button MUST release it at once.
- **FR-007**: When the game loses touch focus or is interrupted, every button MUST be released, so that no input is stuck when play resumes.
- **FR-008**: Touches that are not on a button MUST NOT trigger any action.
- **FR-009**: Left and right MUST be on the left side of the screen, and jump and duck on the right side, at the bottom corners.
- **FR-010**: Each button MUST be at least 9 mm across on a typical phone screen, and no two buttons may overlap.
- **FR-011**: Each button MUST show a clear symbol and MUST look different while pressed.
- **FR-012**: The buttons MUST be semi-transparent so that obstacles behind them stay visible.
- **FR-013**: The buttons MUST stay fully visible and touchable on screens of different shapes (from 16:9 to 20:9) and MUST stay clear of notches, rounded corners and system gesture areas.
- **FR-014**: The buttons MUST appear automatically on touchscreen devices and MUST stay hidden on devices without one.
- **FR-015**: There MUST be a way for a developer to force the buttons on for testing on a computer, with mouse clicks acting as touches.
- **FR-016**: Keyboard control MUST keep working at all times, including on a device that also has a touchscreen.
- **FR-017**: Nothing in this feature may depend on a specific phone platform. The same buttons and behaviour apply on any touchscreen device the game runs on.
- **FR-018**: Button size and position MUST be easy to find and change in one place, so the layout can be tuned without changing how the game works.

### Key Entities

- **Touch button**: one of the four on-screen controls. Has a game action it triggers, a symbol, a position, a size and a pressed/released state.
- **Touch point**: one finger on the screen. Has a current position and the button (if any) it is on.
- **Button layout**: where each button sits and how big it is for a given screen. Adapts to the screen shape and safe area.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In a test with at least 5 people who have not seen the game, at least 4 can name what each of the four buttons does within 30 seconds, with no instruction.
- **SC-002**: A button press shows up in the game within 100 ms (about 2 frames at 60 fps).
- **SC-003**: Across 50 deliberate interruptions (app switch, screen lock, incoming call or notification pull-down) while buttons are held, zero inputs are stuck when play resumes.
- **SC-004**: A tester can finish the course using only the on-screen buttons, and the median number of attempts for touch players is no more than 1.5 times the median for keyboard players on the same course.
- **SC-005**: On screens from 16:9 to 20:9, all four buttons are fully visible, touchable and non-overlapping in 100% of tested screen shapes.
- **SC-006**: In a test of 10 hits per button, at least 95% of presses land on the intended button for a first-time user.
- **SC-007**: On a computer without a touchscreen, the buttons are hidden in 100% of normal starts, and appear in 100% of starts with the testing option on.

## Assumptions

- **Controls only.** This feature adds buttons that trigger the existing actions. It does not change how the character moves, the course, or the difficulty.
- **Platform-neutral.** Phone testing for this feature happens on Android, which is the v1 target. Nothing here is Android-specific, so the controls work unchanged on any touchscreen platform the game is later built for. Whether iOS joins v1 is a separate scope decision (see the constitution).
- **Fixed layout.** The positions and sizes are chosen by the developer. Player-adjustable layouts, a settings screen and left-handed mirroring are out of scope for v1.
- **No extras.** Vibration feedback, sound on press and gamepad support are out of scope.
- **Landscape only.** The game stays in landscape, so there is no portrait layout.
- **Testing without a phone.** The testing option (FR-015) lets most checks run on a computer, but SC-001 to SC-006 still need a real phone.
- **Dependency:** the input actions and movement rules from feature 001 are in place.
