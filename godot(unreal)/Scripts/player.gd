extends CharacterBody2D
class_name CapybaraPlayer

signal attack_requested(world_position: Vector2, facing: int)
signal health_updated(current: int, maximum: int)
signal inventory_changed(nuts: int, healing_items: int)
signal player_died
signal animation_state_changed(state_name: String)

const SPEED := 310.0
const JUMP_VELOCITY := -610.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER_TIME := 0.12
const PHOTO := preload("res://Assets/capybara_photo.jpg")
const ATTACK_SOUND := preload("res://Assets/knife_slice.ogg")

@onready var sprite: Sprite2D = $Sprite
@onready var health: HealthComponent = $Health
@onready var inventory: InventoryState = $Inventory
@onready var sound: AudioStreamPlayer2D = $HitSound
@onready var camera: Camera2D = $Camera2D
@onready var motion_sync: MultiplayerSynchronizer = $MotionSync
@onready var health_sync: MultiplayerSynchronizer = $HealthSync
@onready var inventory_sync: MultiplayerSynchronizer = $Inventory/InventorySync

@export var facing := 1
var networked := false
var _network_initial_health := -1
var coyote_left := 0.0
var jump_buffer_left := 0.0
var attack_cooldown := 0.0
var invulnerable_left := 0.0
var animation_state := "idle"
var _bob_time := 0.0

func _ready() -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = PHOTO
	atlas.region = Rect2(265, 160, 735, 540)
	sprite.texture = atlas
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	camera.enabled = not networked or is_multiplayer_authority()
	if _network_initial_health >= 0:
		health.current_health = _network_initial_health
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	health_updated.emit(health.current_health, health.max_health)
	inventory.inventory_changed.connect(_on_inventory_changed)
	_on_health_changed(health.current_health, health.max_health)

func configure_network(peer_id: int, initial_health: int = -1) -> void:
	networked = true
	_network_initial_health = initial_health
	set_multiplayer_authority(peer_id, true)
	get_node("Health").set_multiplayer_authority(1, true)
	get_node("Inventory").set_multiplayer_authority(1, true)
	get_node("HealthSync").set_multiplayer_authority(1, true)
	get_node("Inventory/InventorySync").set_multiplayer_authority(1, true)
	_setup_replication_before_spawn()

func set_peer_relevant(peer_id: int, is_relevant: bool) -> void:
	motion_sync.set_visibility_for(peer_id, is_relevant)
	health_sync.set_visibility_for(peer_id, is_relevant)
	inventory_sync.set_visibility_for(peer_id, is_relevant)

func _setup_replication_before_spawn() -> void:
	var motion_sync_node := get_node("MotionSync") as MultiplayerSynchronizer
	var health_sync_node := get_node("HealthSync") as MultiplayerSynchronizer
	var inventory_sync_node := get_node("Inventory/InventorySync") as MultiplayerSynchronizer
	var motion_config := SceneReplicationConfig.new()
	motion_config.add_property(NodePath(".:position"))
	motion_config.add_property(NodePath(".:velocity"))
	motion_config.add_property(NodePath(".:facing"))
	motion_sync_node.root_path = NodePath("..")
	motion_sync_node.replication_config = motion_config

	var health_config := SceneReplicationConfig.new()
	health_config.add_property(NodePath(".:current_health"))
	health_sync_node.root_path = NodePath("../Health")
	health_sync_node.replication_config = health_config
	health_sync_node.public_visibility = true

	var inventory_config := SceneReplicationConfig.new()
	inventory_config.add_property(NodePath(".:nuts_collected"))
	inventory_config.add_property(NodePath(".:healing_items"))
	inventory_sync_node.root_path = NodePath("..")
	inventory_sync_node.replication_config = inventory_config
	inventory_sync_node.public_visibility = true

func _physics_process(delta: float) -> void:
	if networked and not is_multiplayer_authority():
		return
	if health.current_health <= 0:
		velocity = Vector2.ZERO
		_update_animation_state()
		return
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if invulnerable_left > 0.0:
		invulnerable_left -= delta
		sprite.modulate.a = 0.45 if fmod(invulnerable_left, 0.12) > 0.06 else 1.0
	else:
		sprite.modulate.a = 1.0

	if is_on_floor():
		coyote_left = COYOTE_TIME
	else:
		coyote_left = maxf(0.0, coyote_left - delta)
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("jump"):
		jump_buffer_left = JUMP_BUFFER_TIME
	else:
		jump_buffer_left = maxf(0.0, jump_buffer_left - delta)

	var direction := Input.get_axis("move_left", "move_right")
	if absf(direction) > 0.08:
		facing = signi(direction)
		sprite.flip_h = facing < 0
		velocity.x = move_toward(velocity.x, direction * SPEED, 1800.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 2200.0 * delta)

	if jump_buffer_left > 0.0 and coyote_left > 0.0:
		velocity.y = JUMP_VELOCITY
		coyote_left = 0.0
		jump_buffer_left = 0.0

	if Input.is_action_just_pressed("attack") and attack_cooldown <= 0.0:
		attack_cooldown = 0.38
		sound.play()
		attack_requested.emit(global_position + Vector2(52.0 * facing, -36.0), facing)
	if Input.is_action_just_pressed("use_item"):
		_use_healing_item()

	move_and_slide()
	_update_animation_state()

func _process(_delta: float) -> void:
	if networked and not is_multiplayer_authority():
		sprite.flip_h = facing < 0
		_update_animation_state()

func take_damage(amount: int = 1) -> void:
	if networked and not multiplayer.is_server():
		return
	if invulnerable_left > 0.0 or health.current_health <= 0:
		return
	health.apply_damage(amount)
	invulnerable_left = 0.85
	velocity.x = -facing * 260.0
	velocity.y = -230.0

func heal(amount: int = 1) -> void:
	if networked and not multiplayer.is_server():
		return
	health.heal(amount)

@rpc("any_peer", "call_remote", "reliable")
func ServerUseItem(id: StringName) -> void:
	if networked:
		if not multiplayer.is_server():
			return
		var sender_id := multiplayer.get_remote_sender_id()
		if sender_id != 0 and sender_id != get_multiplayer_authority():
			return
		_apply_server_item(id)
	else:
		_apply_server_item(id)

func _use_healing_item() -> void:
	if not networked:
		if health.current_health < health.max_health and inventory.consume_healing_item():
			health.heal(2)
		return
	if multiplayer.is_server():
		ServerUseItem(&"heal")
	else:
		ServerUseItem.rpc_id(1, &"heal")

func _apply_server_item(id: StringName) -> void:
	if id != &"heal" or health.current_health >= health.max_health:
		return
	if inventory.consume_healing_item():
		health.heal(2)
		if "--net-test-use-item" in OS.get_cmdline_user_args():
			print("NET-TEST server used heal for peer=%d hp=%d/%d items=%d" % [
				get_multiplayer_authority(), health.current_health, health.max_health,
				inventory.healing_items
			])

func _update_animation_state() -> void:
	var next_state := "idle"
	if health.current_health <= 0:
		next_state = "death"
	elif not is_on_floor():
		next_state = "jump" if velocity.y < 0.0 else "fall"
	elif attack_cooldown > 0.18:
		next_state = "attack"
	elif absf(velocity.x) > 30.0:
		next_state = "run"

	if next_state != animation_state:
		animation_state = next_state
		animation_state_changed.emit(animation_state)

	_bob_time += get_physics_process_delta_time() * (9.0 if animation_state == "run" else 3.0)
	var squash := Vector2.ONE
	if animation_state == "run":
		squash = Vector2(1.0 + sin(_bob_time) * 0.035, 1.0 - sin(_bob_time) * 0.035)
	elif animation_state == "jump":
		squash = Vector2(0.95, 1.06)
	elif animation_state == "fall":
		squash = Vector2(1.04, 0.96)
	elif animation_state == "attack":
		squash = Vector2(1.09, 0.94)
	sprite.scale = Vector2(0.185, 0.185) * squash
	sprite.position.y = -47.0 + (sin(_bob_time) * 2.5 if animation_state in ["idle", "run"] else 0.0)

func _on_health_changed(current: int, maximum: int) -> void:
	var missing_ratio := 1.0 - float(current) / float(maximum)
	sprite.modulate = Color(1.0, 1.0 - missing_ratio * 0.34, 1.0 - missing_ratio * 0.48, sprite.modulate.a)
	health_updated.emit(current, maximum)
	if networked and "--net-test-use-item" in OS.get_cmdline_user_args():
		print("NET-TEST health replica peer=%d hp=%d/%d" % [multiplayer.get_unique_id(), current, maximum])

func _on_inventory_changed(nuts: int, healing_items: int) -> void:
	if is_multiplayer_authority():
		inventory_changed.emit(nuts, healing_items)

func _on_died() -> void:
	animation_state = "death"
	animation_state_changed.emit(animation_state)
	player_died.emit()
