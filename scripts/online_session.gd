extends Node

signal lobby_changed
signal connection_lost(message: String)
signal round_started(chapter: int)
signal snapshot_received(state: Dictionary)
signal round_ended(beacon_won: bool, state: Dictionary)
signal returned_to_room
signal slot_vacated(slot: int)

const PORT := 24560
const SLOT_COUNT := 5
const SPECIES := [1, 0, 2, 4]
const SERVER := 1
const INPUT_TIMEOUT_MSEC := 350
const JOIN_TIMEOUT_MSEC := 8000

var slots := PackedInt32Array([0, 0, 0, 0, 0])
var ready_peers := PackedInt32Array()
var chapter := 0
var time_of_day := LevelData.DayPeriod.DAY
var round_id := 0
var in_round := false
var connecting := false
var _peer: ENetMultiplayerPeer
var _join_deadline := 0
var _moves: Dictionary[int, Vector3] = {}
var _last_input_at: Dictionary[int, int] = {}

func _ready() -> void:
	multiplayer.peer_connected.connect(_peer_joined)
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_server_disconnected)

func _process(_delta: float) -> void:
	if connecting and Time.get_ticks_msec() >= _join_deadline:
		_connection_failed()

func is_open() -> bool:
	return _peer != null

func is_host() -> bool:
	return is_open() and multiplayer.is_server()

func host_room() -> Error:
	close_room()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(PORT, SLOT_COUNT - 1, 3)
	if error != OK:
		return error
	_peer = peer
	multiplayer.multiplayer_peer = peer
	slots[0] = SERVER
	lobby_changed.emit()
	return OK

static func is_lan_address(address: String) -> bool:
	if not address.is_valid_ip_address() or address.contains(":"):
		return false
	var octets := address.split(".")
	var first := octets[0].to_int()
	var second := octets[1].to_int()
	return first == 10 or first == 127 \
		or (first == 172 and second >= 16 and second <= 31) \
		or (first == 192 and second == 168) \
		or (first == 169 and second == 254)

func join_room(address: String) -> Error:
	if not is_lan_address(address):
		return ERR_INVALID_PARAMETER
	close_room()
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, PORT, 3)
	if error != OK:
		return error
	_peer = peer
	connecting = true
	_join_deadline = Time.get_ticks_msec() + JOIN_TIMEOUT_MSEC
	multiplayer.multiplayer_peer = peer
	lobby_changed.emit()
	return OK

func close_room() -> void:
	if _peer != null:
		_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		_peer = null
	connecting = false
	round_id = 0
	in_round = false
	chapter = 0
	time_of_day = LevelData.DayPeriod.DAY
	slots.fill(0)
	ready_peers.clear()
	_moves.clear()
	_last_input_at.clear()

func local_slot() -> int:
	return slots.find(multiplayer.get_unique_id()) if is_open() and not connecting else -1

func can_start() -> bool:
	if not is_host() or in_round:
		return false
	for peer_id: int in slots:
		if peer_id > SERVER and not ready_peers.has(peer_id):
			return false
	return true

func select_slot(slot: int) -> void:
	if is_host():
		_change_slot(SERVER, slot)
	elif local_slot() >= 0:
		_request_slot.rpc_id(SERVER, slot)

func set_ready(value: bool) -> void:
	if local_slot() >= 0 and not is_host():
		_request_ready.rpc_id(SERVER, value)

func select_chapter(index: int) -> void:
	if is_host() and not in_round and index >= 0 and index < LevelData.LEVELS.size():
		chapter = index
		_broadcast_lobby()

func select_time_of_day(period: int) -> void:
	if is_host() and not in_round and period >= 0 and period < LevelData.DAY_PERIOD_NAMES.size():
		time_of_day = period
		_broadcast_lobby()

func start_round() -> void:
	if can_start():
		_peer.refuse_new_connections = true
		var next_id := round_id + 1
		if multiplayer.get_peers().is_empty():
			_begin_round(next_id, chapter, time_of_day, slots)
		else:
			_begin_round.rpc(next_id, chapter, time_of_day, slots)

func send_input(direction: Vector3) -> void:
	if not in_round:
		return
	if is_host():
		_record_input(SERVER, direction)
	else:
		_receive_input.rpc_id(SERVER, round_id, direction)

func direction_for(slot: int) -> Vector3:
	var peer_id := slots[slot]
	if Time.get_ticks_msec() - _last_input_at.get(peer_id, -INPUT_TIMEOUT_MSEC) >= INPUT_TIMEOUT_MSEC:
		return Vector3.ZERO
	return _moves.get(peer_id, Vector3.ZERO)

func send_snapshot(state: Dictionary) -> void:
	if is_host() and in_round and not multiplayer.get_peers().is_empty():
		_receive_snapshot.rpc(round_id, state)

func end_round(beacon_won: bool, state: Dictionary) -> void:
	if is_host() and in_round:
		_finish_round.rpc(round_id, beacon_won, state)

func return_to_room() -> void:
	if is_host() and in_round:
		_back_to_room.rpc(round_id)
		_peer.refuse_new_connections = false
		_broadcast_lobby()

func _connected() -> void:
	# Wait for a roster containing our assigned slot before enabling room actions.
	lobby_changed.emit()

func _connection_failed() -> void:
	if is_open():
		close_room()
		connection_lost.emit("连接失败。请检查房主 IP、UDP 端口和房间是否有空位。")

func _server_disconnected() -> void:
	if connecting:
		_connection_failed()
	elif is_open():
		close_room()
		connection_lost.emit("与房主的连接已断开。")

func _peer_joined(peer_id: int) -> void:
	if not is_host():
		return
	var slot := slots.find(0)
	if in_round or slot < 0 or not is_lan_address(_peer.get_peer(peer_id).get_remote_address()):
		_peer.disconnect_peer(peer_id)
		return
	slots[slot] = peer_id
	_broadcast_lobby()

func _peer_left(peer_id: int) -> void:
	if not is_host():
		return
	var slot := slots.find(peer_id)
	if slot < 0:
		return
	slots[slot] = 0
	ready_peers = _without_ready(peer_id)
	_moves.erase(peer_id)
	_last_input_at.erase(peer_id)
	if in_round:
		slot_vacated.emit(slot)
	_broadcast_lobby()

func _change_slot(peer_id: int, slot: int) -> void:
	var previous := slots.find(peer_id)
	if in_round or previous < 0 or slot < 0 or slot >= SLOT_COUNT or slots[slot] != 0:
		return
	slots[previous] = 0
	slots[slot] = peer_id
	ready_peers = _without_ready(peer_id)
	_broadcast_lobby()

func _without_ready(peer_id: int) -> PackedInt32Array:
	var result := ready_peers.duplicate()
	var index := result.find(peer_id)
	if index >= 0:
		result.remove_at(index)
	return result

func _broadcast_lobby() -> void:
	_receive_lobby.rpc(slots, ready_peers, chapter, time_of_day)

func _record_input(peer_id: int, direction: Vector3) -> void:
	if not direction.is_finite() or not slots.has(peer_id):
		return
	_moves[peer_id] = Vector3(direction.x, 0, direction.z).limit_length()
	_last_input_at[peer_id] = Time.get_ticks_msec()

@rpc("any_peer", "call_remote", "reliable")
func _request_slot(slot: int) -> void:
	if is_host():
		_change_slot(multiplayer.get_remote_sender_id(), slot)

@rpc("any_peer", "call_remote", "reliable")
func _request_ready(value: bool) -> void:
	var peer_id := multiplayer.get_remote_sender_id()
	if is_host() and not in_round and slots.has(peer_id):
		ready_peers = _without_ready(peer_id)
		if value:
			ready_peers.append(peer_id)
		_broadcast_lobby()

@rpc("authority", "call_local", "reliable")
func _receive_lobby(roster: PackedInt32Array, ready_ids: PackedInt32Array, map_index: int, period: int) -> void:
	slots = roster.duplicate()
	ready_peers = ready_ids.duplicate()
	chapter = map_index
	time_of_day = period
	connecting = false
	lobby_changed.emit()

@rpc("authority", "call_local", "reliable")
func _begin_round(id: int, map_index: int, period: int, roster: PackedInt32Array) -> void:
	round_id = id
	chapter = map_index
	time_of_day = period
	slots = roster.duplicate()
	in_round = true
	_moves.clear()
	_last_input_at.clear()
	round_started.emit(chapter)

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _receive_input(id: int, direction: Vector3) -> void:
	if is_host() and in_round and id == round_id:
		_record_input(multiplayer.get_remote_sender_id(), direction)

@rpc("authority", "call_remote", "unreliable_ordered", 2)
func _receive_snapshot(id: int, state: Dictionary) -> void:
	if in_round and id == round_id:
		snapshot_received.emit(state)

@rpc("authority", "call_local", "reliable")
func _finish_round(id: int, beacon_won: bool, state: Dictionary) -> void:
	if in_round and id == round_id:
		round_ended.emit(beacon_won, state)

@rpc("authority", "call_local", "reliable")
func _back_to_room(id: int) -> void:
	if in_round and id == round_id:
		in_round = false
		ready_peers.clear()
		returned_to_room.emit()
