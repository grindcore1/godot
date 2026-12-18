extends Node2D

const WORLD_WIDTH := 3072.0
const FLOOR_Y := 625.0
const PLAYER_SCENE := preload("res://Scenes/Player.tscn")
const ENEMY_SCENE := preload("res://Scenes/Enemy.tscn")
const PICKUP_SCENE := preload("res://Scenes/Pickup.tscn")
const HUD_SCENE := preload("res://Scenes/HUD.tscn")
const BACKGROUND_TEXTURE := preload("res://Assets/pantanal_background.jpg")
const HIT_SOUND := preload("res://Assets/pep_sound_2.ogg")
const WIN_SOUND := preload("res://Assets/power_up_1.ogg")
const PICKUP_SOUND := preload("res://Assets/handle_coins.ogg")

var player: CapybaraPlayer
var hud: GameHUD
var score := 0
var defeated_enemies := 0
var total_pickups := 9
var game_paused := false
var ended := false
var camera: Camera2D
var _shake_time := 0.0
var _base_camera_offset := Vector2.ZERO
var _stats_timer := 0.0
var _show_stats := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_level()
	_spawn_player()
	_spawn_entities()
	_spawn_hud()

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("pause_game") and not ended:
		_toggle_pause()
	if Input.is_action_just_pressed("restart_game") and ended:
		_restart_game()
	if Input.is_action_just_pressed("debug_stats"):
		_show_stats = not _show_stats
		hud.set_stats_visible(_show_stats)
	if _show_stats:
		_stats_timer -= delta
		if _stats_timer <= 0.0:
			_stats_timer = 0.25
			hud.update_stats(Engine.get_frames_per_second(),
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	if _shake_time > 0.0 and camera:
		_shake_time -= delta
		camera.offset = _base_camera_offset + Vector2(randf_range(-6, 6), randf_range(-5, 5))
	elif camera:
		camera.offset = _base_camera_offset

func _build_level() -> void:
	var background := Sprite2D.new()
	background.texture = BACKGROUND_TEXTURE
	background.position = Vector2(WORLD_WIDTH * 0.5, 360.0)
	background.scale = Vector2(
		WORLD_WIDTH / float(BACKGROUND_TEXTURE.get_width()),
		720.0 / float(BACKGROUND_TEXTURE.get_height())
	)
	background.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	background.modulate = Color(0.78, 0.82, 0.78, 1.0)
	add_child(background)
	var ground_segments := [
		Rect2(0, FLOOR_Y, 850, 220), Rect2(930, FLOOR_Y, 700, 220),
		Rect2(1690, FLOOR_Y, 760, 220), Rect2(2510, FLOOR_Y, 562, 220),
	]
	for area in ground_segments:
		_add_platform(area, Color("#8c684e"))
	for area in [
		Rect2(280, 500, 210, 26), Rect2(600, 420, 190, 26),
		Rect2(1040, 505, 220, 26), Rect2(1330, 420, 180, 26),
		Rect2(1760, 500, 240, 26), Rect2(2070, 412, 190, 26),
		Rect2(2570, 505, 220, 26),
	]:
		_add_platform(area, Color("#a87d59"))
	for x in [870.0, 1660.0, 2480.0]:
		_add_platform(Rect2(x, 555, 60, 70), Color("#8c684e"))

func _add_platform(area: Rect2, tint: Color) -> void:
	var body := StaticBody2D.new()
	body.position = area.position + area.size * 0.5
	body.collision_layer = 1
	body.collision_mask = 1
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = area.size
	shape.shape = rectangle
	body.add_child(shape)
	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([
		Vector2(-area.size.x * 0.5, -area.size.y * 0.5),
		Vector2(area.size.x * 0.5, -area.size.y * 0.5),
		Vector2(area.size.x * 0.5, area.size.y * 0.5),
		Vector2(-area.size.x * 0.5, area.size.y * 0.5),
	])
	visual.color = tint
	body.add_child(visual)
	var cap := Polygon2D.new()
	cap.polygon = PackedVector2Array([
		Vector2(-area.size.x * 0.5, -area.size.y * 0.5),
		Vector2(area.size.x * 0.5, -area.size.y * 0.5),
		Vector2(area.size.x * 0.5, -area.size.y * 0.5 + 9),
		Vector2(-area.size.x * 0.5, -area.size.y * 0.5 + 9),
	])
	cap.color = Color("#91bd78")
	body.add_child(cap)
	add_child(body)

func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(120, FLOOR_Y - 4)
	player.attack_requested.connect(_on_attack_requested)
	player.health_updated.connect(_on_player_health)
	player.player_died.connect(_on_player_died)
	add_child(player)
	camera = player.get_node("Camera2D")
	camera.limit_right = int(WORLD_WIDTH)

func _spawn_entities() -> void:
	var pickup_positions := [
		Vector2(370, 455), Vector2(680, 375), Vector2(1110, 460),
		Vector2(1410, 375), Vector2(1835, 455), Vector2(2150, 367),
		Vector2(2600, 460), Vector2(2750, 555), Vector2(2920, 555),
	]
	for pos in pickup_positions:
		var pickup: SnackPickup = PICKUP_SCENE.instantiate()
		pickup.position = pos
		pickup.collected.connect(_on_pickup_collected)
		add_child(pickup)

	var enemy_positions := [Vector2(560, FLOOR_Y - 4), Vector2(1190, FLOOR_Y - 4),
		Vector2(1880, FLOOR_Y - 4), Vector2(2210, FLOOR_Y - 4), Vector2(2730, FLOOR_Y - 4)]
	for pos in enemy_positions:
		var enemy: PatrolEnemy = ENEMY_SCENE.instantiate()
		enemy.position = pos
		enemy.left_limit = pos.x - 110
		enemy.right_limit = pos.x + 110
		enemy.defeated.connect(_on_enemy_defeated)
		add_child(enemy)

func _spawn_hud() -> void:
	hud = HUD_SCENE.instantiate() as GameHUD
	hud.pause_pressed.connect(_toggle_pause)
	hud.restart_pressed.connect(_restart_game)
	add_child(hud)
	hud.set_score(score, total_pickups, defeated_enemies)
	hud.set_health(player.health.current_health, player.health.max_health)

func _on_attack_requested(hit_position: Vector2, _facing: int) -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and enemy.global_position.distance_to(hit_position) < 112.0:
			enemy.hit()
			_spawn_hit_effect(enemy.global_position)
			_play_sound(HIT_SOUND, enemy.global_position)
			_shake_camera(0.18)
			Engine.time_scale = 0.14
			await get_tree().create_timer(0.045, true, false, true).timeout
			Engine.time_scale = 1.0

func _on_enemy_defeated(_world_position: Vector2) -> void:
	defeated_enemies += 1
	if hud:
		hud.set_score(score, total_pickups, defeated_enemies)

func _on_pickup_collected(value: int) -> void:
	score += value
	if hud:
		hud.set_score(score, total_pickups, defeated_enemies)
	_play_sound(PICKUP_SOUND, player.global_position)
	if score >= total_pickups:
		ended = true
		get_tree().paused = true
		_play_sound(WIN_SOUND, player.global_position)
		hud.show_status("ПОБЕДА! Все орешки собраны", true)

func _on_player_health(current: int, maximum: int) -> void:
	if hud:
		hud.set_health(current, maximum)

func _on_player_died() -> void:
	ended = true
	game_paused = false
	get_tree().paused = true
	if hud:
		hud.show_status("Капибара устала. Попробуй ещё раз!", true)

func _toggle_pause() -> void:
	if ended:
		return
	game_paused = not game_paused
	get_tree().paused = game_paused
	if game_paused:
		hud.show_status("ПАУЗА  •  ESC / START")
	else:
		hud.hide_status()

func _restart_game() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()

func _spawn_hit_effect(at: Vector2) -> void:
	var particles := GPUParticles2D.new()
	particles.position = at
	particles.amount = 18
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.lifetime = 0.42
	var material := ParticleProcessMaterial.new()
	material.direction = Vector3(0, -1, 0)
	material.spread = 180.0
	material.initial_velocity_min = 90.0
	material.initial_velocity_max = 210.0
	material.gravity = Vector3(0, 360, 0)
	material.scale_min = 2.0
	material.scale_max = 5.0
	material.color = Color("#ffcf66")
	particles.process_material = material
	particles.finished.connect(particles.queue_free)
	add_child(particles)
	particles.emitting = true

func _play_sound(stream: AudioStream, at: Vector2) -> void:
	var sound := AudioStreamPlayer2D.new()
	sound.stream = stream
	sound.position = at
	sound.max_distance = 1100.0
	sound.attenuation = 1.0
	sound.process_mode = Node.PROCESS_MODE_ALWAYS
	sound.finished.connect(sound.queue_free)
	add_child(sound)
	sound.play()

func _shake_camera(duration: float) -> void:
	_shake_time = duration
	_base_camera_offset = camera.offset
