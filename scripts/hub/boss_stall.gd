class_name BossStall
extends Node3D
## La última parada de Yole Sajor (pedido del grupo, 2026-12-31): con el 1-3 terminado, Yole aparece al lado
## de la puerta del Gronk Gigante con el puesto armado en el piso. Le ofrece a cada jugador 3 objetos, los
## suyos, y se puede volver a tirar.
##
## Online cada compu arma el suyo y cada uno ve solo su tienda, igual que en Birig Bamba.

const YOLE_SCENE: PackedScene = preload("res://scenes/hub/yole_sajor.tscn")
const PROPS := "res://assets/models/kaykit/props/%s.gltf"
const NPC := "yole_boss"
const WOOD := Color(0.46, 0.31, 0.18)
const RUG := Color(0.24, 0.36, 0.33)
const RUG_TRIM := Color(0.62, 0.55, 0.4)
const LANTERN := Color(1.0, 0.86, 0.6)

var _players: Array = []
var _yole: YoleSajor
var _spot: HubInteractable
var _greeted: Dictionary[int, bool] = {}


func setup(players: Array) -> void:
	_players = players
	_build()


func _build() -> void:
	# Manta con la mercadería, un par de cajones a los costados y un farol.
	Deco.box(self, Vector3(3.9, 0.04, 2.3), Vector3(0, 0.03, 0.5), Deco.material(RUG_TRIM, 1.0, 0.12, 0.8))
	Deco.box(self, Vector3(3.6, 0.05, 2.0), Vector3(0, 0.035, 0.5), Deco.material(RUG, 1.0, 0.12, 0.8))
	_prop("weaponrack", Vector3(-1.9, 0, -1.1), 0.25, 6.5, Vector3(1.3, 1.5, 0.9))
	_prop("crate_A_big", Vector3(1.9, 0, -1.0), 0.3, 5.0, Vector3(1.05, 1.05, 1.05))
	_prop("crate_B_small", Vector3(1.95, 1.05, -1.0), -0.35, 4.2)
	_prop("barrel", Vector3(3.0, 0, -0.6), 0.0, 5.0, Vector3(1.0, 1.05, 1.0))
	_prop("sack", Vector3(1.25, 0.06, 0.5), 0.8, 5.5)
	_prop("sack", Vector3(1.0, 0.06, 1.05), 2.1, 4.5)
	_prop("crate_B_small", Vector3(-1.2, 0.06, 0.55), -0.4, 4.5)
	_prop("resource_lumber", Vector3(-3.1, 0, 0.1), 1.35, 2.2)
	_lantern(Vector3(2.35, 0, 1.0))
	_yole = YOLE_SCENE.instantiate()
	_yole.rotation.y = PI
	add_child(_yole)
	_spot = HubInteractable.new()
	_spot.position = Vector3(0, 0, 0.9)
	add_child(_spot)
	_spot.setup("Comprarle a Yole Sajor (E / X)", 2.6, 3.6)
	_spot.used.connect(_on_used)
	Fx.ring_burst(get_parent(), global_position, 2.2, LANTERN, 0.4)
	Sound.play("dodge", -6.0)
	Dialogue.say("yole_boss_llega", global_position + Vector3.UP * 3.2, ShopPanel.GOLD)


## La primera vez charla; después va directo a los objetos.
func _on_used(by: PlayerCharacter) -> void:
	var index: int = by.slot.index
	if _greeted.has(index):
		open_shop(by)
		return
	_greeted[index] = true
	var talk: Dictionary = DialogueBox.lines_for(NPC, String(by.data.id), RunState.visit)
	if talk.is_empty() or BigMenu.wanted():
		open_shop(by, talk.get("lineas", []))
		return
	_spot.busy = true
	_yole.talk()
	var box := DialogueBox.new()
	add_child(box)
	box.start(by, talk)
	box.finished.connect(func() -> void:
		_spot.busy = false
		_yole.idle()
		open_shop(by))


func open_shop(by: PlayerCharacter, intro: Array = []) -> ShopPanel:
	var shop := ShopPanel.new()
	shop.last_stop = true
	add_child(shop)
	shop.open(by, 0 if Net.online else maxi(_players.find(by), 0), 1 if Net.online else maxi(_players.size(), 1), intro)
	_yole.offer()
	shop.bought.connect(_yole.deal)
	shop.cant_afford.connect(_yole.react)
	shop.closed.connect(_yole.idle)
	return shop


## `solid`: cuánto ocupa si choca (cero = se camina por arriba).
func _prop(file: String, at: Vector3, turn: float, zoom: float, solid: Vector3 = Vector3.ZERO) -> void:
	var node: Node3D = (load(PROPS % file) as PackedScene).instantiate()
	node.position = at
	node.rotation.y = turn
	node.scale = Vector3.ONE * zoom
	add_child(node)
	if solid == Vector3.ZERO:
		return
	var body := StaticBody3D.new()
	body.collision_layer = 512
	body.collision_mask = 0
	body.position = at + Vector3.UP * solid.y * 0.5
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = solid
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _lantern(at: Vector3) -> void:
	Deco.box(self, Vector3(0.1, 1.9, 0.1), at + Vector3(0, 0.95, 0), Deco.material(WOOD, 0.9, 0.2, 2.0))
	Deco.box(self, Vector3(0.5, 0.08, 0.08), at + Vector3(-0.2, 1.86, 0), Deco.material(WOOD, 0.9, 0.2, 2.0))
	Deco.box(self, Vector3(0.24, 0.32, 0.24), at + Vector3(-0.4, 1.62, 0), Fx.flat_material(LANTERN, 1.4))
	var light := OmniLight3D.new()
	light.light_color = LANTERN
	light.light_energy = 1.6
	light.omni_range = 6.5
	light.position = at + Vector3(-0.4, 1.7, 0.4)
	add_child(light)
