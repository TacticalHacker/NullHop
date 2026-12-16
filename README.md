# Null Hop

A small, original 2D platformer for Android. A hacker hops through a glitchy code world.
Built with [Godot 4.8](https://godotengine.org/) and GDScript, published under **Tactical Hacker**.

> **Status: pre-alpha, milestone 2 (player movement) written but untested.** The movement rules,
> a placeholder course and the rule tests exist, but they have not yet been run in Godot. See
> [Testing](#testing) and the [roadmap](#roadmap).

## Game

Version 1 is deliberately small:

- **Player:** run at a fixed speed, jump, double jump and duck, with on-screen touch buttons (left, right, jump, duck).
- **Obstacles:** spikes, gaps you can fall into, overhead hazards you duck under, moving platforms and one patrolling enemy.
- **Difficulty:** moderate. New players should expect to fail a few times before finishing a level.
- **Goal:** collect coins and reach the flag at the end of each level.
- **Size:** 3 short levels, a start screen and a level-complete screen.
- **Out of scope for v1:** iOS, ads, in-app purchases, online leaderboards, save slots.

### Controls (planned)

| Action | Touch | Keyboard (desktop dev) |
| ------ | ----- | ---------------------- |
| Move   | Left / right buttons | Arrow keys or A / D |
| Jump, double jump | Jump button | Space |
| Duck | Duck button | Down arrow or S |

Touch buttons and keyboard map to the same input actions.

## Tech stack

| Area | Choice |
| ---- | ------ |
| Engine | Godot 4.8, standard (non-.NET) build |
| Language | GDScript, statically typed |
| Renderer | GL Compatibility, for the widest Android reach |
| Art | [Kenney Pixel Platformer](https://kenney.nl/assets/pixel-platformer) (CC0) |
| Tests | [GdUnit4](https://mikeschulze.github.io/gdUnit4/) (planned) |
| CI/CD | GitHub Actions (planned) |
| Spec workflow | [Spec Kit](https://github.com/github/spec-kit) with Claude Code |

## Getting started

### Prerequisites

- [Godot 4.8](https://godotengine.org/download), standard build
- To run on a phone: OpenJDK 17 and the Android SDK. Godot's export screen tells you if a part is
  missing or too old. See Godot's *Exporting for Android* docs.

### Run

1. Clone the repo.
2. Open Godot, choose **Import**, and select `project.godot` in this folder.
3. The first open generates the git-ignored `.godot/` folder and imports assets. This takes a moment.
4. Press **F5** to run the course (`scenes/levels/test_course.tscn`). The editor view stays empty
   until you double-click a scene in the FileSystem panel; `scenes/levels/test_room.tscn` is an
   empty room for trying the controls.

Controls: arrows or A / D to move, Space or W to jump (press again in the air to double jump),
Down or S to duck.

## Testing

Rule tests use [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) (v6.x) and live in
`tests/rules/`. The addon is not vendored yet: install it from the Godot AssetLib tab into
`addons/gdUnit4/` and enable it under Project Settings > Plugins, then run the tests from the
GdUnit4 panel. GdUnit4 support for Godot 4.8 has not been confirmed.

## Project structure

The Godot project root is the repository root, so `project.godot` and `export_presets.cfg` sit
together, as Godot requires.

```
.
├── project.godot
├── scenes/              one scene per thing
│   ├── player/
│   ├── enemy/
│   ├── coin/
│   ├── hazards/
│   ├── levels/
│   └── ui/
├── scripts/
│   ├── rules/           pure game rules, no scene-tree dependencies, unit-tested
│   ├── entities/        thin scene scripts: read input, call a rule, apply the result
│   ├── ui/
│   └── autoload/        minimal singletons, e.g. an event bus
├── assets/              sprites, audio, fonts (CC0 / permissive; note each source)
├── tests/               GdUnit4 tests
├── docs/                project docs (hidden from Godot via .gdignore)
├── specs/               Spec Kit feature specs (hidden from Godot via .gdignore)
├── .specify/            Spec Kit templates, scripts and the constitution
├── .claude/skills/      Spec Kit skills for Claude Code
└── CLAUDE.md            guidance for the coding agent
```

## Engineering approach

- **Rules in plain scripts.** Jump limits, coin counting, checkpoint resets and level-complete logic
  live in scene-independent classes, so they can be tested without running the game.
- **Signals, not coupling.** Parts announce events; owners decide what to do.
- **Tests for what breaks quietly.** GdUnit4 covers the rules above.
- **Red CI blocks the merge** once CI is added.
- **No secrets in Git.** Release keys and passwords live in GitHub secrets. `export_presets.cfg` is
  committed with no passwords in it.

The full set of principles is in the [constitution](.specify/memory/constitution.md).

## Spec-driven workflow

Features are specified with [Spec Kit](https://github.com/github/spec-kit) before they are built.
In Claude Code, run these from the repo root:

```
/speckit-specify     describe a feature and create its spec
/speckit-clarify     optional: resolve ambiguity before planning
/speckit-plan        technical plan
/speckit-tasks       actionable task list
/speckit-analyze     optional: cross-check spec, plan and tasks
/speckit-implement   build it
```

Specs are written to `specs/`.

## Roadmap

- [ ] **1. Setup.** Godot 4.8, JDK 17 and Android SDK installed; blank scene runs on a phone over USB. *(Repo scaffold done.)*
- [ ] **2. Player movement.** *(written, awaiting first run in Godot)* `CharacterBody2D` with gravity, fixed-speed run, jump, double jump, duck and a short coyote-time grace jump. *(Spec: [`specs/001-player-movement-obstacles`](specs/001-player-movement-obstacles/spec.md).)*
- [ ] **3. Level and camera.** `TileMapLayer` level with collision, and a follow camera.
- [ ] **4. Touch controls.** Left, right and jump buttons mapped to the same input actions as the keyboard.
- [ ] **5. Hazards and enemy.** Spikes and gaps reset to the last checkpoint; moving platform; one patrolling enemy.
- [ ] **6. Coins, flag and screens.** Coin counter, end flag, start and level-complete screens, sound effects.
- [ ] **7. Three levels and polish.** Levels 2 and 3, coin particles, small screen shake.
- [ ] **8. First Play Store build.** Signed AAB uploaded to the internal testing track.
- [ ] **9. Automate it.** GdUnit4 on every pull request; tagged releases export a signed AAB to internal testing.

## Credits

- Art: [Kenney](https://kenney.nl/) Pixel Platformer, CC0. Check the licence on each sound pack
  before using it.

## Licence

Not yet chosen.
