class_name NetworkServer
extends Node
## Accepts ENet clients and admits those that complete the protocol handshake.
##
## The handshake runs in SceneMultiplayer's pre-connection phase. Until it
## succeeds, a peer cannot send RPCs and is never reported as connected. Godot
## calls this phase "authentication"; no identity is verified here.

signal client_connected(peer_id: int)
signal client_disconnected(peer_id: int)
signal client_rejected(peer_id: int, result: Handshake.Result)

var _api: SceneMultiplayer
var _peer: ENetMultiplayerPeer
var _log: AppLog

# Peers whose hello was already answered; anything else they send before the
# handshake ends is ignored.
var _answered: Dictionary[int, bool] = {}


func _init(app_log: AppLog) -> void:
	_log = app_log


## Starts listening. Port 0 selects a free port, see [method get_port].
func start(
	bind_address: String, port: int, max_clients: int, handshake_timeout_seconds: int
) -> Error:
	if _peer != null:
		return ERR_ALREADY_IN_USE
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip(bind_address)
	var error := peer.create_server(port, max_clients)
	if error != OK:
		return error
	_peer = peer

	_api = SceneMultiplayer.new()
	_api.server_relay = false
	_api.auth_timeout = handshake_timeout_seconds
	_api.auth_callback = _on_handshake_data
	_api.peer_authentication_failed.connect(_on_handshake_failed)
	_api.peer_connected.connect(_on_peer_connected)
	_api.peer_disconnected.connect(_on_peer_disconnected)
	get_tree().set_multiplayer(_api, get_path())
	_api.multiplayer_peer = _peer
	_log.info("listening for clients", {"address": bind_address, "port": get_port()})
	return OK


## Disconnects every client and stops listening.
func stop() -> void:
	if _peer == null:
		return
	_peer.close()
	get_tree().set_multiplayer(null, get_path())
	_api = null
	_peer = null
	_answered.clear()
	_log.info("stopped listening for clients")


func get_port() -> int:
	return 0 if _peer == null else _peer.host.get_local_port()


func _on_handshake_data(peer_id: int, data: PackedByteArray) -> void:
	if _answered.has(peer_id):
		return
	_answered[peer_id] = true
	var result := Handshake.evaluate_hello(data)
	_api.send_auth(peer_id, Handshake.encode_reply(result))
	if result == Handshake.Result.ACCEPTED:
		_api.complete_auth(peer_id)
		return
	_log.warning("client rejected", {"peer": peer_id, "reason": Handshake.Result.find_key(result)})
	# Unlike an immediate disconnect, this delivers the queued reply first.
	_peer.get_peer(peer_id).peer_disconnect_later()
	client_rejected.emit(peer_id, result)


func _on_handshake_failed(peer_id: int) -> void:
	_answered.erase(peer_id)
	_log.debug("handshake not completed", {"peer": peer_id})


func _on_peer_connected(peer_id: int) -> void:
	_log.info("client connected", {"peer": peer_id})
	client_connected.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	_answered.erase(peer_id)
	_log.info("client disconnected", {"peer": peer_id})
	client_disconnected.emit(peer_id)
