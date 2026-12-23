extends Node

const PORT := 7777
const MAX_CLIENTS := 8
const MAIN_SCENE := "res://scenes/main.tscn"
const MENU_SCENE := "res://scenes/MainMenu.tscn"
const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")

var _peer: ENetMultiplayerPeer
var _main: Node
var _spawner: MultiplayerSpawner
var _networked := false
var _hosting := false


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		args = OS.get_cmdline_args()

	if args.has("--server"):
		call_deferred("host_game")
	else:
		var client_arg := args.find("--client")
		if client_arg >= 0:
			var address := "127.0.0.1"
			if client_arg + 1 < args.size():
				address = args[client_arg + 1]
			call_deferred("join_game", address)


func host_game() -> int:
	leave_network()
	var server := ENetMultiplayerPeer.new()
	var error := server.create_server(PORT, MAX_CLIENTS)
	if error != OK:
		push_error("Не удалось запустить ENet-сервер: %s" % error)
		return error

	_peer = server
	_networked = true
	_hosting = true
	multiplayer.multiplayer_peer = _peer
	print("ENet-сервер запущен на порту %d" % PORT)
	get_tree().change_scene_to_file(MAIN_SCENE)
	return OK


func join_game(ip: String) -> int:
	leave_network()
	var client := ENetMultiplayerPeer.new()
	var error := client.create_client(ip, PORT)
	if error != OK:
		push_error("Не удалось подключиться к %s: %s" % [ip, error])
		return error

	_peer = client
	_networked = true
	_hosting = false
	multiplayer.multiplayer_peer = _peer
	print("Подключаюсь к %s:%d" % [ip, PORT])
	return OK


func is_network_game() -> bool:
	return _networked


func register_main(main: Node) -> void:
	_main = main
	_spawner = _main.get_node("MultiplayerSpawner")
	_spawner.spawn_function = Callable(self, "_make_player")

	if not _networked:
		_add_offline_player()
	elif _hosting:
		_spawn_player(multiplayer.get_unique_id())
		for peer_id in multiplayer.get_peers():
			_spawn_player(peer_id)


func leave_network() -> void:
	if _peer != null:
		_peer.close()
	_peer = null
	_networked = false
	_hosting = false
	_main = null
	_spawner = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _add_offline_player() -> void:
	var players := _main.get_node("Players")
	if players.get_node_or_null("Player_1") != null:
		return
	players.add_child(_make_player(1))


func _spawn_player(peer_id: int) -> void:
	if _main == null or _spawner == null:
		return
	var players := _main.get_node("Players")
	if players.get_node_or_null("Player_%d" % peer_id) != null:
		return
	_spawner.spawn(peer_id)
	print("Заспавнен Player_%d" % peer_id)


func _make_player(data: Variant) -> Node:
	var peer_id := int(data)
	var player := PLAYER_SCENE.instantiate()
	player.name = "Player_%d" % peer_id
	var spawn_slot := posmod(peer_id, 12)
	player.position = Vector2(96 + (spawn_slot % 4) * 44, 96 + int(spawn_slot / 4) * 48)
	player.set_multiplayer_authority(peer_id)
	var synchronizer := player.get_node_or_null("MultiplayerSynchronizer")
	if synchronizer != null:
		synchronizer.set_multiplayer_authority(peer_id)
	return player


func _on_peer_connected(peer_id: int) -> void:
	print("Подключился peer %d" % peer_id)
	if _hosting:
		_spawn_player(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	print("Отключился peer %d" % peer_id)
	if not _hosting or _main == null:
		return
	var players := _main.get_node_or_null("Players")
	if players == null:
		return
	var player := players.get_node_or_null("Player_%d" % peer_id)
	if player != null:
		player.queue_free()


func _on_connected_to_server() -> void:
	print("Подключено к серверу, local peer id: %d" % multiplayer.get_unique_id())
	get_tree().change_scene_to_file(MAIN_SCENE)


func _on_connection_failed() -> void:
	push_error("Соединение с сервером не установлено.")
	leave_network()


func _on_server_disconnected() -> void:
	leave_network()
	get_tree().change_scene_to_file(MENU_SCENE)
