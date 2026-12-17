# Generates all Content assets for the phantom project inside the editor:
#   textures (from Content/Sprites/Source PNGs made by Tools/gen_sprites.py)
#   -> PaperSprites (one per frame) -> PaperFlipbooks,
#   -> Enhanced Input assets (IA_Move, IA_Jump, IMC_Default with
#      keyboard + gamepad bindings, left stick dead zone 0.2),
#   -> the L_Phantom map with a PlayerStart.
#
# Run:
#   Engine/Binaries/Linux/UnrealEditor-Cmd phantom.uproject \
#     -run=pythonscript -script=<repo>/Content/Python/gen_assets.py
#          -stdout -unattended -nopause -nosplash
import unreal


def ok(label, fn):
    try:
        result = fn()
        print(f"PYGEN: {label} -> {result}")
    except Exception as ex:
        print(f"PYGEN: {label} -> ERROR {ex}")
        raise


AT = unreal.AssetToolsHelpers.get_asset_tools()
EAL = unreal.EditorAssetLibrary

SHEET_DIR = str(unreal.Paths.project_dir()) + "Content/Sprites/Source/"


def import_texture(png_name, dest_name):
    task = unreal.AssetImportTask()
    task.filename = SHEET_DIR + png_name
    task.destination_path = "/Game/Sprites"
    task.destination_name = dest_name
    task.automated = True
    task.save = True
    task.replace_existing = True
    AT.import_asset_tasks([task])
    tex = unreal.load_asset(f"/Game/Sprites/{dest_name}")
    if not tex:
        raise RuntimeError(f"texture {dest_name} did not import")
    # pixel-art import settings. TC_MASKS forces srgb off in 5.8 (double-dark
    # render), so we keep TC_DEFAULT + srgb: colors stay true, edges stay
    # crisp via nearest filtering.
    tex.set_editor_property("compression_settings", unreal.TextureCompressionSettings.TC_DEFAULT)
    tex.set_editor_property("filter", unreal.TextureFilter.TF_NEAREST)
    tex.set_editor_property("mip_gen_settings", unreal.TextureMipGenSettings.TMGS_NO_MIPMAPS)
    tex.set_editor_property("srgb", True)
    tex.set_editor_property("never_stream", True)
    # The UI group forces sRGB rendering for sprite textures - the plain
    # World group lets stale baked-texture flags wash the colors out.
    tex.set_editor_property("lod_group", unreal.TextureGroup.TEXTUREGROUP_UI)
    if not tex.get_editor_property("srgb"):
        raise RuntimeError(f"texture {dest_name}: srgb did not stick")
    EAL.save_loaded_asset(tex)
    return tex


def make_sprite(name, texture, uv_x, uv_y, dim_w, dim_h,
               pivot=unreal.SpritePivotMode.BOTTOM_CENTER):
    path = f"/Game/Sprites/{name}"
    if EAL.does_asset_exist(path):
        EAL.delete_loaded_asset(unreal.load_asset(path))
    spr = AT.create_asset(name, "/Game/Sprites", unreal.PaperSprite, unreal.PaperSpriteFactory())
    spr.set_editor_property("source_texture", texture)
    spr.set_editor_property("source_uv", unreal.Vector2D(uv_x, uv_y))
    spr.set_editor_property("source_dimension", unreal.Vector2D(dim_w, dim_h))
    spr.set_editor_property("pivot_mode", pivot)
    spr.set_editor_property("pixels_per_unreal_unit", 1.0)
    EAL.save_loaded_asset(spr)
    return spr


def make_flipbook(name, sprites, fps):
    path = f"/Game/Flipbooks/{name}"
    if EAL.does_asset_exist(path):
        EAL.delete_loaded_asset(unreal.load_asset(path))
    fb = AT.create_asset(name, "/Game/Flipbooks", unreal.PaperFlipbook, unreal.PaperFlipbookFactory())
    frames = []
    for s in sprites:
        kf = unreal.PaperFlipbookKeyFrame()
        kf.set_editor_property("sprite", s)
        kf.set_editor_property("frame_run", 1)
        frames.append(kf)
    fb.set_editor_property("key_frames", frames)
    fb.set_editor_property("frames_per_second", fps)
    EAL.save_loaded_asset(fb)
    return fb


def key(name):
    k = unreal.Key()
    k.set_editor_property("key_name", name)
    return k


def mapping(action, key_name, modifiers=()):
    m = unreal.EnhancedActionKeyMapping()
    m.set_editor_property("action", action)
    m.set_editor_property("key", key(key_name))
    if modifiers:
        m.set_editor_property("modifiers", list(modifiers))
    return m


def owned_modifier(cls, **props):
    # Must live inside the IMC asset: a transient modifier is dropped on save.
    m = cls(outer=imc)
    for name, value in props.items():
        m.set_editor_property(name, value)
    return m


# ---- clean up probe leftovers -------------------------------------------
for junk in ("/Game/Input/IA_Probe", "/Game/Input/IA_Probe2", "/Game/Input/IMC_Probe",
             "/Game/Input/IMC_Probe2", "/Game/Sprites/SPR_Probe", "/Game/Flipbooks/FB_Probe"):
    if EAL.does_asset_exist(junk):
        EAL.delete_loaded_asset(unreal.load_asset(junk))
        print(f"PYGEN: removed probe {junk}")

# ---- textures ------------------------------------------------------------
textures = {
    "Idle": import_texture("T_Capy_Idle.png", "T_Capy_Idle"),
    "Run": import_texture("T_Capy_Run.png", "T_Capy_Run"),
    "Jump": import_texture("T_Capy_Jump.png", "T_Capy_Jump"),
    "Fall": import_texture("T_Capy_Fall.png", "T_Capy_Fall"),
    "Death": import_texture("T_Capy_Death.png", "T_Capy_Death"),
    "Guard": import_texture("T_Croco_Walk.png", "T_Croco_Walk"),
    "Mandarin": import_texture("T_Mandarin.png", "T_Mandarin"),
    "Tile": import_texture("T_Tile.png", "T_Tile"),
    "Background": import_texture("T_Background.png", "T_Background"),
}
ok("textures", lambda: f"{len(textures)} imported")

# ---- sprites -------------------------------------------------------------
FW, FH = 32, 48  # hero/guard frame size


def sheet_sprites(texture, count, name_fmt):
    return [make_sprite(name_fmt % i, texture, i * FW, 0, FW, FH) for i in range(count)]


idle = sheet_sprites(textures["Idle"], 2, "SPR_Capy_Idle_%d")
run = sheet_sprites(textures["Run"], 6, "SPR_Capy_Run_%d")
jump = [make_sprite("SPR_Capy_Jump_0", textures["Jump"], 0, 0, FW, FH)]
fall = [make_sprite("SPR_Capy_Fall_0", textures["Fall"], 0, 0, FW, FH)]
death = [make_sprite("SPR_Capy_Death_0", textures["Death"], 0, 0, FW, FH)]
guard = sheet_sprites(textures["Guard"], 4, "SPR_Croco_Walk_%d")
mandarin = [make_sprite("SPR_Mandarin", textures["Mandarin"], 0, 0, 16, 16)]
tile = [make_sprite("SPR_Tile", textures["Tile"], 0, 0, 64, 64)]
background = make_sprite("SPR_Background", textures["Background"], 0, 0, 2304, 432,
                         pivot=unreal.SpritePivotMode.CENTER_CENTER)
ok("sprites", lambda: f"idle={len(idle)} run={len(run)} jump={len(jump)} fall={len(fall)} "
                       f"death={len(death)} guard={len(guard)} mandarin={len(mandarin)} tile={len(tile)} "
                       f"background={1 if background else 0}")

# ---- flipbooks -----------------------------------------------------------
make_flipbook("FB_Capy_Idle", idle, fps=4)
make_flipbook("FB_Capy_Run", run, fps=10)
make_flipbook("FB_Capy_Jump", jump, fps=1)
make_flipbook("FB_Capy_Fall", fall, fps=1)
make_flipbook("FB_Capy_Death", death, fps=1)
make_flipbook("FB_Croco_Walk", guard, fps=8)
ok("flipbooks", lambda: "6 created")

# ---- input ---------------------------------------------------------------
def create_or_load(name, cls):
    # create_asset returns None when the asset already exists (unattended),
    # so regenerate runs must load instead of create.
    if EAL.does_asset_exist(f"/Game/Input/{name}"):
        return unreal.load_asset(f"/Game/Input/{name}")
    return AT.create_asset(name, "/Game/Input", cls, None)


ia_move = create_or_load("IA_Move", unreal.InputAction)
ia_move.set_editor_property("value_type", unreal.InputActionValueType.AXIS2D)
ia_jump = create_or_load("IA_Jump", unreal.InputAction)
ia_jump.set_editor_property("value_type", unreal.InputActionValueType.BOOLEAN)
ia_fastfall = create_or_load("IA_FastFall", unreal.InputAction)
ia_fastfall.set_editor_property("value_type", unreal.InputActionValueType.BOOLEAN)

imc = create_or_load("IMC_Default", unreal.InputMappingContext)
mappings = [
    mapping(ia_move, "D"),
    mapping(ia_move, "A", [owned_modifier(unreal.InputModifierNegate)]),
    mapping(ia_move, "Right"),
    mapping(ia_move, "Left", [owned_modifier(unreal.InputModifierNegate)]),
    # homework: gamepad left stick with 0.2 radial dead zone
    mapping(ia_move, "Gamepad_Left2D", [owned_modifier(
        unreal.InputModifierDeadZone, lower_threshold=0.2, upper_threshold=1.0,
        type=unreal.DeadZoneType.RADIAL)]),
    # homework: gamepad A button jumps; the space key FName is "SpaceBar"
    mapping(ia_jump, "SpaceBar"),
    mapping(ia_jump, "Gamepad_FaceButton_Bottom"),
    # full WASD: W also jumps, S pulls the shell down mid-air
    mapping(ia_jump, "W"),
    mapping(ia_jump, "Up"),
    mapping(ia_fastfall, "S"),
    mapping(ia_fastfall, "Down"),
]
# UE 5.7+: the runtime consumes DefaultKeyMappings; the legacy "mappings"
# array is deprecated and PostLoad never migrates it on fresh assets.
# Write BOTH so nothing reads stale data.
imc.set_editor_property("mappings", mappings)
mapping_data = imc.get_editor_property("default_key_mappings")
mapping_data.set_editor_property("mappings", mappings)
imc.set_editor_property("default_key_mappings", mapping_data)

EAL.save_loaded_asset(ia_move)
EAL.save_loaded_asset(ia_jump)
EAL.save_loaded_asset(ia_fastfall)
EAL.save_loaded_asset(imc)
back = imc.get_editor_property("default_key_mappings").get_editor_property("mappings")
ok("input", lambda: f"mappings={len(back)} move={unreal.InputActionValueType.AXIS2D == ia_move.get_editor_property('value_type')}")

# ---- map -----------------------------------------------------------------
map_path = "/Game/Maps/L_Phantom"
if EAL.does_asset_exist(map_path):
    unreal.EditorLevelLibrary.load_level(map_path)
else:
    unreal.EditorLevelLibrary.new_level(map_path)

actors = unreal.EditorLevelLibrary.get_all_level_actors()
player_starts = [a for a in actors if a.get_class().get_name() == "PlayerStart"]
if player_starts:
    # Spawn in the middle of screen one: the camera then fills the
    # whole view with level instead of a black void to the left.
    player_starts[0].set_actor_location(unreal.Vector(384, 0, 120), False, False)
else:
    unreal.get_editor_subsystem(unreal.EditorActorSubsystem).spawn_actor_from_class(
        unreal.PlayerStart, unreal.Vector(384, 0, 120), unreal.Rotator(0, 0, 0))

unreal.EditorLevelLibrary.save_current_level()
ok("map", lambda: f"level={unreal.EditorLevelLibrary.get_editor_world().get_path_name()}")

if EAL.does_asset_exist("/Game/Maps/L_Probe"):
    EAL.delete_loaded_asset(unreal.load_asset("/Game/Maps/L_Probe"))
    print("PYGEN: removed probe map L_Probe")

print("PYGEN: DONE")
