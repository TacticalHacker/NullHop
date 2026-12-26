# Null Hop

A small, original 2D platformer for Android and the web (including iPhone, as a Home Screen web
app). A hacker hops through a glitchy code world.
Built with [Godot 4.8](https://godotengine.org/) and GDScript, published under **Tactical Hacker**.

> **Status: playable pre-alpha, v0.1.0.** One obstacle course with run, jump, double jump and duck, on
> desktop and as a signed Android APK. Tested on a Samsung Galaxy S25 Ultra (Android 17) and in an
> Android 15 emulator. A web build for iPhone and other browsers exports, but has not yet been tried
> on a real iPhone. See [Play on Android](#play-on-android-sideload),
> [Play on iPhone](#play-on-iphone-web-app) and the [roadmap](#roadmap).

## Screenshots

<table>
  <tr>
    <td><img src="docs/screenshots/run.png" alt="The hacker runs across a floating island of stone cubes past an arrow sign and a cube tree, under a sunset sky" width="100%"></td>
    <td><img src="docs/screenshots/jump.png" alt="Jumping over a row of spikes" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><sub>Run across floating islands</sub></td>
    <td align="center"><sub>Jump (and double jump) over spikes and gaps</sub></td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/duck.png" alt="Ducking under a low magenta glitch block" width="100%"></td>
    <td><img src="docs/screenshots/goal.png" alt="Reaching the static-filled goal portal with confetti" width="100%"></td>
  </tr>
  <tr>
    <td align="center"><sub>Duck under low glitch blocks</sub></td>
    <td align="center"><sub>Reach the portal to finish the course</sub></td>
  </tr>
</table>

On a phone, the controls appear on screen:

<p align="center"><img src="docs/screenshots/android-touch.png" alt="Null Hop in landscape at phone resolution, with left, right, duck and jump buttons" width="80%"></p>

## Game

Version 1 is deliberately small:

- **Player:** run at a fixed speed, jump, double jump and duck, with on-screen touch buttons (left, right, jump, duck).
- **Obstacles:** spikes, gaps you can fall into, overhead hazards you duck under, moving platforms and one patrolling enemy.
- **Difficulty:** moderate. New players should expect to fail a few times before finishing a level.
- **Goal:** collect coins and reach the flag at the end of each level.
- **Size:** 3 short levels, a start screen and a level-complete screen.
- **Out of scope for v1:** a native iOS app (iPhone gets the web app instead), ads, in-app purchases,
  online leaderboards, save slots.

### Controls

| Action | Touch | Keyboard |
| ------ | ----- | -------- |
| Move   | Left / right buttons (bottom left) | Arrow keys or A / D |
| Jump, double jump | Jump button (bottom right); tap again in the air | Space, W or Up |
| Duck | Duck button (bottom right) | Down arrow or S |

Touch buttons and keyboard drive the same input actions, so both always work. The touch buttons show
automatically on phones and hide on computers; run with `-- --touch` (or `NULLHOP_TOUCH=1`) to show
them on a computer, where mouse clicks act as touches.

## Tech stack

| Area | Choice |
| ---- | ------ |
| Engine | Godot 4.8, standard (non-.NET) build |
| Language | GDScript, statically typed |
| Renderer | GL Compatibility, for the widest Android reach (WebGL 2 on the web) |
| Platforms | Android APK; web build, single-threaded, installable as a web app on iPhone and Android |
| Art | Original pixel art drawn in code, Glitch Dusk style (see [Credits](#credits)) |
| Tests | 124 rule tests in [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) syntax |
| CI/CD | GitHub Actions: web build on every PR, published to GitHub Pages from `main`; tests planned |
| Spec workflow | [Spec Kit](https://github.com/github/spec-kit) with Claude Code |

## Getting started

### Prerequisites

- [Godot 4.8](https://godotengine.org/download), standard build
- To build an Android APK: JDK 17, the Android SDK and Godot's export templates. See
  [Building the Android APK](#building-the-android-apk).
- To build the web version: Godot's export templates only. See
  [Building the web version](#building-the-web-version).

### Run

1. Clone the repo.
2. Open Godot, choose **Import**, and select `project.godot` in this folder.
3. The first open generates the git-ignored `.godot/` folder and imports assets. This takes a moment.
4. Press **F5** to run the course (`scenes/levels/test_course.tscn`). The editor view stays empty
   until you double-click a scene in the FileSystem panel; `scenes/levels/test_room.tscn` is an
   empty room for trying the controls.

Controls: arrows or A / D to move, Space or W to jump (press again in the air to double jump),
Down or S to duck.

## Play on Android (sideload)

The game ships as an APK you install directly, without the Play Store.

1. Download `NullHop-<version>.apk` on your Android phone (Android 7.0 or newer).
2. Open it. Android will ask you to allow installs from your browser or file manager
   (*Settings > Apps > Special access > Install unknown apps*). Allow it for that one app.
3. Tap **Install**, then open **Null Hop**. It asks for no permissions.
4. Play in landscape. To update, install the newer APK over the old one; your phone keeps it as
   long as it was signed with the same key.

Check the download is intact by comparing its SHA-256 with the `.sha256` file next to it.

## Building the Android APK

One-time setup on a Mac (Windows and Linux are the same idea):

1. **Godot 4.8** with its **export templates** (Editor > Manage Export Templates), or the Android
   templates copied into `~/Library/Application Support/Godot/export_templates/4.8.stable/`.
2. **JDK 17** (`brew install openjdk@17`).
3. **Android SDK** with `platform-tools`, `build-tools;36.1.0`, `platforms;android-36` and
   `cmdline-tools;latest` (the NDK is only needed for Gradle builds, which this project does not use).
4. **A signing key**, kept outside the repository:

   ```sh
   mkdir -p ~/.nullhop-signing && cd ~/.nullhop-signing
   keytool -genkeypair -keystore nullhop-release.keystore -alias nullhop -keyalg RSA \
     -keysize 2048 -validity 10000 -dname "CN=Tactical Hacker, O=Tactical Hacker"
   ```

   Then create `~/.nullhop-signing/keystore.env` containing `export` lines for
   `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and
   `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. **Back this folder up and never commit it.** Phones only
   accept an update signed with the same key as the installed app.

Then build:

```sh
GODOT=/path/to/Godot tools/build_android.sh
```

This imports the assets, exports a release APK, checks its signature and writes
`build/NullHop-<version>.apk` and a `.sha256` file. The version comes from `export_presets.cfg`
(`version/name` for people, `version/code` which must go up with every release).

## Play on iPhone (web app)

On iPhone the game runs in Safari as a web app you add to the Home Screen. It then opens full screen,
like an app, with the same touch buttons, and keeps working offline after the first load.

1. Open **https://tacticalhacker.github.io/NullHop/** in **Safari**.
2. Tap **Share**, then **Add to Home Screen**, then **Add**.
3. Open **Null Hop** from the Home Screen and turn the phone sideways. In portrait the game asks you
   to turn it.

The first load downloads about 10 MB. The touch buttons stay clear of the notch, the rounded corners
and the home bar. The same address works in Chrome on Android (menu > **Add to Home screen**) and in
desktop browsers, with the keyboard.

## Building the web version

```sh
GODOT=/path/to/Godot tools/build_web.sh           # writes build/web/
GODOT=/path/to/Godot tools/build_web.sh --serve   # and serves it at http://localhost:8060
```

This uses the **Web** export preset in `export_presets.cfg`:

- **Single-threaded** (`variant/thread_support=false`), so it needs no special server headers and runs
  on plain static hosting such as GitHub Pages, and in iPhone Safari.
- **Progressive web app** on: Godot writes the manifest, a service worker for offline play and the
  icons (`assets/icons/icon_144.png`, `icon_180.png` for the iPhone Home Screen, and `icon.png`).
- **Page shell** `web/shell.html`, based on Godot's default, adds what the iPhone needs: full screen
  from the Home Screen, the safe-area insets for the touch buttons, no zoom or text selection on long
  presses, and the "turn your phone sideways" notice.

Upload everything in `build/web/` to any static https host. Service workers and Add to Home Screen
need https; `localhost` is fine for trying it on a computer.

### Publishing to GitHub Pages

`.github/workflows/web.yml` builds the web version on every pull request, and on every push to `main`
also publishes it to **https://tacticalhacker.github.io/NullHop/**. It downloads Godot 4.8 and its
export templates from Godot's official release, checks them against the release's SHA-512 sums, and
caches them between runs.

One-time setup: in the repository's **Settings > Pages > Build and deployment**, set **Source** to
**GitHub Actions**. To publish without a new commit, run the workflow from the **Actions** tab.

## Testing

Rule tests live in `tests/rules/` and are written for [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4)
(v6.x). The addon is not vendored: install it from the Godot AssetLib tab into `addons/gdUnit4/` and enable
it under Project Settings > Plugins, then run the tests from the GdUnit4 panel. GdUnit4 support for
Godot 4.8 has not been confirmed.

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
│   └── sprites/             player, world tiles and sky art, generated by tools/
├── tests/               GdUnit4 tests
├── tools/               asset generators (e.g. make_player_sprite.py) and build scripts, hidden from Godot
├── web/                 page shell for the web build (iPhone web app)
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

- [x] **1. Setup.** Godot 4.8, JDK 17 and Android SDK installed; the game builds as an APK.
- [x] **2. Player movement.** `CharacterBody2D` with gravity, fixed-speed run, jump, double jump, duck and a short coyote-time grace jump. *(Spec: [`specs/001-player-movement-obstacles`](specs/001-player-movement-obstacles/spec.md).)*
- [x] **3. Level and camera.** A hand-tuned obstacle course on floating islands, built from data and checked by a validator, with a follow camera.
- [x] **4. Touch controls.** Left, right, jump and duck buttons mapped to the same input actions as the keyboard. *(Spec: [`specs/002-touch-controls`](specs/002-touch-controls/spec.md).)*
- [ ] **5. Hazards and enemy.** Spikes and gaps reset to the last checkpoint; moving platform; one patrolling enemy.
- [ ] **6. Coins, flag and screens.** Coin counter, end flag, start and level-complete screens, sound effects.
- [ ] **7. Three levels and polish.** Levels 2 and 3, coin particles, small screen shake.
- [ ] **8. First Play Store build.** Signed AAB uploaded to the internal testing track.
- [ ] **9. Automate it.** GdUnit4 on every pull request; tagged releases export a signed AAB to internal testing.

## Credits

- All art is original, by Tactical Hacker, drawn in code and regenerable (Python standard library only):
  - the hooded hacker: `tools/make_player_sprite.py`
  - the Glitch Dusk scenery (cube islands, sunset sky, blocky clouds, cube trees, sign, ruins,
    glitch-block bars and the static portal): `tools/make_scenery_art.py`
  - the spikes: `tools/make_world_art.py`
  - the app icon and the web app icons: `tools/make_icon.py`
- The web page shell `web/shell.html` is based on Godot's default web shell (MIT licence).

## Licence

Not yet chosen.
