# Capybara Creek — Godot port of practice Days 3–4

A single 2D platformer project covering the practical outcomes of the supplied Unreal Day 3 and Day 4 assignments. Unreal-only editor steps, UCLASS macros, UMG and Niagara are represented by their native Godot counterparts rather than simulated Unreal files.

## Run

Open this folder (`project.godot`) in **Godot 4.4.1** (or Godot 4.3+) and press **F6/F5**. No plugins or C++ toolchain are required.

## Controls

- **A/D** or **Left/Right**: move
- **Space**, **W**, **Up**, or gamepad **A**: jump
- **J** or gamepad **X**: bonk nearby patrol capybaras
- **Esc** or gamepad **Start**: pause/resume
- **R**: restart after winning or running out of health
- **F3**: show/hide live FPS, process/physics frame time and node count
- Left stick: movement (InputMap deadzone **0.20**)

## What is implemented

- Three-screen orthographic level, realistic sourced Paraguay river background, platforms, five patrol enemies and nine photo-textured hazelnuts.
- Player state changes (`idle`, `run`, `jump`, `fall`, `attack`, `death`), direction flip, buffered jump, **0.12 s coyote time**, and a reusable health component.
- HUD with anchored health bar, score, responsive controls hint, pause and restart. Health changes and death are signalled to the HUD; the HUD does not poll health in `_process`.
- Attack → enemy health → hit particles/audio → enemy defeat; damage → invulnerability flash/knockback → HUD → death/restart. Hit feedback includes a brief hit-stop and camera shake.
- One-shot self-cleaning particle bursts, 2D audio attenuation, and audio players freed after playback.
- Runtime-configured keyboard/gamepad actions in `Scripts/input_setup.gd`.
- Export preset: **Linux/X11 Shipping** (`export_presets.cfg`). In Godot, install export templates, select that preset and export. Verify the exported executable from `build/linux/` outside the editor.
- The source photograph has mipmaps disabled and nearest sampling, matching the assignment's 2D texture setup.

## Unreal-to-Godot mapping

| Assignment concept | Godot implementation |
|---|---|
| Paper2D Sprite / Flipbook | `Sprite2D` using the sourced capybara photograph, plus named state/pose animation in `player.gd` |
| Orthographic camera | `Camera2D`, 1280×720 viewport and three-screen camera limits |
| `UObject` / Actor / component | `Node` / `CharacterBody2D` / reusable `HealthComponent` node |
| `UPROPERTY` / `UFUNCTION` / Blueprint exposure | exported script properties, public methods and Godot signals |
| Enhanced Input / IA / IMC / dead zone | named `InputMap` actions; keyboard, gamepad axis and button events; 0.20 deadzone |
| UMG / `BindWidget` / delegates | responsive `CanvasLayer` HUD and strongly wired Godot signals |
| Niagara / auto-destroy | one-shot `GPUParticles2D`, freed on completion |
| Sound Cue / attenuation | external Kenney sound streams and `AudioStreamPlayer2D` with distance attenuation |
| Shipping / Cook / Package | Linux/X11 export preset |

Godot does not have Unreal's UHT, Blueprint reflection, Paper2D flipbook assets, UMG, Niagara, or `SpawnActor`/`NewObject` distinction. Scenes/resources, typed GDScript, signals, node instantiation and the export pipeline are used in their place.

In the memory/reflection part of the exercise, a Godot `PackedScene.instantiate()` creates world actors (player, patrol, pickup), `new()` creates data/resources such as collision shapes and particle materials, and scene children such as `HealthComponent` are owned/released with their parent. Exported variables are Inspector-editable; signals replace Blueprint-assignable delegates. The capybara photo is a single sourced still image, so state changes are expressed with flip, squash and bob rather than pretending it is a downloaded multi-frame sprite sheet.

## Profiling / hand-in notes

- Press **F3** for live FPS, process/physics frame time and node count; use **Debugger → Profiler/Monitors** for deeper inspection. The scene uses a fixed 1280×720 logical viewport and a three-screen world (`3072` units), so compare frame time at start, in the middle, and while all five enemies are active.
- Current expectations on a desktop GPU: 60 FPS target, frame budget **16.67 ms**. Record actual process/physics frame time on the machine used for the demo; values depend on hardware and should not be fabricated.
- Main scene: `Scenes/Main.tscn`. Separate player, enemy and pickup scenes are in `Scenes/`.
- The level is built from collision-backed static platforms and includes three screen markers. Nine nuts support a complete win/restart loop.
- Suggested 5–7 minute demo: controls and coyote jump; collect nuts and show HUD; bonk patrols and show effects/sound; pause/resume; export and run outside the editor.

## External asset credits and license

See [`Assets/CREDITS.md`](Assets/CREDITS.md). The capybara, background and hazelnut photos are CC BY-SA 4.0 and require attribution/share-alike; Kenney audio is CC0. Source images are unmodified; crop/keying happens at runtime.
