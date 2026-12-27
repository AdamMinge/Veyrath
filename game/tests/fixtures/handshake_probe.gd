extends SceneTree
## Connects to a running server while announcing an arbitrary protocol version.
## Exits with 0 when accepted and with 2 when the connection fails.
##
## godot --headless --path game -s res://tests/fixtures/handshake_probe.gd \
##     -- <host> <port> <protocol version>


func _initialize() -> void:
	# The root node enters the tree only after _initialize().
	await process_frame
	var arguments := OS.get_cmdline_user_args()
	var client := NetworkClient.new(AppLog.new("probe"))
	client.protocol_version = arguments[2].to_int()
	client.connected.connect(quit.bind(0))
	client.connection_failed.connect(func(_reason: String) -> void: quit(2))
	root.add_child(client)
	if client.connect_to_server(arguments[0], arguments[1].to_int(), 5) != OK:
		quit(1)
