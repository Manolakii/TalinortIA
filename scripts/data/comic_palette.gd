class_name ComicPalette
extends Resource
## Colores del estilo cómic en un lugar (2026-12-30): cada escenario del Stage 1, el boss y Birig Bamba
## tienen los suyos, en data/visual/palettes. Los materiales son los mismos en todos lados: acá solo
## cambian los colores. Colores reservados (GDD): nada de naranja vivo, violeta, verde agua ni dorado.

@export_group("Pasto")
@export var grass_deep: Color = Color(0.212, 0.28, 0.228)
@export var grass_mid: Color = Color(0.23, 0.3, 0.238)
@export var grass_high: Color = Color(0.254, 0.323, 0.247)
@export var grass_tip: Color = Color(0.44, 0.54, 0.34)
## Punta del pasto alto, el que esconde enemigos: se tiene que distinguir del resto.
@export var tall_grass_tip: Color = Color(0.6, 0.62, 0.33)
## Matas y flores: 1 = como en las Llanuras.
@export var grass_amount: float = 1.0
@export var flower_amount: float = 1.0
@export_group("Tierra")
@export var dirt_deep: Color = Color(0.298, 0.24, 0.188)
@export var dirt_mid: Color = Color(0.322, 0.26, 0.2)
@export var dirt_high: Color = Color(0.35, 0.284, 0.216)
## Más tierra (positivo) o más pasto (negativo).
@export_range(-0.5, 0.5) var dirt_bias: float = 0.0
## Lajas de calle vieja sobre la tierra (las Ruinas).
@export_range(0.0, 1.0) var paving: float = 0.0
@export var slab_color: Color = Color(0.4, 0.375, 0.335)
## Cuánto se ve el piso de más allá de las paredes.
@export_range(0.0, 1.0) var outside_shade: float = 0.45
@export_group("Árboles")
@export var leaf_dark: Color = Color(0.12, 0.2, 0.2)
@export var leaf_mid: Color = Color(0.19, 0.29, 0.22)
@export var leaf_light: Color = Color(0.33, 0.41, 0.25)
@export var wood: Color = Color(0.32, 0.25, 0.18)
@export var wood_edge: Color = Color(0.46, 0.37, 0.26)
@export_group("Piedra")
@export var rock: Color = Color(0.385, 0.39, 0.345)
@export var rock_edge: Color = Color(0.56, 0.56, 0.48)
@export var wall: Color = Color(0.315, 0.325, 0.29)
@export var wall_edge: Color = Color(0.5, 0.5, 0.43)
@export var moss: Color = Color(0.25, 0.32, 0.24)
@export_range(0.0, 1.0) var moss_amount: float = 0.35
@export_group("Construcciones")
## Se multiplica por el color de cercos, casas, puentes y demás.
@export var piece_tint: Color = Color(0.86, 0.87, 0.86)
@export var piece_saturation: float = 0.72
@export_group("Luz")
## Se multiplica por la luz de relleno (la de las sombras).
@export var ambient_tint: Color = Color.WHITE
## Cuánto sigue a la luz de día del lugar (LightPreset): 0 = la luz de las Llanuras.
@export_range(0.0, 1.0) var light_follow: float = 1.0


## Pinta los materiales compartidos. Solo se ve un lugar por vez.
func apply() -> void:
	for name: String in ["ground", "grass", "tall_grass", "flower"]:
		_paint(name, {"grass_deep": grass_deep, "grass_mid": grass_mid, "grass_high": grass_high})
	_paint("ground", {"dirt_deep": dirt_deep, "dirt_mid": dirt_mid, "dirt_high": dirt_high, "dirt_bias": dirt_bias,
			"paving": paving, "slab_color": slab_color})
	_paint("grass", {"tip_tint": grass_tip})
	_paint("tall_grass", {"tip_tint": tall_grass_tip})
	_paint("leaves", {"leaf_dark": leaf_dark, "leaf_mid": leaf_mid, "leaf_light": leaf_light})
	_paint("wood", {"base_color": wood, "edge_color": wood_edge, "moss_color": moss})
	_paint("rock", {"base_color": rock, "edge_color": rock_edge, "moss_color": moss, "moss_amount": moss_amount})
	_paint("wall", {"base_color": wall, "edge_color": wall_edge, "moss_color": moss, "moss_amount": moss_amount})
	_paint("pebble", {"base_color": rock.lerp(rock * 0.7, 0.5), "moss_color": moss})
	_paint("piece", {"piece_tint": piece_tint, "piece_saturation": piece_saturation, "moss_color": moss})
	_paint("pit", {"soil": dirt_high * 1.15, "stone": rock})


func _paint(material_name: String, values: Dictionary) -> void:
	for material: ShaderMaterial in ComicScenery.materials_of(material_name):
		for key: String in values:
			material.set_shader_parameter(key, values[key])
