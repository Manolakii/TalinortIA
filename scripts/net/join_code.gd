class_name JoinCode
## Código para unirse por internet: la dirección del anfitrión (IPv4 y puerto) en 10 letras y números
## fáciles de dictar, por ejemplo "K7PQ2-9XMRT". No lleva 0/O ni 1/I/L, que se confunden.

const ALPHABET := "23456789ABCDEFGHJKMNPQRSTUVWXYZ*"
const LENGTH := 10


static func encode(ip: String, port: int) -> String:
	var parts: PackedStringArray = ip.split(".")
	if parts.size() != 4:
		return ""
	var value: int = 0
	for part: String in parts:
		if not part.is_valid_int() or int(part) < 0 or int(part) > 255:
			return ""
		value = (value << 8) | int(part)
	value = (value << 16) | (port & 0xFFFF)
	# 48 bits de dirección y 2 de control, para avisar si copiaron mal una letra.
	value = (value << 2) | _check(value)
	var text: String = ""
	for i: int in LENGTH:
		text = ALPHABET[value & 31] + text
		value >>= 5
	return text.left(5) + "-" + text.right(5)


## Acepta un código, una IP ("192.168.0.5") o una IP con puerto. Devuelve {ip, port}, o vacío si no se entiende.
static func parse(text: String, default_port: int) -> Dictionary:
	var clean: String = text.strip_edges()
	if clean.contains(".") or clean.to_lower() == "localhost":
		var pieces: PackedStringArray = clean.split(":")
		var ip: String = "127.0.0.1" if pieces[0].to_lower() == "localhost" else pieces[0]
		if not ip.is_valid_ip_address():
			return {}
		if pieces.size() > 1 and not pieces[1].is_valid_int():
			return {}
		return {"ip": ip, "port": int(pieces[1]) if pieces.size() > 1 else default_port}
	return decode(clean)


static func decode(code: String) -> Dictionary:
	var clean: String = code.to_upper().replace("-", "").replace(" ", "")
	if clean.length() != LENGTH:
		return {}
	var value: int = 0
	for i: int in LENGTH:
		var digit: int = ALPHABET.find(clean[i])
		if digit < 0:
			return {}
		value = (value << 5) | digit
	var check: int = value & 3
	value >>= 2
	if _check(value) != check:
		return {}
	var port: int = value & 0xFFFF
	var address: int = value >> 16
	return {"ip": "%d.%d.%d.%d" % [(address >> 24) & 255, (address >> 16) & 255, (address >> 8) & 255, address & 255],
			"port": port}


static func _check(value: int) -> int:
	var sum: int = 0
	var weight: int = 1
	while value > 0:
		sum += (value & 31) * weight
		weight += 2
		value >>= 5
	return sum & 3


## ¿Es una dirección que no se puede alcanzar desde internet? (red local o proveedor que comparte la IP)
static func is_private(ip: String) -> bool:
	var parts: PackedStringArray = ip.split(".")
	if parts.size() != 4:
		return true
	var a: int = int(parts[0])
	var b: int = int(parts[1])
	return a in [0, 10, 127] or (a == 172 and b >= 16 and b <= 31) or (a == 192 and b == 168) \
			or (a == 169 and b == 254) or (a == 100 and b >= 64 and b <= 127)
