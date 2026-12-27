extends GutTest


func test_current_version_is_accepted() -> void:
	assert_eq(Handshake.evaluate_hello(Handshake.encode_hello()), Handshake.Result.ACCEPTED)


func test_other_versions_are_incompatible() -> void:
	for version: int in [0, Handshake.PROTOCOL_VERSION + 1, 65535]:
		var hello := Handshake.encode_hello(version)
		assert_eq(Handshake.evaluate_hello(hello), Handshake.Result.INCOMPATIBLE_VERSION)


func test_longer_hello_from_a_newer_version_is_incompatible_not_malformed() -> void:
	var hello := Handshake.encode_hello(Handshake.PROTOCOL_VERSION + 1)
	hello.append_array([1, 2, 3])
	assert_eq(Handshake.evaluate_hello(hello), Handshake.Result.INCOMPATIBLE_VERSION)


func test_invalid_hellos_are_malformed() -> void:
	var valid := Handshake.encode_hello()
	var wrong_magic := valid.duplicate()
	wrong_magic[0] = 0
	var trailing_bytes := valid.duplicate()
	trailing_bytes.append(0)
	var oversized := PackedByteArray()
	oversized.resize(Handshake.MAX_MESSAGE_SIZE + 1)
	var invalid: Array[PackedByteArray] = [
		PackedByteArray(),
		valid.slice(0, -1),
		wrong_magic,
		trailing_bytes,
		oversized,
		Handshake.encode_reply(Handshake.Result.ACCEPTED),
	]
	for data in invalid:
		assert_eq(
			Handshake.evaluate_hello(data), Handshake.Result.MALFORMED, str(data.slice(0, 16))
		)


func test_reply_round_trip() -> void:
	for result: Handshake.Result in Handshake.Result.values():
		var reply := Handshake.decode_reply(Handshake.encode_reply(result))
		assert_eq(reply.result, result)
		assert_eq(reply.server_version, Handshake.PROTOCOL_VERSION)


func test_invalid_replies_are_refused() -> void:
	var unknown_result := Handshake.encode_reply(Handshake.Result.ACCEPTED)
	unknown_result[-1] = 200
	assert_null(Handshake.decode_reply(PackedByteArray()))
	assert_null(Handshake.decode_reply(unknown_result))
	assert_null(Handshake.decode_reply(Handshake.encode_hello()))
