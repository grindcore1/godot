# phantom

A capybara bath gone completely feral: a Paper2D platformer where a loaf-shaped hero collects mandarins while a crocodile patrols the hot tiles. Built with Unreal Engine 5 + C++ for day 3 of the game dev practice. (The generated sunset panorama was pulled for now — see Known issues.)

**Version: 0.1.1** · Unreal Engine 5.8.2 · C++ · Linux

> The water is hot. The mandarins are glowing. The crocodile does not chase — it just happens to be everywhere.

## Controls

Full WASD — every key does something:

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Waddle left / right | `A` / `D` or `←` / `→` | Left stick (radial dead zone **0.2**) |
| Jump | `W`, `↑` or `Space` | Face button bottom (`A` on Xbox) |
| Fast fall | hold `S` or `↓` mid-air | pull the stick down |

## The bath

One level, three screens, each one OrthoWidth (768 cm) wide:

1. **The shallow end** — the slab your loaf was assembled on. A mandarin glows ahead.
2. **The croco room** — a crocodile patrols the strip; a floating slab holds the second mandarin.
3. **The deep end** — the last mandarin before the edge of the bath.

Mechanics:

- **Mood**: the capybara flips between `Chill` (warm tint) and `Panic` (violet tint). Picking a mandarin restores the chill; croco contact ruins it. There is no HUD yet — the tint *is* the readout.
- **Coyote time**: 0.12 s after walking off a slab you can still jump.
- **Crocodile**: contact damage 12, cooldown 0.8 s, patrol 280 cm.
- **Mandarins**: +1 each, they bob in place and dissolve on pickup. They have dimple dots. This is important.

## How it is built

No Blueprints — everything lives in C++ (`Source/phantom/`):

- `CapyHero` — `ACharacter` with a `UPaperFlipbookComponent`, an orthographic side camera (`OrthoWidth = 768`), Enhanced Input (context added in `BeginPlay` *and* `PossessedBy`), coyote time, and the mood tint. Asset defaults are wired through `ConstructorHelpers`.
- `PhantomHealthComponent` — `MaxHealth`, `ApplyDamage`, `OnHealthChanged` / `OnDied` delegates (HUD lands on day 4).
- `MandarinPickup` — `USphereComponent` pickup zone + sprite, bobbing via sine in `Tick`.
- `CrocoGuard` — patrol between spawn and `PatrolDistance`, `bRunPhysicsWithNoController` so movement ticks without an AI controller.
- `PhantomBlock` — 64×64 cm collision slab + sprite; stretched by scale to make floors and platforms.
- `PhantomGameMode` — assembles the whole three-screen level in `BeginPlay` via `SpawnActor` (5 slabs, 2 floating slabs, 3 mandarins, 1 crocodile).

Assets are generated, not hand-placed:

- `Tools/gen_sprites.py` — PIL script that draws the pixel-art sheets (capybara, crocodile, mandarin, hot tile).
- `Content/Python/gen_assets.py` — editor-python script that imports the sheets as pixel-perfect textures (`TC_MASKS`, nearest filter, no mips), cuts them into `SPR_*` sprites (bottom-center pivots, `PixelsPerUnrealUnit = 1`), builds `FB_*` flipbooks, creates `IA_Move` (Axis2D) / `IA_Jump` / `IA_FastFall` (Digital) / `IMC_Default` with keyboard **and gamepad** bindings, and saves the `L_Phantom` map.

### Key numbers

| Setting | Value |
| --- | --- |
| OrthoWidth | 768 cm |
| Pixels per unit (PPU) | 1 |
| Hero sprite frame | 32×48 px, capsule 22×48 |
| Max walk speed / jump | 360 / 660 |
| Coyote time | 0.12 s |
| Gravity scale (base / fast fall) | 1.6 / 3.0 |
| Gamepad stick dead zone | 0.2 |

## Running

Requires an Unreal Engine 5.8 editor build.

```sh
# build the editor target
Engine/Build/BatchFiles/Linux/Build.sh phantomEditor Linux Development \
  -project="$PWD/phantom.uproject"

# play
Engine/Binaries/Linux/UnrealEditor "$PWD/phantom.uproject" -game -windowed
```

### One pitfall worth remembering

A blank hand-rolled project gets a plain `UInputComponent` for the pawn, so every Enhanced Input `BindAction` silently never attaches and the hero ignores the keyboard. The fix is two lines in `Config/DefaultInput.ini`:

```ini
DefaultPlayerInputClass=/Script/EnhancedInput.EnhancedPlayerInput
DefaultInputComponentClass=/Script/EnhancedInput.EnhancedInputComponent
```

Template projects ship with this file; ours is explicit so the bug cannot come back.

### Known issues

- The generated sunset panorama (`SPR_Background`, the generator can still build it) was removed from the level: translucent sprites mis-sort under the ortho camera and the panorama ended up over the play field. Re-add it from `PhantomGameMode` once you tame the sort order (`SetTranslucentSortPriority`).
- UE's cinematic tonemap lifts the palette; `showflag.Tonemapper 0` at launch (`-ExecCmds`) shows true colors.

Keyboard control works end to end (run, jump, fast fall, pickups, croco damage).

### Deviations from the practice guide

The day-3 guide assumes Windows 10/11 + Visual Studio 2022. This project was built on Arch Linux:

- **Compiler**: clang 20.1.8 (UE AutoSDK Linux toolchain) instead of MSVC/VS 2022.
- **Texture compression**: `TC_MASKS` (lossless) instead of `UserInterface2D`, which is not exposed to editor-python in 5.8 — same pixel-crisp result with nearest filtering and no mipmaps.

## Versions

Format: `MAJOR.MINOR.PATCH` ([SemVer](https://semver.org/)), `0.x.y` while the project is in development.

- **Source of truth** is `ProjectVersion` in `Config/DefaultGame.ini`.
- Every release is tagged `vX.Y.Z` in git and recorded in `CHANGELOG.md`.
