class_name Handshake
extends RefCounted
## Connection handshake messages.
##
## The client sends a hello; the server answers with a reply. Both are
## fixed-layout, big-endian and never deserialize engine objects:
##
##   hello: u32 magic, u8 type (1), u16 client protocol version
##   reply: u32 magic, u8 type (2), u16 server protocol version, u8 result
##
## These leading fields are frozen for all protocol versions. Newer versions may
## only append to them, so that any two builds can recognize a mismatch.

enum Result { ACCEPTED, INCOMPATIBLE_VERSION, MALFORMED }

## Increment on every incompatible change to anything sent between the client
## and the game server.
const PROTOCOL_VERSION := 1

const MAGIC := 0x56455952  # "VEYR"
const HELLO_TYPE := 1
const REPLY_TYPE := 2
const HELLO_SIZE := 7
const REPLY_SIZE := 8
const MAX_MESSAGE_SIZE := 256


## A decoded server reply.
class Reply:
	extends RefCounted
	var result: Result
	var server_version: int


static func encode_hello(client_version: int = PROTOCOL_VERSION) -> PackedByteArray:
	var buffer := _begin_message(HELLO_TYPE, client_version)
	return buffer.data_array


## Decides how the server answers [param data], which is untrusted.
static func evaluate_hello(data: PackedByteArray) -> Result:
	var buffer := _open_message(data, HELLO_TYPE, HELLO_SIZE)
	if buffer == null:
		return Result.MALFORMED
	if buffer.get_u16() != PROTOCOL_VERSION:
		return Result.INCOMPATIBLE_VERSION
	return Result.ACCEPTED if data.size() == HELLO_SIZE else Result.MALFORMED


static func encode_reply(result: Result) -> PackedByteArray:
	var buffer := _begin_message(REPLY_TYPE, PROTOCOL_VERSION)
	buffer.put_u8(result)
	return buffer.data_array


## Returns null when [param data] is not a valid reply.
static func decode_reply(data: PackedByteArray) -> Reply:
	var buffer := _open_message(data, REPLY_TYPE, REPLY_SIZE)
	if buffer == null:
		return null
	var reply := Reply.new()
	reply.server_version = buffer.get_u16()
	var result := buffer.get_u8()
	if result not in Result.values():
		return null
	reply.result = result as Result
	return reply


static func _begin_message(type: int, version: int) -> StreamPeerBuffer:
	var buffer := StreamPeerBuffer.new()
	buffer.big_endian = true
	buffer.put_u32(MAGIC)
	buffer.put_u8(type)
	buffer.put_u16(version)
	return buffer


## Returns a buffer positioned at the version field, or null if the message is
## not of the expected type and size.
static func _open_message(data: PackedByteArray, type: int, minimum_size: int) -> StreamPeerBuffer:
	if data.size() < minimum_size or data.size() > MAX_MESSAGE_SIZE:
		return null
	var buffer := StreamPeerBuffer.new()
	buffer.big_endian = true
	buffer.data_array = data
	if buffer.get_u32() != MAGIC or buffer.get_u8() != type:
		return null
	return buffer
