# Changelog

All notable changes to this project will be documented in this file. The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/).

## [0.1.1] - 2026-12-17

### Fixed

- Enhanced Input never attached: a blank hand-rolled project hands the pawn a plain `UInputComponent`, so every `BindAction` was silently skipped and the capybara ignored the keyboard. `Config/DefaultInput.ini` now pins `DefaultPlayerInputClass` / `DefaultInputComponentClass` to the Enhanced classes (template projects ship this file; ours is explicit).

### Added

- Full WASD: `W` and `↑` also jump; holding `S` or `↓` mid-air triples the gravity scale (fast fall).
- Animation state machine logs each state change (`[phantom] state: …`), gravity switches log their scale.

### Known issues

- Live keyboard control is not confirmed yet: raw keys reach the controller and the context registers, but `IA_Move` has not been observed triggering in a windowed session.

## [0.1.0] - 2026-12-17

### Added

- C++ project skeleton: `phantom.uproject`, `Source/phantom` module (Paper2D + EnhancedInput), Linux editor target.
- `CapyHero`: `ACharacter` with `UPaperFlipbookComponent`, orthographic side camera (`OrthoWidth = 768`, PPU 1), plane-constrained movement, sprite mirroring, Idle/Run/Jump/Fall/Death animation states picked in `Tick`.
- Enhanced Input: `IA_Move` (Axis2D), `IA_Jump` and `IA_FastFall` (Digital) wired through `IMC_Default`; context added in both `BeginPlay` and `PossessedBy`; bindings through `BindAction`. Gamepad: left stick with a 0.2 radial dead zone, face button bottom for jump.
- Coyote time (0.12 s): jump stays legal shortly after leaving a slab.
- Capybara mood: `ECapyMood` (`Chill`/`Panic`) tints the sprite; mandarins restore the chill, damage and death drain it.
- `PhantomHealthComponent` with `OnHealthChanged`/`OnDied` delegates (a HUD arrives on day 4).
- `MandarinPickup`: bobbing sprite + sphere overlap, `+1` mandarin, destroyed on pickup.
- `CrocoGuard` enemy: X-axis patrol (no AI controller, `bRunPhysicsWithNoController`), contact damage 12 with a 0.8 s cooldown.
- `PhantomBlock`: 64×64 cm collision slab with a sprite, stretched into floors and platforms.
- `PhantomGameMode`: assembles a three-screen level (shallow end / croco room / deep end) in `BeginPlay` via `SpawnActor` — 5 slabs, 2 floating slabs, 3 mandarins, 1 patrolling crocodile.
- Generated assets: pixel-art sheets via `Tools/gen_sprites.py`; textures, `SPR_*` sprites, `FB_*` flipbooks, input assets and the `L_Phantom` map via `Content/Python/gen_assets.py` (editor python).
