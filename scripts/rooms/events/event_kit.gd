class_name EventKit
## Cosas que comparten los desafíos (2026-12-09): el cartel de arriba de la pantalla, carteles en
## el mundo, un blanco al que se le puede pegar y los símbolos de piedra (braseros y baldosas).

const STONE: Material = preload("res://assets/materials/rock_material.tres")
## Los 4 símbolos de los desafíos de orden (braseros, bombo): forma y color claro y distinto
## (sin naranja, violeta, verde agua ni dorado, que están reservados).
const SYMBOL_NAMES: Array[String] = ["Sol", "Luna", "Gronk", "Ojo"]
const SYMBOL_COLORS: Array[Color] = [Color(0.98, 0.95, 0.85), Color(0.55, 0.7, 1.0),
		Color(0.75, 0.55, 0.35), Color(0.95, 0.6, 0.75)]


## Cartel fijo arriba de la pantalla (como el del laberinto).
static func top_label(parent: Node) -> Label:
	var layer := CanvasLayer.new()
	layer.layer = 31
	parent.add_child(layer)
	var label := Label.new()
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = 92.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 10)
	layer.add_child(label)
	return label


## Cartel en el mundo que se borra solo después de `seconds` (0: queda).
static func sign(parent: Node3D, text: String, at: Vector3, seconds: float = 7.0) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 44
	label.outline_size = 12
	label.pixel_size = 0.012
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	parent.add_child(label)
	if seconds > 0.0:
		var fade: Tween = label.create_tween()
		fade.tween_interval(seconds)
		fade.tween_property(label, "modulate:a", 0.0, 1.0)
	return label


## Un símbolo plano (para piedras, braseros y baldosas): 0 sol, 1 luna, 2 Gronk, 3 ojo.
static func symbol(parent: Node3D, index: int, at: Vector3, scale: float, glow: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = at
	parent.add_child(root)
	var mat := Fx.flat_material(SYMBOL_COLORS[index], glow)
	match index:
		0:
			Deco.cylinder(root, 0.35 * scale, 0.35 * scale, 0.05, Vector3.ZERO, mat, Vector3.ZERO, 20)
			for i: int in 8:
				var ray := Deco.box(root, Vector3(0.12, 0.05, 0.28) * scale, Vector3.ZERO, mat, Vector3(0, TAU * i / 8.0, 0))
				ray.position = Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0)) * 0.55 * scale
		1:
			Deco.cylinder(root, 0.5 * scale, 0.5 * scale, 0.05, Vector3.ZERO, mat, Vector3.ZERO, 24)
			var bite := Deco.cylinder(root, 0.42 * scale, 0.42 * scale, 0.07, Vector3(0.25 * scale, 0.01, -0.1 * scale),
					Fx.flat_material(Color(0.12, 0.12, 0.14)), Vector3.ZERO, 24)
			bite.name = "Bite"
		2:
			# Cabeza de Gronk: cuadrada con dos cuernos.
			Deco.box(root, Vector3(0.7, 0.05, 0.6) * scale, Vector3.ZERO, mat)
			for s: float in [-1.0, 1.0]:
				Deco.box(root, Vector3(0.14, 0.05, 0.4) * scale, Vector3(s * 0.42 * scale, 0, -0.35 * scale), mat,
						Vector3(0, s * 0.5, 0))
		_:
			# Ojo: almendra con pupila.
			var eye := Deco.cylinder(root, 0.5 * scale, 0.5 * scale, 0.05, Vector3.ZERO, mat, Vector3.ZERO, 24)
			eye.scale = Vector3(1.0, 1.0, 0.5)
			Deco.cylinder(root, 0.16 * scale, 0.16 * scale, 0.07, Vector3(0, 0.01, 0), Fx.flat_material(Color(0.08, 0.06, 0.06)),
					Vector3.ZERO, 16)
	return root


## Placa de piedra parada con los símbolos en orden (la "pintura en la pared" de los braseros).
static func mural(parent: Node3D, order: Array[int], at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	parent.add_child(root)
	var width: float = 1.3 * order.size() + 0.6
	Deco.box(root, Vector3(width, 2.0, 0.4), Vector3(0, 1.0, 0), Deco.material(Color(0.5, 0.47, 0.42), 0.95, 0.2, 2.0))
	for i: int in order.size():
		var x: float = -width * 0.5 + 0.95 + i * 1.3
		var glyph := symbol(root, order[i], Vector3(x, 1.25, 0.22), 0.9, 0.6)
		glyph.rotation = Vector3(PI * 0.5, 0, 0)
		var number := Label3D.new()
		number.text = str(i + 1)
		number.font_size = 64
		number.outline_size = 14
		number.pixel_size = 0.012
		number.position = Vector3(x, 0.45, 0.25)
		root.add_child(number)
	return root


## Saca las rocas, vasijas y rocas rajadas de la plantilla (los desafíos que necesitan la sala
## despejada, como el laberinto).
static func clear_template(holder: Node) -> void:
	for node: Node in holder.find_children("*", "", true, false):
		if node is RockProp or node is Vase or node is CrackedRock:
			node.queue_free()


## Jugadores vivos (no caídos) de la partida.
static func standing_players(tree: SceneTree) -> Array[PlayerCharacter]:
	var out: Array[PlayerCharacter] = []
	for node: Node in tree.get_nodes_in_group(&"players"):
		var player := node as PlayerCharacter
		if player != null and is_instance_valid(player) and not player.health.is_dead:
			out.append(player)
	return out
