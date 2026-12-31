class_name ComicActors
extends Node
## Estilo cómic de lo que se mueve o aparece: jugadores, enemigos, vasijas, utilería de la sala y
## avisos de ataque. Les cambia el material a los modelos y se lo devuelve al apagarse. No toca nada más.
##
## Los materiales originales siguen vivos y el juego los sigue usando (destello de golpe, brillos,
## cambios de color): de ahí se copia lo que cambia. Lo que está cambiando se mira en cada cuadro; lo
## quieto, por turnos. Un golpe avisa con wake(), así el destello sale en el momento.

const CHARACTER_SHADER: Shader = preload("res://assets/shaders/comic/comic_character.gdshader")
const OUTLINE_SHADER: Shader = preload("res://assets/shaders/comic/comic_outline.gdshader")
const GAME_OUTLINE: Shader = preload("res://assets/shaders/outline.gdshader")


## PROP: vasijas. SCENERY: utilería y cosas de los eventos. SIGNAL: lo que brilla para avisar algo (el
## oro, los símbolos), que conserva su color.
enum Kind { PLAYER, ENEMY, PROP, SCENERY, SIGNAL }


## Un material del juego con su versión cómic y lo último que se le copió.
class ActorSkin:
	var original: StandardMaterial3D
	var comic: ShaderMaterial
	var mesh: MeshInstance3D
	var glow := Vector3.ZERO
	var flash: float = 0.0
	var albedo: Color
	var kind: Kind
	## Hasta qué cuadro se lo mira siempre, porque está cambiando.
	var awake_until: int = 0


## Cuadros que se sigue mirando algo desde su último cambio, y cada cuántos se revisa lo que está quieto.
const AWAKE_FRAMES := 20
const REST_TURNS := 6
## Cada cuántos cuadros se busca, en un personaje, algo que haya aparecido después.
const LOOK_TURNS := 2

## Los que están prendidos (el de la partida, los de los menús), para avisarles con wake().
static var _running: Array[ComicActors] = []

var style: ComicStyle
## 1 de día, menos de noche.
var light_level: float = 1.0
var active: bool = false
## De acá para adentro, la utilería también va con el estilo. Lo que ya dibuja ComicScenery, no.
var room: Node
var scenery: ComicScenery
var _skins: Dictionary[StandardMaterial3D, ActorSkin] = {}
## Mallas y avisos cambiados (id -> true), para devolverles lo suyo. Por id, porque se van borrando.
var _styled: Dictionary[int, bool] = {}
var _warnings: Dictionary[int, bool] = {}
var _turn: int = 0


func set_active(value: bool) -> void:
	if value == active:
		return
	active = value
	set_process(value)
	_running.erase(self)
	if value:
		_running.append(self)
		get_tree().node_added.connect(_on_node_added)
		for actor: Combatant in _actors():
			style_actor(actor)
		for node: Node in get_tree().get_nodes_in_group(&"breakables"):
			if node is Vase:
				_style_vase(node)
		if room != null:
			for mesh: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
				_style_scenery(mesh)
	else:
		get_tree().node_added.disconnect(_on_node_added)
		_restore()


func _ready() -> void:
	set_process(active)


func _exit_tree() -> void:
	if active:
		set_active(false)


func _actors() -> Array[Combatant]:
	var result: Array[Combatant] = []
	for group: StringName in [&"players", &"enemies", &"escort_carts"]:
		for node: Node in get_tree().get_nodes_in_group(group):
			if node is Combatant and not node.is_queued_for_deletion():
				result.append(node)
	return result


## Los enemigos que van llegando aparecen ya con el estilo (al final del cuadro, con el modelo armado).
func _on_node_added(node: Node) -> void:
	if node is Combatant or node is Vase or node is GronkBody or (node is MeshInstance3D and room != null and room.is_ancestor_of(node)):
		_style_new.call_deferred(node.get_instance_id())


func _style_new(id: int) -> void:
	var node := instance_from_id(id) as Node
	if not active or node == null or not node.is_inside_tree():
		return
	if node is Vase:
		_style_vase(node)
	elif node is GronkBody:
		_style_body(node, Kind.PLAYER if (node as GronkBody).team == DamageInfo.Team.PLAYERS else Kind.ENEMY)
	elif node is MeshInstance3D:
		_style_scenery(node)
	else:
		style_actor(node as Combatant)


func _style_vase(vase: Vase) -> void:
	for mesh: MeshInstance3D in vase.find_children("*", "MeshInstance3D", true, false):
		_style_surface(mesh, -1, mesh.material_override as StandardMaterial3D, Kind.PROP)


## Utilería de la sala: todo lo que no es personaje, puerta, vasija ni parte del escenario.
func _style_scenery(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null or _styled.has(mesh.get_instance_id()) or (scenery != null and scenery.owns(mesh)):
		return
	var above: Node = mesh.get_parent()
	while above != null and above != room:
		if above is Combatant or above is RoomDoor or above is Vase or above is GronkBody:
			return
		above = above.get_parent()
	if mesh.material_override != null:
		_style_scenery_surface(mesh, -1, mesh.material_override as StandardMaterial3D)
		return
	for i: int in mesh.mesh.get_surface_count():
		_style_scenery_surface(mesh, i, mesh.get_active_material(i) as StandardMaterial3D)


func _style_scenery_surface(mesh: MeshInstance3D, surface: int, current: StandardMaterial3D) -> void:
	if current == null or current.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	var outline := current.next_pass as ShaderMaterial
	if outline != null and outline.shader == GAME_OUTLINE:
		# Con contorno es un personaje: Yole y los Birigbambenses.
		_style_surface(mesh, surface, current, Kind.PLAYER)
		return
	_style_surface(mesh, surface, current, Kind.SIGNAL if current.emission_enabled else Kind.SCENERY)


func style_actor(actor: Combatant) -> void:
	var body: Node3D = actor.get("visual")
	if body == null:
		return
	# La tortuga del Maestro también es de los jugadores.
	_style_body(body, Kind.PLAYER if actor.team == DamageInfo.Team.PLAYERS else Kind.ENEMY)


## Viste un modelo suelto (los de los menús), que se mira de cerca: con su propio grosor de contorno.
func dress(body: Node3D, outline_width: float) -> void:
	_style_body(body, Kind.PLAYER)
	for skin: ActorSkin in _skins.values():
		var outline := skin.comic.next_pass as ShaderMaterial
		if outline != null:
			outline.set_shader_parameter("outline_width", outline_width)
			outline.set_shader_parameter("push_back", outline_width * 2.0)


func _style_body(body: Node3D, kind: Kind) -> void:
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		if mesh.material_override != null:
			# Sin modelo (Croco todavía es una cápsula): el cuerpo es lo que lleva el contorno del juego.
			_style_surface(mesh, -1, mesh.material_override as StandardMaterial3D, kind)
			continue
		for i: int in mesh.mesh.get_surface_count():
			_style_surface(mesh, i, mesh.get_surface_override_material(i) as StandardMaterial3D, kind)


## `surface` -1 = el material de toda la malla.
func _style_surface(mesh: MeshInstance3D, surface: int, current: StandardMaterial3D, kind: Kind) -> void:
	# null: ya tiene el cómic, o es de otra cosa. Lo transparente (rayos, auras, humo) queda como está.
	if current == null or current.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return
	var outline := current.next_pass as ShaderMaterial
	if surface < 0 and kind <= Kind.ENEMY and (outline == null or outline.shader != GAME_OUTLINE):
		return
	var skin: ActorSkin = _skins.get(current)
	if skin == null:
		skin = ActorSkin.new()
		skin.original = current
		skin.comic = _make_material(current, kind)
		skin.albedo = current.albedo_color
		skin.kind = kind
		_skins[current] = skin
	skin.mesh = mesh
	mesh.set_meta(_meta_key(surface), current)
	_styled[mesh.get_instance_id()] = true
	_set_material(mesh, surface, skin.comic)


func _meta_key(surface: int) -> StringName:
	return StringName("game_material_%d" % surface if surface >= 0 else "game_material_body")


func _set_material(mesh: MeshInstance3D, surface: int, material: Material) -> void:
	if surface < 0:
		mesh.material_override = material
	else:
		mesh.set_surface_override_material(surface, material)


func _make_material(original: StandardMaterial3D, kind: Kind) -> ShaderMaterial:
	var is_player: bool = kind == Kind.PLAYER
	var saturation: float = [style.player_saturation, style.enemy_saturation, style.prop_saturation,
			style.scenery_saturation, 1.0][kind]
	var material := ShaderMaterial.new()
	material.shader = CHARACTER_SHADER
	if original.albedo_texture != null:
		material.set_shader_parameter("albedo_tex", original.albedo_texture)
	if original.emission_texture != null:
		material.set_shader_parameter("glow_tex", original.emission_texture)
	material.set_shader_parameter("albedo_color", original.albedo_color)
	if original.uv1_triplanar:
		# Los materiales de Deco proyectan su ruido desde el mundo: acá va el color liso.
		material.set_shader_parameter("albedo_tex", null)
		material.set_shader_parameter("albedo_color", ComicBaker.color_of(original))
	material.set_shader_parameter("metal", original.metallic)
	material.set_shader_parameter("painted", 1.0 if original.vertex_color_use_as_albedo else 0.0)
	material.set_shader_parameter("shade_tint", style.shade_tint)
	material.set_shader_parameter("softness", style.shade_softness)
	material.set_shader_parameter("brightness", style.player_brightness if is_player
			else (style.scenery_brightness if kind == Kind.SCENERY else style.enemy_brightness))
	material.set_shader_parameter("saturation", saturation)
	material.set_shader_parameter("rim", style.player_rim if is_player else (style.enemy_rim if kind <= Kind.PROP else 0.0))
	material.set_shader_parameter("darkest", style.darkest_tone)
	material.set_shader_parameter("shade_floor", style.shade_floor)
	material.set_shader_parameter("light_level", light_level)
	if kind >= Kind.PROP:
		return material  # el contorno es solo de personajes y enemigos
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE_SHADER
	outline.set_shader_parameter("outline_width", style.outline_width if is_player else style.enemy_outline_width)
	outline.set_shader_parameter("outline_color", style.outline_color)
	material.next_pass = outline
	return material


## Estos materiales del juego acaban de cambiar (un golpe, un brillo): se copian desde este mismo cuadro.
static func wake(materials: Array[StandardMaterial3D]) -> void:
	var until: int = Engine.get_process_frames() + AWAKE_FRAMES
	for one: ComicActors in _running:
		for material: StandardMaterial3D in materials:
			var skin: ActorSkin = one._skins.get(material)
			if skin != null:
				skin.awake_until = until


func _process(_delta: float) -> void:
	var frame: int = Engine.get_process_frames()
	# De a uno: agarra lo que aparece después (las armas de Agucci).
	if frame % LOOK_TURNS == 0:
		var actors: Array[Combatant] = _actors()
		if not actors.is_empty():
			_turn = (_turn + 1) % actors.size()
			style_actor(actors[_turn])
	_style_warnings()
	var peak: float = Balance.combat.flash_energy
	var game_time: float = Balance.combat.flash_duration
	var gone: Array[StandardMaterial3D] = []
	var index: int = frame % REST_TURNS
	for original: StandardMaterial3D in _skins:
		var skin: ActorSkin = _skins[original]
		index += 1
		if skin.awake_until < frame and index % REST_TURNS != 0:
			continue
		if not is_instance_valid(skin.mesh):
			gone.append(original)
		elif _copy_changes(skin, peak, game_time):
			skin.awake_until = frame + AWAKE_FRAMES
	for original: StandardMaterial3D in gone:
		_skins.erase(original)


## Devuelve true si algo cambió.
func _copy_changes(skin: ActorSkin, peak: float, game_time: float) -> bool:
	var changed: bool = false
	var original: StandardMaterial3D = skin.original
	var glow := Vector3.ZERO
	var flash: float = 0.0
	if original.emission_enabled:
		var energy: float = original.emission_energy_multiplier
		if original.emission != Color.WHITE or skin.kind == Kind.SIGNAL:
			var light: Color = original.emission.srgb_to_linear()
			glow = Vector3(light.r, light.g, light.b) * energy * (style.signal_glow if skin.kind == Kind.SIGNAL else 1.0)
		elif energy > 0.0:
			# El blanco es el destello de golpe. El juego lo baja parejo desde `peak`, y de ahí sale
			# cuánto tiempo pasó: acá se apaga antes y no tapa el color.
			var elapsed: float = (1.0 - minf(energy / peak, 1.0)) * game_time
			flash = maxf(1.0 - elapsed / style.flash_time, 0.0) * style.flash_strength
	if glow != skin.glow:
		changed = true
		skin.glow = glow
		skin.comic.set_shader_parameter("glow", glow)
	if flash != skin.flash:
		changed = true
		skin.flash = flash
		skin.comic.set_shader_parameter("flash", flash)
	if original.albedo_color != skin.albedo:
		changed = true
		skin.albedo = original.albedo_color
		skin.comic.set_shader_parameter("albedo_color", skin.albedo)
	# Capas que el juego agrega arriba del contorno (la sombra de la Posesión de Agucci).
	if original.next_pass != null and skin.comic.next_pass != null and skin.comic.next_pass.next_pass != original.next_pass.next_pass:
		skin.comic.next_pass.next_pass = original.next_pass.next_pass
	return changed


## Las piedras del Hondero y las bombas traen su propio aviso, que aparece en cualquier momento.
func _style_warnings() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"telegraphs"):
		var warning := node as Telegraph
		if warning == null or _warnings.has(warning.get_instance_id()):
			continue
		warning._material.set_shader_parameter("base_color", style.telegraph_base)
		warning._material.set_shader_parameter("fill_color", style.telegraph_fill)
		_warnings[warning.get_instance_id()] = true
	# Lo que ya no existe se olvida cada tanto.
	if Engine.get_process_frames() % 120 == 0:
		for changed: Dictionary in [_styled, _warnings]:
			for id: int in changed.keys():
				if not is_instance_id_valid(id):
					changed.erase(id)


func _restore() -> void:
	for id: int in _styled:
		var mesh := instance_from_id(id) as MeshInstance3D
		if mesh != null:
			_restore_mesh(mesh)
	for id: int in _warnings:
		var warning := instance_from_id(id) as Telegraph
		if warning != null:
			# null = el color de siempre, el del shader.
			warning._material.set_shader_parameter("base_color", null)
			warning._material.set_shader_parameter("fill_color", null)
	_styled.clear()
	_warnings.clear()
	_skins.clear()


func _restore_mesh(mesh: MeshInstance3D) -> void:
	for surface: int in range(-1, mesh.mesh.get_surface_count() if mesh.mesh != null else 0):
		var key: StringName = _meta_key(surface)
		if mesh.has_meta(key):
			_set_material(mesh, surface, mesh.get_meta(key))
			mesh.remove_meta(key)
