# Null Hop Constitution

## Core Principles

### I. Game Rules Live in Plain Scripts
Game rules (jump and double-jump limits, coin counting, checkpoint resets, level-complete logic)
MUST live in plain GDScript classes under `scripts/rules/` that do not depend on the scene tree.
Scene scripts under `scripts/entities/` and `scripts/ui/` stay thin: they read input, call a rule,
and apply the result. Rationale: rules that need no running game can be tested without playing it.

### II. One Scene per Thing
Each game object (player, enemy, coin, level, UI screen) is its own scene under `scenes/<thing>/`
with its script alongside the matching entry in `scripts/`. Scenes MUST be reusable on their own
and MUST NOT reach into sibling or parent nodes by path.

### III. Signals Over Coupling
Parts communicate through signals (Godot's built-in events), not direct references. A child
announces what happened; its owner decides what to do. Cross-scene events go through a small
event bus in `scripts/autoload/`, kept minimal.

### IV. Test the Rules (NON-NEGOTIABLE)
Every rule in `scripts/rules/` MUST have GdUnit4 tests in `tests/` covering the behaviour that can
break quietly: jump height and double-jump limits, coin counting, checkpoint resets, and
level-complete logic. A rule change without a test change needs a stated reason in the PR.
Tests are written to fail first, then made to pass.

### V. Red CI Blocks the Merge
Once CI exists, all tests run on every pull request and a failing run blocks the merge. No
bypassing with `[skip ci]` or by disabling a test; fix or delete the test with justification.

### VI. No Secrets in Git
The release keystore, its passwords and any Play service-account credentials MUST NEVER be
committed. They live in GitHub secrets only. `export_presets.cfg` is committed and MUST contain
no passwords. A leaked signing key cannot be revoked.

### VII. Small and Shippable
Version 1 scope is fixed: run, jump, double jump and duck with touch buttons; spikes, gaps,
overhead hazards, moving platforms and one patrolling enemy; coins and an end flag; 3 short
levels, a start screen and a
level-complete screen, playable on Android and as a web app (iPhone and other browsers). Out of
scope for v1: a native iOS app, ads, in-app purchases, online leaderboards, save slots. Scope
additions require amending this constitution first.

## Technical Constraints

- **Engine:** Godot 4.8, standard (non-.NET) build, GDScript only.
- **Renderer:** GL Compatibility, for the widest Android device reach.
- **Platform:** Android, landscape. Web (single-threaded build, installable as a progressive web
  app) for iPhone and other browsers, landscape. Desktop is a development target (keyboard) only.
- **Input:** one set of input actions drives both keyboard and on-screen touch buttons.
- **Assets:** original art, CC0, or art whose licence allows use in a commercial game (for example
  CraftPix freebies, which forbid redistributing the source files). Record the source and licence of
  every third-party asset in a `NOTICE.md` beside it, and check that the licence permits the
  repository's visibility before pushing it publicly.
- **Original work:** the character and world are original, not copied from an existing game.
- **Versioning:** semantic version tags for releases; the Android version code comes from the
  CI run number so every upload is accepted.

## Development Workflow

- Work is specified with Spec Kit: constitution, then `/speckit-specify`, `/speckit-plan`,
  `/speckit-tasks`, `/speckit-implement`. Specs live in `specs/`.
- Changes land through pull requests; `main` is always playable.
- Commit messages are short and imperative. Commit `.import` and `.uid` files together with the
  assets and scripts they belong to.
- Each milestone ends with something visibly working, per the README roadmap.

## Governance

This constitution supersedes other practices for this repository. Amendments are made by editing
this file, bumping the version below, and noting the reason in the PR that makes the change.
Every PR review checks compliance with these principles, and added complexity must be justified.
Runtime guidance for the coding agent is in `CLAUDE.md`.

**Version**: 1.3.0 | **Ratified**: 2026-12-16 | **Last Amended**: 2026-12-26
<!-- 1.3.0: web build added to v1 scope, so the game plays on iPhone as a web app; a native iOS app stays out. -->
<!-- 1.2.0: assets may use commercial-friendly licences such as CraftPix freebies, with a NOTICE.md. -->
<!-- 1.1.0: v1 scope extended with ducking and overhead hazards (feature 001). -->
<!-- 1.0.0: initial ratification. -->
<!-- Sync impact: README Game/Controls/Roadmap updated to match. -->

