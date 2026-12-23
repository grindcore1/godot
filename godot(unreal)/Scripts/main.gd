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
const SERVER_PORT := 24560
const MAX_REMOTE_CLIENTS := 2
const NET_CULL_DISTANCE_SQUARED := 900.0 * 900.0

var player: CapybaraPlayer
var hud: GameHUD
@onready var players_root: Node2D = $Players
@onready var world_actors: Node2D = $WorldActors
@onready var player_spawner: MultiplayerSpawner = $PlayerSpawner
@onready var world_spawner: MultiplayerSpawner = $WorldSpawner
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
var _network_session := false
var _relevancy_timer := 0.0
var _network_test_item := false
var _relevancy_state := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_configure_spawners()
	_connect_network_signals()
	_build_level()
	_spawn_player()
	_spawn_entities()
	_spawn_hud()
	_handle_network_command_line()

func _configure_spawners() -> void:
	player_spawner.spawn_path = NodePath("../Players")
	player_spawner.spawn_function = _make_network_player
	player_spawner.spawned.connect(_on_player_spawned)
	world_spawner.spawn_path = NodePath("../WorldActors")
	world_spawner.spawn_function = _make_network_world_actor
	world_spawner.spawned.connect(_on_world_actor_spawned)

func _connect_network_signals() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func _handle_network_command_line() -> void:
	var args := OS.get_cmdline_user_args()
	_network_test_item = "--net-test-use-item" in args
	if _network_test_item:
		print("NET-TEST arguments: ", args)
	if "--host" in args:
		call_deferred("_start_host")
		return
	for arg in args:
		if arg.begins_with("--join="):
			call_deferred("_join_server", arg.trim_prefix("--join="))
			return

func _start_host() -> void:
	if _network_session:
		return
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(SERVER_PORT, MAX_REMOTE_CLIENTS)
	if error != OK:
		print("Network host failed: ", error_string(error))
		hud.set_network_status("Не удалось создать сервер: %s" % error_string(error))
		return
	multiplayer.multiplayer_peer = peer
	_network_session = true
	print("Network host listening on UDP ", SERVER_PORT)
	_clear_offline_world()
	player_spawner.spawn({"peer_id": 1, "position": Vector2(120, FLOOR_Y - 4)})
	_spawn_network_level()
	hud.set_network_status("Сервер запущен :%d (до 2 клиентов)" % SERVER_PORT)

func _join_server(address: String) -> void:
	if _network_session:
		return
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address if not address.is_empty() else "127.0.0.1", SERVER_PORT)
	if error != OK:
		print("Network client failed to start: ", error_string(error))
		hud.set_network_status("Не удалось подключиться: %s" % error_string(error))
		return
	multiplayer.multiplayer_peer = peer
	_network_session = true
	_clear_offline_world()
	hud.set_network_status("Подключаюсь к %s:%d…" % [address, SERVER_PORT])

func _clear_offline_world() -> void:
	for actor in players_root.get_children():
		actor.free()
	for actor in world_actors.get_children():
		actor.free()
	player = null
	camera = null
	score = 0
	defeated_enemies = 0
	ended = false

func _make_network_player(data: Variant) -> Node:
	var peer_id := int(data.get("peer_id", 1))
	var node := PLAYER_SCENE.instantiate() as CapybaraPlayer
	node.name = "Player_%d" % peer_id
	node.position = data.get("position", Vector2(120, FLOOR_Y - 4))
	var initial_health := 3 if peer_id != 1 and "--net-test-use-item" in OS.get_cmdline_user_args() else -1
	node.configure_network(peer_id, initial_health)
	return node

func _make_network_world_actor(data: Variant) -> Node:
	var node: Node2D
	match String(data.get("kind", "")):
		"pickup":
			var pickup := PICKUP_SCENE.instantiate() as SnackPickup
			pickup.name = String(data.get("name", "Nut"))
			pickup.configure_network()
			node = pickup
		"enemy":
			var enemy := ENEMY_SCENE.instantiate() as PatrolEnemy
			enemy.name = String(data.get("name", "Patrol"))
			enemy.left_limit = float(data.get("left_limit", 0.0))
			enemy.right_limit = float(data.get("right_limit", 0.0))
			enemy.configure_network()
			node = enemy
		_:
			return Node2D.new()
	node.position = data.get("position", Vector2.ZERO)
	node.set_multiplayer_authority(1, true)
	return node

func _spawn_network_level() -> void:
	var pickup_positions := [
		Vector2(370, 455), Vector2(680, 375), Vector2(1110, 460),
		Vector2(1410, 375), Vector2(1835, 455), Vector2(2150, 367),
		Vector2(2600, 460), Vector2(2750, 555), Vector2(2920, 555),
	]
	for index in range(pickup_positions.size()):
		world_spawner.spawn({
			"kind": "pickup",
			"name": "Nut_%02d" % index,
			"position": pickup_positions[index],
		})
	var enemy_positions := [
		Vector2(560, FLOOR_Y - 4), Vector2(1190, FLOOR_Y - 4),
		Vector2(1880, FLOOR_Y - 4), Vector2(2210, FLOOR_Y - 4),
		Vector2(2730, FLOOR_Y - 4),
	]
	for index in range(enemy_positions.size()):
		var pos: Vector2 = enemy_positions[index]
		world_spawner.spawn({
			"kind": "enemy",
			"name": "Patrol_%02d" % index,
			"position": pos,
			"left_limit": pos.x - 110.0,
			"right_limit": pos.x + 110.0,
		})

func _on_player_spawned(node: Node) -> void:
	if node is CapybaraPlayer:
		if _network_test_item:
			print("NET-TEST player spawned name=%s authority=%d local=%s" % [
				node.name, node.get_multiplayer_authority(), node.is_multiplayer_authority()
			])
		_connect_player_signals(node)

func _on_world_actor_spawned(node: Node) -> void:
	_connect_world_actor_signals(node)

func _on_peer_connected(peer_id: int) -> void:
	print("Network peer connected: ", peer_id)
	if not _network_session or not multiplayer.is_server():
		return
	var spawn_x := 120.0 + float(players_root.get_child_count()) * 75.0
	if "--net-test-far" in OS.get_cmdline_user_args():
		spawn_x = 2200.0
	player_spawner.spawn({
		"peer_id": peer_id,
		"position": Vector2(spawn_x, FLOOR_Y - 4),
	})
	hud.set_network_status("Клиент %d подключился" % peer_id)

func _on_peer_disconnected(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	var departed := players_root.get_node_or_null("Player_%d" % peer_id)
	if departed:
		departed.queue_free()
	hud.set_network_status("Клиент %d отключился" % peer_id)

func _on_connected_to_server() -> void:
	print("Network connected to server; my peer id is ", multiplayer.get_unique_id())
	hud.set_network_status("Подключено к серверу. H — использовать лечебный предмет.")
	if _network_test_item:
		call_deferred("_run_network_item_smoke_test")

func _run_network_item_smoke_test() -> void:
	await get_tree().create_timer(1.0).timeout
	print("NET-TEST client ready for item RPC; local player=", player)
	if player:
		player.ServerUseItem.rpc_id(1, &"heal")

func _on_connection_failed() -> void:
	print("Network connection failed")
	hud.set_network_status("Подключение не удалось; перезапусти сцену для одиночной игры.")

func _on_server_disconnected() -> void:
	print("Network server disconnected")
	hud.set_network_status("Сервер отключён; перезапусти сцену.")

func _update_network_relevancy() -> void:
	var peer_ids: Array[int] = [1]
	for peer_id in multiplayer.get_peers():
		peer_ids.append(peer_id)
	for target in players_root.get_children():
		if not target is CapybaraPlayer:
			continue
		for observer_id in peer_ids:
			var observer := players_root.get_node_or_null("Player_%d" % observer_id) as CapybaraPlayer
			var visible := observer_id == target.get_multiplayer_authority()
			if observer and observer != target:
				visible = observer.global_position.distance_squared_to(target.global_position) <= NET_CULL_DISTANCE_SQUARED
			target.set_peer_relevant(observer_id, visible)
			if "--net-test-far" in OS.get_cmdline_user_args():
				var key := "%d:%d" % [target.get_multiplayer_authority(), observer_id]
				if not _relevancy_state.has(key) or _relevancy_state[key] != visible:
					_relevancy_state[key] = visible
					print("NET-TEST relevancy %s player=%d observer=%d" % [
						"visible" if visible else "culled",
						target.get_multiplayer_authority(), observer_id
					])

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
	if _network_session and multiplayer.is_server():
		_relevancy_timer -= delta
		if _relevancy_timer <= 0.0:
			_relevancy_timer = 0.25
			_update_network_relevancy()

func _build_level() -> void:
	var background := Sprite2D.new()
	background.texture = BACKGROUND_TEXTURE
	background.position = Vector2(WORLD_WIDTH * 0.5, 360.0)
	background.z_index = -100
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
	players_root.add_child(player)
	_connect_player_signals(player)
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
		world_actors.add_child(pickup)
		_connect_world_actor_signals(pickup)

	var enemy_positions := [Vector2(560, FLOOR_Y - 4), Vector2(1190, FLOOR_Y - 4),
		Vector2(1880, FLOOR_Y - 4), Vector2(2210, FLOOR_Y - 4), Vector2(2730, FLOOR_Y - 4)]
	for pos in enemy_positions:
		var enemy: PatrolEnemy = ENEMY_SCENE.instantiate()
		enemy.position = pos
		enemy.left_limit = pos.x - 110
		enemy.right_limit = pos.x + 110
		world_actors.add_child(enemy)
		_connect_world_actor_signals(enemy)

func _spawn_hud() -> void:
	hud = HUD_SCENE.instantiate() as GameHUD
	hud.pause_pressed.connect(_toggle_pause)
	hud.restart_pressed.connect(_restart_game)
	hud.host_requested.connect(_start_host)
	hud.join_requested.connect(_join_server)
	add_child(hud)
	hud.set_score(score, total_pickups, defeated_enemies)
	hud.set_health(player.health.current_health, player.health.max_health)
	hud.set_inventory(player.inventory.nuts_collected, player.inventory.healing_items)

func _connect_player_signals(target: CapybaraPlayer) -> void:
	target.attack_requested.connect(_on_attack_requested.bind(target))
	target.inventory_changed.connect(_on_player_inventory)
	if target.is_multiplayer_authority():
		target.health_updated.connect(_on_player_health)
		target.player_died.connect(_on_player_died)
		player = target
		camera = target.get_node("Camera2D")
		camera.limit_right = int(WORLD_WIDTH)
		if hud:
			hud.set_health(target.health.current_health, target.health.max_health)
			hud.set_inventory(target.inventory.nuts_collected, target.inventory.healing_items)

func _connect_world_actor_signals(actor: Node) -> void:
	if actor is SnackPickup:
		if not actor.collected.is_connected(_on_pickup_collected):
			actor.collected.connect(_on_pickup_collected)
	elif actor is PatrolEnemy:
		if not actor.defeated.is_connected(_on_enemy_defeated):
			actor.defeated.connect(_on_enemy_defeated)

func _on_player_inventory(nuts: int, healing_items: int) -> void:
	if hud:
		hud.set_inventory(nuts, healing_items)
	if _network_session and "--net-test-use-item" in OS.get_cmdline_user_args():
		print("NET-TEST inventory replica peer=%d nuts=%d heal_items=%d" % [
			multiplayer.get_unique_id(), nuts, healing_items
		])

func _on_attack_requested(_hit_position: Vector2, facing: int, attacker: CapybaraPlayer) -> void:
	if _network_session:
		if multiplayer.is_server():
			_perform_attack(attacker, facing)
		else:
			server_attack_rpc.rpc_id(1, facing)
		return
	_perform_attack(attacker, facing)

@rpc("any_peer", "call_remote", "reliable")
func server_attack_rpc(facing: int) -> void:
	if not _network_session or not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var attacker := players_root.get_node_or_null("Player_%d" % sender_id) as CapybaraPlayer
	if attacker == null or attacker.get_multiplayer_authority() != sender_id:
		return
	_perform_attack(attacker, facing)

func _perform_attack(attacker: CapybaraPlayer, facing: int) -> void:
	var hit_position := attacker.global_position + Vector2(52.0 * signi(facing), -36.0)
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

func _on_pickup_collected(value: int, collector: CapybaraPlayer) -> void:
	if _network_session and not multiplayer.is_server():
		return
	score += value
	if hud:
		if collector == player:
			hud.set_score(collector.inventory.nuts_collected, total_pickups, defeated_enemies)
	_play_sound(PICKUP_SOUND, collector.global_position)
	if score >= total_pickups:
		ended = true
		if _network_session:
			if multiplayer.is_server():
				_network_game_ended.rpc("ПОБЕДА! Все орешки собраны")
			hud.show_status("ПОБЕДА! Все орешки собраны", true)
		else:
			get_tree().paused = true
			_play_sound(WIN_SOUND, player.global_position)
			hud.show_status("ПОБЕДА! Все орешки собраны", true)

func _on_player_health(current: int, maximum: int) -> void:
	if hud:
		hud.set_health(current, maximum)

func _on_player_died() -> void:
	ended = true
	game_paused = false
	if not _network_session:
		get_tree().paused = true
	if hud:
		hud.show_status("Капибара устала. Попробуй ещё раз!", true)

@rpc("authority", "call_remote", "reliable")
func _network_game_ended(message: String) -> void:
	ended = true
	if hud:
		hud.show_status(message, true)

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
	if _network_session and multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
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
