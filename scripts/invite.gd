extends Node
class_name Invite
## Invite codes (child of the Net autoload).
##
## Host: gets a code to share. The code holds
##   - the host's public IP, when the router opened the game port itself (UPnP), and
##   - a relay id from a noray server (https://github.com/foxssake/noray).
## Friend: pastes the code in Join. The game tries, in order:
##   1. the public IP directly (UPnP worked),
##   2. NAT punch-through arranged by the relay server,
##   3. traffic relayed by the server (works almost everywhere, a bit more lag).
## Typing a plain IP (LAN, Tailscale…) still connects directly.
##
## The noray client below is adapted from netfox.noray (MIT, Gálffy Tamás):
## https://github.com/foxssake/netfox

signal code_changed(code: String)
signal status(text: String)

## Free noray instance run by the netfox project for testing (no uptime guarantee,
## traffic limits). Replace with your own server for anything serious, see dev_doc.md.
const RELAY_HOST := "tomfol.io"
const RELAY_PORT := 8890
const RELAY_REGISTRAR := 8809
const DIRECT_TIMEOUT := 5.0
const HANDSHAKE_TIME := 4.0

var code := ""
var _gen := 0  ## bumped by stop(): pending coroutines see it changed and give up
var _hosting := false
var _upnp: UPNP
var _threads: Array[Thread] = []  ## still talking to the router
var _public_ip := ""
var _relay_tried := false
var _upnp_tried := false
var _tcp := StreamPeerTCP.new()
var _relay_ip := ""
var _buf := ""
var _oid := ""
var _pid := ""
var _local_port := 0
var _wait_cmd := ""  ## client: command whose answer we're waiting for
var _answer := ""
var _answered := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## the game closes while the router is still being asked: wait (2 s or so), and give the port back
func _exit_tree() -> void:
	for t in _threads:
		var u := t.wait_to_finish() as UPNP
		if u:
			u.delete_port_mapping(Net.PORT, "UDP")
	_threads.clear()


# ---------------------------------------------------------------- host

## Called right after the ENet server is up on Net.PORT.
func start_host() -> void:
	stop()
	_hosting = true
	status.emit("Preparing your invite code…")
	var t := Thread.new()
	_threads.append(t)
	t.start(_upnp_open.bind(t, _gen, Net.PORT))
	_relay_host(_gen)


## thread: ask the router to forward the game port
func _upnp_open(t: Thread, gen: int, port: int) -> UPNP:
	var u := UPNP.new()
	var ip := ""
	if u.discover(2000, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS:
		var gw := u.get_gateway()
		if gw and gw.is_valid_gateway() \
				and u.add_port_mapping(port, port, "Dead Signal", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS:
			ip = u.query_external_address()
	_upnp_done.call_deferred(t, u, ip, gen)
	return u if ip != "" else null


func _upnp_done(t: Thread, u: UPNP, ip: String, gen: int) -> void:
	t.wait_to_finish()
	_threads.erase(t)
	var mapped := ip != ""
	if mapped and (gen != _gen or not _is_public(ip)):
		u.delete_port_mapping(Net.PORT, "UDP")  # stale, or behind CGNAT: useless
		mapped = false
	if gen != _gen:
		return
	_upnp_tried = true
	if mapped:
		_upnp = u
		_public_ip = ip
	_update_code()


func _relay_host(gen: int) -> void:
	var linked: bool = await _relay_connect(gen)
	if linked:
		linked = await _relay_ids(gen)
	if linked:
		# Register the game socket itself, so the relay knows the address friends must reach.
		var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		for i in 10:
			if gen != _gen or enet == null or enet.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
				return
			enet.host.socket_send(_relay_ip, RELAY_REGISTRAR, _pid.to_utf8_buffer())
			await get_tree().create_timer(0.1).timeout
	if gen != _gen:
		return
	_relay_tried = true
	_update_code()


func _update_code() -> void:
	if not (_upnp_tried and _relay_tried):
		return
	var ip_hex := "00000000"
	if _public_ip != "":
		ip_hex = ""
		for part in _public_ip.split("."):
			ip_hex += "%02X" % int(part)
	code = (ip_hex + _oid) if (_public_ip != "" or _oid != "") else ""
	code_changed.emit(code)
	if code == "":
		status.emit("No invite code: your router refused UPnP and the relay server is unreachable.\nFriends can still join with your IP (same network, Tailscale or port forwarding).")
	elif _public_ip == "":
		status.emit("Router port not opened (UPnP off or CGNAT): friends will connect through the relay.")
	else:
		status.emit("Router port opened. Send this code to your friends.")


## host: a friend is coming, open our NAT towards them (punch or relay port)
func _host_punch(address: String, port: int) -> void:
	var gen := _gen
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	var t := 0.0
	while t < HANDSHAKE_TIME * 2.0:
		if gen != _gen or enet == null or enet.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
			return
		enet.host.socket_send(address, port, "$rwx".to_ascii_buffer())
		await get_tree().create_timer(0.1).timeout
		t += 0.1


# ---------------------------------------------------------------- client

## Join with an invite code or a plain address. Reports through Net.
func join(input: String) -> void:
	stop()
	var gen := _gen
	input = input.strip_edges()
	if input.contains(".") or input == "localhost":
		status.emit("Connecting to %s…" % input)
		if not await _try_client(input, Net.PORT, 0, gen, 8.0) and gen == _gen:
			Net.join_failed("Could not reach %s." % input)
		return
	var parsed := decode(input)
	if parsed.is_empty():
		Net.join_failed("That code isn't valid.")
		return
	var ip := str(parsed["ip"])
	var oid := str(parsed["oid"])
	if ip != "":
		status.emit("Connecting directly…")
		if await _try_client(ip, Net.PORT, 0, gen, DIRECT_TIMEOUT):
			return
	if gen != _gen:
		return
	if oid == "":
		Net.join_failed("Could not reach the host.")
		return
	status.emit("Connecting through the relay server…")
	var linked: bool = await _relay_connect(gen)
	if linked:
		linked = await _relay_ids(gen)
	if not linked:
		if gen == _gen:
			Net.join_failed("The relay server is unreachable.")
		return
	_local_port = await _register_udp(gen)
	if gen != _gen:
		return
	if _local_port == 0:
		Net.join_failed("The relay server didn't answer.")
		return
	# 1) punch-through
	var target: String = await _ask("connect", oid, gen)
	var parts := target.split(":")
	if gen != _gen:
		return
	if parts.size() == 2 and parts[1].is_valid_int():
		status.emit("Opening a path to the host…")
		var opened: bool = await _punch(parts[0], int(parts[1]), gen)
		if opened and await _try_client(parts[0], int(parts[1]), _local_port, gen, DIRECT_TIMEOUT):
			return
	if gen != _gen:
		return
	# 2) relayed traffic
	status.emit("Connecting through the relay (slower)…")
	var relay_port: String = await _ask("connect-relay", oid, gen)
	if gen != _gen:
		return
	if relay_port.is_valid_int():
		await _punch(_relay_ip, int(relay_port), gen)
		if await _try_client(_relay_ip, int(relay_port), _local_port, gen, 8.0):
			return
	if gen == _gen:
		Net.join_failed("Could not reach the host. Is the code right, and is the host still in the lobby?")


func _try_client(address: String, port: int, local_port: int, gen: int, timeout: float) -> bool:
	if gen != _gen:
		return false
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip("0.0.0.0")
	if peer.create_client(address, port, 0, 0, 0, local_port) != OK:
		return false
	Net.use_peer(peer)
	var t := 0.0
	while t < timeout:
		if gen != _gen:
			return false
		var s := peer.get_connection_status()
		if s == MultiplayerPeer.CONNECTION_CONNECTED:
			return true
		if s == MultiplayerPeer.CONNECTION_DISCONNECTED:
			break
		await get_tree().process_frame
		t += get_process_delta_time()
	if gen == _gen:
		Net.drop_peer()
	return false


## client: exchange a few UDP packets so both NATs let the connection through
func _punch(address: String, port: int, gen: int) -> bool:
	var udp := PacketPeerUDP.new()
	if udp.bind(_local_port) != OK:
		return false
	udp.set_dest_address(address, port)
	var did_read := false
	var shook := false
	var t := 0.0
	while t < HANDSHAKE_TIME and gen == _gen:
		while udp.get_available_packet_count() > 0:
			var got := udp.get_packet().get_string_from_ascii()
			did_read = true
			if got.contains("r"):
				shook = true
			if got.contains("x") and shook:
				t = HANDSHAKE_TIME
		var mine := "$" + ("r" if did_read else "-") + "w" + ("x" if shook else "-")
		udp.put_packet(mine.to_ascii_buffer())
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	udp.close()
	return did_read


## client: send our private id over UDP so the relay learns our public address
func _register_udp(gen: int) -> int:
	var udp := PacketPeerUDP.new()
	udp.bind(0)
	udp.set_dest_address(_relay_ip, RELAY_REGISTRAR)
	var port := 0
	var t := 0.0
	while t < 6.0 and gen == _gen and port == 0:
		udp.put_packet(_pid.to_utf8_buffer())
		while udp.get_available_packet_count() > 0:
			if udp.get_packet().get_string_from_utf8() == "OK":
				port = udp.get_local_port()
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	udp.close()
	return port


func _ask(command: String, data: String, gen: int) -> String:
	_wait_cmd = command
	_answered = false
	_send("%s %s" % [command, data])
	var t := 0.0
	while t < 6.0 and gen == _gen and not _answered:
		await get_tree().process_frame
		t += get_process_delta_time()
	_wait_cmd = ""
	return _answer if _answered else ""


# ---------------------------------------------------------------- relay link

func _relay_connect(gen: int) -> bool:
	var ask := IP.resolve_hostname_queue_item(RELAY_HOST, IP.TYPE_IPV4)  # without freezing the game meanwhile
	while IP.get_resolve_item_status(ask) == IP.RESOLVER_STATUS_WAITING:
		await get_tree().process_frame
	_relay_ip = IP.get_resolve_item_address(ask) if IP.get_resolve_item_status(ask) == IP.RESOLVER_STATUS_DONE else ""
	IP.erase_resolve_item(ask)
	if _relay_ip == "" or gen != _gen:
		return false
	_tcp = StreamPeerTCP.new()
	if _tcp.connect_to_host(_relay_ip, RELAY_PORT) != OK:
		return false
	var t := 0.0
	while t < 5.0 and gen == _gen:
		_tcp.poll()
		if _tcp.get_status() != StreamPeerTCP.STATUS_CONNECTING:
			break
		await get_tree().process_frame
		t += get_process_delta_time()
	if _tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return false
	_tcp.set_no_delay(true)
	return gen == _gen


func _relay_ids(gen: int) -> bool:
	_send("register-host")
	var t := 0.0
	while t < 5.0 and gen == _gen and (_oid == "" or _pid == ""):
		await get_tree().process_frame
		t += get_process_delta_time()
	return gen == _gen and _pid != ""


func _send(line: String) -> void:
	if _tcp.get_status() == StreamPeerTCP.STATUS_CONNECTED:
		_tcp.put_data((line + "\n").to_utf8_buffer())


func _process(_delta: float) -> void:
	if _tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return
	_tcp.poll()
	var n := _tcp.get_available_bytes()
	if n <= 0:
		return
	_buf += _tcp.get_utf8_string(n)
	while _buf.contains("\n"):
		var i := _buf.find("\n")
		var line := _buf.substr(0, i).strip_edges()
		_buf = _buf.substr(i + 1)
		var sp := line.find(" ")
		var cmd := line if sp < 0 else line.substr(0, sp)
		var data := "" if sp < 0 else line.substr(sp + 1)
		_on_command(cmd, data)


func _on_command(cmd: String, data: String) -> void:
	match cmd:
		"set-oid":
			_oid = data
		"set-pid":
			_pid = data
		"connect", "connect-relay":
			if _hosting:
				var parts := data.split(":")
				if cmd == "connect" and parts.size() == 2 and parts[1].is_valid_int():
					_host_punch(parts[0], int(parts[1]))
				elif cmd == "connect-relay" and data.is_valid_int():
					_host_punch(_relay_ip, int(data))
			elif cmd == _wait_cmd:
				_answer = data
				_answered = true


# ---------------------------------------------------------------- misc

## Code = 8 hex digits of the public IP (00000000 when unknown) + the relay id.
static func decode(text: String) -> Dictionary:
	text = text.strip_edges()
	if text.length() < 8 or not text.substr(0, 8).is_valid_hex_number():
		return {}
	var ip := ""
	var hex := text.substr(0, 8)
	if hex != "00000000":
		var bytes: Array[String] = []
		for i in 4:
			bytes.append(str(hex.substr(i * 2, 2).hex_to_int()))
		ip = ".".join(bytes)
	var oid := text.substr(8)
	if ip == "" and oid == "":
		return {}
	return {"ip": ip, "oid": oid}


static func _is_public(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ip.count(".") != 3:
		return false
	var p := ip.split(".")
	var a := int(p[0])
	var b := int(p[1])
	return not (a == 10 or a == 127 or a == 0 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b <= 31) \
		or (a == 100 and b >= 64 and b <= 127) or (a == 169 and b == 254))


func stop() -> void:
	_gen += 1
	_hosting = false
	_tcp.disconnect_from_host()
	_buf = ""
	_oid = ""
	_pid = ""
	_wait_cmd = ""
	_relay_tried = false
	_upnp_tried = false
	if _upnp:
		_upnp.delete_port_mapping(Net.PORT, "UDP")
		_upnp = null
	_public_ip = ""
	if code != "":
		code = ""
		code_changed.emit(code)
