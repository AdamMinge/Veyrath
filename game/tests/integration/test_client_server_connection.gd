extends GutTest
## Connects the real client and server modules over local ENet sockets.

const HOST := "127.0.0.1"
const TIMEOUT_SECONDS := 3.0

var _server: NetworkServer
var _log := AppLog.new("test", AppLog.Level.ERROR)


func before_each() -> void:
	_server = NetworkServer.new(_log)
	add_child_autofree(_server)
	watch_signals(_server)


func after_each() -> void:
	_server.stop()


func test_handshake_and_client_disconnect() -> void:
	_start_server()
	var client := _new_client()
	assert_eq(client.connect_to_server(HOST, _server.get_port(), 2), OK)
	assert_eq(client.connect_to_server(HOST, _server.get_port(), 2), ERR_ALREADY_IN_USE)
	assert_true(await wait_for_signal(client.connected, TIMEOUT_SECONDS))
	assert_eq(client.state, NetworkClient.State.ONLINE)
	assert_signal_emit_count(_server, "client_connected", 1)

	client.disconnect_from_server()
	assert_true(await wait_for_signal(_server.client_disconnected, TIMEOUT_SECONDS))
	assert_signal_not_emitted(client, "disconnected", "only reported for unexpected loss")

	assert_eq(client.connect_to_server(HOST, _server.get_port(), 2), OK, "can reconnect")
	assert_true(await wait_for_signal(client.connected, TIMEOUT_SECONDS))


func test_incompatible_protocol_version_is_rejected() -> void:
	_start_server()
	var client := _new_client()
	client.protocol_version = Handshake.PROTOCOL_VERSION + 1
	client.connect_to_server(HOST, _server.get_port(), 2)
	assert_true(await wait_for_signal(client.connection_failed, TIMEOUT_SECONDS))
	var reason: String = get_signal_parameters(client, "connection_failed")[0]
	assert_string_contains(reason, "incompatible protocol version (client 2, server 1)")
	assert_eq(client.state, NetworkClient.State.OFFLINE)
	assert_eq(
		get_signal_parameters(_server, "client_rejected")[1], Handshake.Result.INCOMPATIBLE_VERSION
	)
	await wait_seconds(0.2)
	assert_signal_not_emitted(_server, "client_connected")
	assert_signal_emit_count(client, "connection_failed", 1)


func test_malformed_hello_is_rejected_without_affecting_others() -> void:
	# The long handshake timeout proves that the rejection drops the peer.
	_start_server(4, 60)
	var garbage := PackedByteArray([0xDE, 0xAD, 0xBE, 0xEF])
	var api := _connect_raw_peer(garbage)
	assert_true(await wait_for_signal(api.server_disconnected, TIMEOUT_SECONDS))
	assert_eq(get_signal_parameters(_server, "client_rejected")[1], Handshake.Result.MALFORMED)
	assert_signal_not_emitted(_server, "client_connected")

	var client := _new_client()
	client.connect_to_server(HOST, _server.get_port(), 2)
	assert_true(await wait_for_signal(client.connected, TIMEOUT_SECONDS))


func test_silent_peer_is_dropped_after_the_handshake_timeout() -> void:
	_start_server()
	var api := _connect_raw_peer(PackedByteArray())
	assert_true(await wait_for_signal(api.server_disconnected, TIMEOUT_SECONDS))
	assert_signal_not_emitted(_server, "client_connected")


func test_unreachable_server_fails_within_the_timeout() -> void:
	_start_server()
	var unused_port := _server.get_port()
	_server.stop()
	var client := _new_client()
	assert_eq(client.connect_to_server(HOST, unused_port, 1), OK)
	assert_true(await wait_for_signal(client.connection_failed, TIMEOUT_SECONDS))
	assert_eq(client.state, NetworkClient.State.OFFLINE)


func test_full_server_refuses_more_clients() -> void:
	_start_server(1)
	var first := _new_client()
	first.connect_to_server(HOST, _server.get_port(), 2)
	assert_true(await wait_for_signal(first.connected, TIMEOUT_SECONDS))
	var second := _new_client()
	second.connect_to_server(HOST, _server.get_port(), 1)
	assert_true(await wait_for_signal(second.connection_failed, TIMEOUT_SECONDS))
	assert_eq(first.state, NetworkClient.State.ONLINE)


func test_server_shutdown_disconnects_clients() -> void:
	_start_server()
	var client := _new_client()
	client.connect_to_server(HOST, _server.get_port(), 2)
	assert_true(await wait_for_signal(client.connected, TIMEOUT_SECONDS))
	_server.stop()
	assert_true(await wait_for_signal(client.disconnected, TIMEOUT_SECONDS))
	assert_eq(client.state, NetworkClient.State.OFFLINE)


func _start_server(max_clients: int = 4, handshake_timeout_seconds: int = 1) -> void:
	assert_eq(_server.start(HOST, 0, max_clients, handshake_timeout_seconds), OK)


func _new_client() -> NetworkClient:
	var client := NetworkClient.new(_log)
	add_child_autofree(client)
	watch_signals(client)
	return client


# Connects without the client module and sends [param hello], or nothing at all
# when it is empty.
func _connect_raw_peer(hello: PackedByteArray) -> SceneMultiplayer:
	var node: Node = add_child_autofree(Node.new())
	var api := SceneMultiplayer.new()
	api.auth_timeout = 0
	api.auth_callback = func(_id: int, _data: PackedByteArray) -> void: pass
	if not hello.is_empty():
		api.peer_authenticating.connect(api.send_auth.bind(hello))
	get_tree().set_multiplayer(api, node.get_path())
	var peer := ENetMultiplayerPeer.new()
	peer.create_client(HOST, _server.get_port())
	api.multiplayer_peer = peer
	return api
