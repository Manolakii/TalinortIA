class_name NetPack
extends RefCounted
## Prepara los datos de una acción para mandarla. Un enemigo o un jugador no se puede mandar: va su
## número, y en la otra compu se busca al suyo.

## Era algo que en esta compu ya no existe.
const MISSING := "@nada"


static func pack_all(args: Array) -> Array:
	return args.map(pack)


static func unpack_all(args: Array) -> Array:
	return args.map(unpack)


static func pack(value: Variant) -> Variant:
	if typeof(value) != TYPE_OBJECT:
		return value
	if not is_instance_valid(value):
		return MISSING
	if value is Hurtbox:
		return pack((value as Hurtbox).receiver)
	if value is Enemy:
		return "@enemigo:%d" % (value as Enemy).net_id
	if value is PlayerCharacter:
		return "@jugador:%d" % (value as PlayerCharacter).slot.index
	return MISSING


static func unpack(value: Variant) -> Variant:
	if not value is String or not (value as String).begins_with("@"):
		return value
	var node: Node = null
	if value.begins_with("@enemigo:"):
		node = Net.enemies.find(int(value.trim_prefix("@enemigo:")))
	elif value.begins_with("@jugador:"):
		node = Net.players.find(int(value.trim_prefix("@jugador:")))
	return node if node != null else MISSING
