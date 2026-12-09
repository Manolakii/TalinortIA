extends SceneTree
## Arma las salas hechas a mano del Stage 1 (elegidas por el grupo, 2026-12-03) y las guarda en
## scenes/rooms/hand/. Uso: godot --headless --path . -s tools/rooms/generar_salas.gd
## Coordenadas de la sala: x de -23,6 a 23,6 y z de -15,6 (norte, puertas) a 15,6 (sur, entrada).
## Dejar libres la entrada (x -4..4, z 8..15) y las puertas (x -11..11, z -15..-10).
##
## Piezas: ["rock", x, z, ancho, alto, fondo] · ["wall", estilo, x, z, ancho, alto, fondo]
##   ["zone", tipo, x, z, ancho, fondo, [puentes o islas], radio] · ["prop", tipo, x, z]
##   ["event", tipo, x, z, {parámetros}] · ["post", tipo, x, z, cuántos, prefiere, mira°]
##   ["arrive", x, z] · ["vase", x, z] · ["model", nombre, x, z, escala, giro°]
##   ["stall", x, z] (puesto que se rompe) · ["web", x, z, radio] (telaraña que frena y se rompe)

const OUT := "res://scenes/rooms/hand/"
const KAYKIT := {"tent": "res://assets/models/kaykit/props/tent.gltf",
		"barrel": "res://assets/models/kaykit/props/barrel.gltf",
		"crate": "res://assets/models/kaykit/props/crate_A_big.gltf",
		"crate_small": "res://assets/models/kaykit/props/crate_B_small.gltf",
		"lumber": "res://assets/models/kaykit/props/resource_lumber.gltf",
		"wheelbarrow": "res://assets/models/kaykit/props/wheelbarrow.gltf",
		"sack": "res://assets/models/kaykit/props/sack.gltf",
		"weaponrack": "res://assets/models/kaykit/props/weaponrack.gltf"}
const SIDE_ARRIVALS := [["arrive", -23.0, -6.0], ["arrive", 23.0, -6.0], ["arrive", -20.0, -15.0], ["arrive", 20.0, -15.0]]

var ROOMS: Array = [
	# ---------- 1-1 Llanuras Gronk ----------
	{"id": "1_abrevadero", "name": "Abrevadero Gronk", "scenario": 0, "parts": [
		# Charcos bajitos repartidos (2026-12-09, pedido del grupo: antes era un oasis hondo donde el
		# jugador se quedaba parado y los enemigos no entraban). Frenan a todos por igual.
		["zone", "ford", 0.0, -1.0, 0, 0, [], 3.5], ["zone", "ford", -11.0, 6.5, 0, 0, [], 2.2],
		["zone", "ford", 10.0, -11.0, 0, 0, [], 2.4], ["zone", "ford", -4.0, -11.5, 0, 0, [], 2.0],
		["zone", "ford", 7.0, 9.5, 0, 0, [], 2.0],
		["post", "sleep", -8.0, -2.0, 1, "gronk", 90.0], ["post", "sleep", 8.0, -3.0, 1, "gronk", -90.0],
		["post", "camp", -15.0, -8.0, 3, "melee", 180.0], ["post", "camp", 15.0, -7.0, 3, "any", 180.0],
		["post", "guard", 13.0, 5.0, 2, "ranged", 180.0],
		["rock", -18.0, 7.0, 3.0, 1.6, 3.0], ["rock", 19.0, 10.0, 2.6, 1.4, 2.6], ["rock", -6.0, 5.0, 1.8, 1.2, 1.8],
		["vase", -20.0, 12.0], ["vase", 20.0, 13.0], ["vase", -12.0, -12.0], ["vase", 18.0, -12.0], ["vase", 6.0, 6.0], ["vase", -14.0, 1.0]]},
	{"id": "1_pastizal", "name": "Pastizal alto", "scenario": 0, "parts": [
		["zone", "grass", -12.0, -2.0, 14.0, 10.0], ["zone", "grass", 12.0, -2.0, 14.0, 10.0],
		["post", "ambush", -12.0, -2.0, 3, "melee", 180.0], ["post", "ambush", 12.0, -1.0, 3, "melee", 180.0],
		["rock", -4.0, -7.0, 2.4, 1.0, 1.6], ["rock", 0.0, -7.0, 2.4, 1.0, 1.6], ["rock", 4.0, -7.0, 2.4, 1.0, 1.6],
		["post", "perch", 0.0, -9.0, 3, "ranged", 180.0],
		["rock", -20.0, 9.0, 2.6, 1.4, 2.6], ["rock", 20.0, 9.0, 2.6, 1.4, 2.6],
		["vase", -20.0, 13.0], ["vase", 20.0, 13.0], ["vase", -18.0, -12.0], ["vase", 18.0, -12.0], ["vase", 7.0, 5.0], ["vase", -7.0, 5.0]]},
	{"id": "1_arroyo", "name": "Paso del arroyo", "scenario": 0, "parts": [
		["zone", "water", 0.0, 0.0, 47.2, 4.0, [Rect2(-14.0, -2.5, 4.0, 5.0), Rect2(10.0, -2.5, 4.0, 5.0)]],
		["post", "guard", -12.0, -4.5, 2, "melee", 180.0], ["post", "guard", 12.0, -4.5, 2, "melee", 180.0],
		["post", "perch", -17.0, -10.0, 2, "ranged", 180.0], ["post", "perch", 17.0, -10.0, 2, "ranged", 180.0],
		["post", "camp", 0.0, -7.0, 3, "any", 180.0],
		["rock", -17.0, 8.0, 3.0, 1.6, 3.0], ["rock", 17.0, 10.0, 2.6, 1.4, 2.6], ["rock", -5.0, -9.0, 1.6, 1.0, 1.6],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -21.0, -13.0], ["vase", 21.0, -13.0], ["vase", -8.0, 6.0], ["vase", 8.0, 6.0]]},
	{"id": "1_piedras", "name": "Piedras paradas", "scenario": 0, "parts": [
		["rock", 0.0, -9.5, 1.6, 3.4, 1.6], ["rock", 7.5, -6.5, 1.6, 3.4, 1.6], ["rock", 9.5, 0.5, 1.6, 3.4, 1.6],
		["rock", 5.0, 6.0, 1.6, 3.4, 1.6], ["rock", -5.0, 6.0, 1.6, 3.4, 1.6], ["rock", -9.5, 0.5, 1.6, 3.4, 1.6],
		["rock", -7.5, -6.5, 1.6, 3.4, 1.6],
		["post", "perch", 9.0, -8.5, 1, "ranged", 180.0], ["post", "perch", -9.0, -8.5, 1, "ranged", 180.0],
		["post", "perch", 12.0, 2.0, 1, "ranged", -90.0], ["post", "perch", -12.0, 2.0, 1, "ranged", 90.0],
		["post", "camp", 0.0, -1.5, 3, "melee", 180.0],
		["vase", -18.0, 10.0], ["vase", 18.0, 10.0], ["vase", -18.0, -12.0], ["vase", 18.0, -12.0], ["vase", 0.0, 3.0], ["vase", 14.0, -4.0]]},
	{"id": "1_lodazal", "name": "Lodazal", "scenario": 0, "parts": [
		["zone", "mud", 0.0, -2.0, 44.0, 16.0, [Rect2(-19.0, -7.0, 8.0, 6.0), Rect2(11.0, -7.0, 8.0, 6.0), Rect2(-4.0, 0.0, 8.0, 4.0)]],
		["post", "camp", -15.0, -4.0, 3, "melee", 180.0], ["post", "camp", 15.0, -4.0, 3, "any", 180.0],
		["post", "guard", 0.0, 2.0, 2, "ranged", 180.0],
		["rock", -20.0, 9.0, 2.6, 1.4, 2.6], ["rock", 20.0, 9.0, 2.6, 1.4, 2.6],
		["vase", -21.0, 13.0], ["vase", 21.0, 13.0], ["vase", -15.0, -5.0], ["vase", 15.0, -5.0], ["vase", -9.0, 9.0], ["vase", 9.0, 9.0]]},
	{"id": "1_carreta", "name": "Carreta saqueada", "scenario": 0, "parts": [
		["wall", "wood", 0.0, -3.0, 5.0, 1.4, 2.6], ["model", "wheelbarrow", 3.8, -0.5, 4.0, 30.0],
		["model", "crate", -3.5, -0.5, 4.0, 10.0], ["model", "crate_small", -5.0, -5.5, 4.0, -20.0],
		["model", "sack", 4.5, -6.0, 4.0, 40.0], ["model", "barrel", -5.5, 1.0, 4.0, 0.0],
		["post", "camp", 0.0, 1.5, 2, "melee", 180.0], ["post", "camp", 0.0, -7.0, 2, "melee", 180.0],
		["post", "guard", -14.0, -7.0, 2, "any", 180.0],
		["post", "guard", 14.0, -7.0, 2, "ranged", 180.0],
		["rock", -19.0, 8.0, 2.6, 1.4, 2.6], ["rock", 19.0, 9.0, 2.6, 1.4, 2.6],
		["vase", -2.0, 1.5], ["vase", 2.0, 1.5], ["vase", 6.5, -3.0], ["vase", -6.5, -3.0], ["vase", -20.0, -12.0], ["vase", 20.0, -12.0]]},
	# Salas nuevas (2026-12-09, aprobadas por el grupo).
	{"id": "1_cementerio", "name": "Cementerio de Gronks", "scenario": 0, "parts": [
		["wall", "bones", -12.0, -4.0, 7.0, 1.8, 2.4], ["wall", "bones", 11.0, -6.0, 6.0, 1.6, 2.2],
		["wall", "bones", 15.0, 5.0, 2.2, 1.6, 6.0], ["wall", "bones", -17.0, 7.0, 5.0, 1.4, 2.0],
		["wall", "bones", 2.0, -2.0, 4.0, 1.2, 1.8],
		["post", "sleep", -12.0, -0.8, 1, "gronk", 90.0], ["post", "sleep", 11.0, -9.0, 1, "gronk", 180.0],
		["post", "camp", -1.0, -6.5, 3, "melee", 180.0], ["post", "guard", -18.0, -9.0, 2, "ranged", 180.0],
		["post", "camp", 18.0, -1.0, 2, "any", 180.0],
		["rock", -7.0, 7.0, 1.8, 1.2, 1.8], ["rock", 8.0, 8.0, 1.6, 1.0, 1.6],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -20.0, -13.0], ["vase", 20.0, -13.0], ["vase", 6.0, 2.0], ["vase", -14.0, 2.0]]},
	{"id": "1_corral", "name": "Corral roto", "scenario": 0, "parts": [
		["wall", "fence", -9.0, -8.0, 10.0, 1.4, 0.4], ["wall", "fence", 9.0, -8.0, 10.0, 1.4, 0.4],
		["wall", "fence", -10.0, 4.0, 8.0, 1.4, 0.4], ["wall", "fence", 10.0, 4.0, 8.0, 1.4, 0.4],
		["wall", "fence", -14.0, -4.5, 0.4, 1.4, 6.0], ["wall", "fence", 14.0, -1.0, 0.4, 1.4, 6.0],
		["wall", "fence", -5.0, -3.0, 0.4, 1.4, 6.0], ["wall", "fence", 5.0, -1.0, 0.4, 1.4, 6.0],
		["post", "camp", -9.5, -3.0, 2, "gronk", 180.0], ["post", "camp", 9.5, -3.5, 2, "gronk", 180.0],
		["post", "guard", 0.0, -4.0, 3, "melee", 180.0],
		["post", "perch", -19.0, -11.0, 2, "ranged", 180.0], ["post", "perch", 19.0, -11.0, 2, "ranged", 180.0],
		["model", "sack", -17.0, 6.0, 4.0, 30.0], ["model", "crate", 18.0, 7.0, 4.0, -15.0], ["model", "lumber", -19.0, -3.0, 4.0, 80.0],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -12.0, -6.0], ["vase", 12.0, 2.0], ["vase", -20.0, -13.0], ["vase", 8.0, 8.0]]},
	# ---------- 1-2 Ruinas de Ciudad Derrumbe ----------
	{"id": "2_plaza", "name": "Plaza derrumbada", "scenario": 1, "parts": [
		["wall", "low", -17.0, -8.0, 12.0, 1.0, 0.8], ["wall", "low", 17.0, -8.0, 12.0, 1.0, 0.8],
		["post", "perch", -17.0, -11.5, 2, "ranged", 180.0], ["post", "perch", 17.0, -11.5, 2, "ranged", 180.0],
		["zone", "water", 0.0, -1.0, 0, 0, [], 2.6],
		["post", "guard", 0.0, -1.0, 3, "melee", 180.0],
		["rock", -9.0, 3.0, 1.6, 2.8, 1.6], ["rock", 9.0, 3.0, 1.6, 2.8, 1.6], ["rock", -9.0, -5.0, 1.6, 2.8, 1.6], ["rock", 9.0, -5.0, 1.6, 2.8, 1.6],
		["wall", "ruin", -18.0, 6.0, 6.0, 1.6, 1.0], ["wall", "ruin", 18.0, 6.0, 6.0, 1.6, 1.0],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -13.0, 0.0], ["vase", 13.0, 0.0], ["vase", -5.0, 8.0], ["vase", 5.0, 8.0]]},
	{"id": "2_calle", "name": "Calle en L", "scenario": 1, "parts": [
		["wall", "house", -17.8, -7.0, 11.6, 4.0, 17.0], ["wall", "house", 17.8, 6.0, 11.6, 4.0, 19.0],
		["wall", "ruin", 6.0, -5.0, 5.0, 1.4, 1.0], ["model", "crate", 9.5, -5.0, 4.0, 0.0],
		["post", "perch", 6.0, -8.0, 3, "ranged", 180.0], ["post", "camp", -6.0, -1.0, 3, "melee", 180.0],
		["post", "guard", 16.0, -10.0, 2, "any", 180.0],
		["rock", -4.0, 6.0, 1.6, 1.2, 1.6], ["rock", 6.0, 2.0, 1.6, 1.2, 1.6],
		["vase", -10.0, 12.0], ["vase", 10.0, 12.0], ["vase", -9.0, -12.0], ["vase", 20.0, -13.0], ["vase", 0.0, -3.0], ["vase", -10.0, 4.0]],
		"arrivals": [["arrive", 23.0, -12.0], ["arrive", -10.0, -15.0], ["arrive", -23.0, 10.0]]},
	{"id": "2_torre", "name": "Torre que se cae", "scenario": 1, "parts": [
		["event", "tower", -4.0, -3.0, {"height": 10.0, "fall_dir": Vector3(1, 0, 0), "fall_delay": 8.0}],
		["post", "camp", -15.0, -6.0, 3, "melee", 180.0], ["post", "camp", 14.0, -7.0, 3, "any", 180.0],
		["post", "guard", 9.0, 4.0, 2, "melee", 180.0], ["post", "perch", -17.0, -11.0, 2, "ranged", 180.0],
		["wall", "ruin", -20.0, 3.0, 5.0, 1.6, 1.0], ["wall", "ruin", 20.0, -1.0, 1.0, 1.6, 5.0],
		["rock", 3.0, 8.0, 1.6, 1.2, 1.6],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -12.0, 5.0], ["vase", 13.0, 0.0], ["vase", -20.0, -13.0], ["vase", 20.0, -13.0]]},
	{"id": "2_campamento", "name": "Campamento Agucci", "scenario": 1, "parts": [
		["wall", "palisade", -13.0, -3.0, 12.0, 2.2, 0.6], ["wall", "palisade", 13.0, -3.0, 12.0, 2.2, 0.6],
		["model", "tent", -15.0, -10.0, 4.5, 0.0], ["model", "tent", 15.0, -10.0, 4.5, 0.0],
		["model", "weaponrack", -8.0, -9.0, 4.0, 0.0], ["model", "barrel", 8.0, -9.0, 4.0, 0.0],
		["post", "camp", -13.0, -7.0, 2, "melee", 180.0], ["post", "camp", 13.0, -7.0, 2, "ranged", 180.0],
		["post", "guard", 0.0, -7.5, 1, "support", 180.0], ["post", "camp", 0.0, 2.0, 3, "melee", 180.0],
		["vase", -20.0, 10.0], ["vase", 20.0, 10.0], ["vase", -6.0, -6.0], ["vase", 6.0, -6.0], ["vase", -20.0, -6.0], ["vase", 20.0, -6.0]],
		"arrivals": [["arrive", -15.0, -10.0], ["arrive", 15.0, -10.0], ["arrive", 0.0, -15.0]]},
	{"id": "2_pozo", "name": "Pozo sin fondo", "scenario": 1, "parts": [
		["zone", "void", 0.0, -1.0, 0, 0, [], 7.0],
		["post", "camp", -12.0, -5.0, 3, "melee", 90.0], ["post", "camp", 12.0, -5.0, 3, "any", -90.0],
		["post", "perch", 0.0, -11.0, 2, "ranged", 180.0], ["post", "guard", -12.0, 6.0, 2, "melee", 180.0],
		["wall", "ruin", -20.0, -10.0, 6.0, 1.6, 1.0], ["wall", "ruin", 20.0, 7.0, 6.0, 1.6, 1.0],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -18.0, 0.0], ["vase", 18.0, 0.0], ["vase", 9.0, 8.0], ["vase", -9.0, -11.0]]},
	{"id": "2_estatua", "name": "Estatua del Líder Supremo", "scenario": 1, "parts": [
		["rock", -6.0, -5.0, 6.0, 2.6, 3.2], ["rock", 3.0, -1.0, 4.0, 3.0, 4.0], ["rock", 12.0, -7.0, 3.0, 2.0, 3.0],
		["rock", -12.0, 4.0, 4.0, 1.6, 3.0], ["rock", 6.0, 6.0, 2.0, 1.2, 2.0],
		["model", "lumber", -2.0, -9.0, 4.0, 20.0], ["model", "wheelbarrow", 6.0, -9.0, 4.0, -30.0],
		["post", "camp", -2.0, -8.5, 3, "melee", 180.0], ["post", "perch", 15.0, 0.0, 2, "ranged", 180.0],
		["post", "camp", -15.0, -4.0, 3, "any", 180.0],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -20.0, -12.0], ["vase", 20.0, -12.0], ["vase", 0.0, 5.0], ["vase", 10.0, 3.0]]},
	{"id": "2_mercado", "name": "Mercado abandonado", "scenario": 1, "parts": [
		["stall", -12.0, -6.0], ["stall", -12.0, 1.0], ["stall", 12.0, -6.0], ["stall", 12.0, 1.0],
		["stall", -5.5, -6.5], ["stall", 5.5, -6.5],
		["wall", "house", -19.8, -10.0, 7.6, 4.0, 6.0], ["wall", "ruin", 19.0, 8.0, 6.0, 1.6, 1.0],
		["post", "camp", 0.0, -3.0, 3, "melee", 180.0], ["post", "guard", -12.0, -2.5, 2, "any", 90.0],
		["post", "guard", 12.0, -2.5, 2, "ranged", -90.0], ["post", "perch", 18.0, -12.0, 2, "ranged", 180.0],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", 20.0, -4.0], ["vase", -20.0, 4.0], ["vase", 6.0, 6.0], ["vase", -6.0, 6.0]]},
	{"id": "2_puente", "name": "Puente de piedra caído", "scenario": 1, "parts": [
		["zone", "void", 0.0, -2.0, 47.2, 6.0, [Rect2(-23.6, -5.5, 6.0, 7.0), Rect2(17.6, -5.5, 6.0, 7.0)]],
		["wall", "ruin", 0.0, -5.8, 6.0, 1.2, 1.0], ["wall", "ruin", 0.0, 1.8, 6.0, 1.2, 1.0],
		["post", "perch", 0.0, -8.5, 3, "ranged", 180.0], ["post", "camp", -12.0, -9.0, 3, "melee", 180.0],
		["post", "camp", 12.0, -9.0, 2, "any", 180.0], ["post", "guard", -12.0, 5.0, 2, "melee", 180.0],
		["rock", 12.0, 7.0, 1.8, 1.4, 1.8], ["rock", -18.0, -12.0, 2.0, 1.4, 2.0],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -14.0, -13.0], ["vase", 14.0, -13.0], ["vase", 7.0, 5.0], ["vase", -7.0, 5.0]],
		"arrivals": [["arrive", -21.0, -13.0], ["arrive", 21.0, -13.0], ["arrive", 0.0, -15.0]]},
	# ---------- 1-3 Bosque Tuerto ----------
	{"id": "3_vigias", "name": "Árboles vigías", "scenario": 2, "parts": [
		["prop", "watch_tree", -12.0, -4.0], ["prop", "watch_tree", 12.0, -4.0], ["prop", "watch_tree", 0.0, 1.5],
		["wall", "tree", -7.0, -10.0, 1.4, 4.0, 1.4], ["wall", "tree", 17.0, 4.0, 1.4, 4.0, 1.4],
		["wall", "tree", -18.0, 5.0, 1.4, 4.0, 1.4], ["wall", "tree", 6.0, 7.0, 1.4, 4.0, 1.4],
		["post", "camp", -5.0, -7.5, 3, "melee", 180.0], ["post", "guard", 14.0, -10.0, 2, "ranged", 180.0],
		["post", "ambush", -17.0, -1.0, 2, "melee", 90.0],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -20.0, -12.0], ["vase", 20.0, -12.0], ["vase", 9.0, 2.0], ["vase", -9.0, 2.0]]},
	{"id": "3_sendero", "name": "Sendero del Bosque", "scenario": 2, "parts": [
		["wall", "roots", -14.3, 9.6, 18.6, 3.0, 12.0], ["wall", "roots", 14.3, 1.0, 18.6, 3.0, 12.0],
		["wall", "roots", -17.0, -11.0, 13.2, 3.0, 9.2],
		["post", "camp", -14.0, -1.0, 3, "melee", 90.0], ["post", "guard", 0.0, -3.0, 2, "ranged", 180.0],
		["post", "sleep", 16.0, -11.0, 1, "gronk", 180.0], ["post", "camp", 4.0, -9.0, 2, "any", 180.0],
		["vase", -6.0, 12.0], ["vase", 7.0, 12.0], ["vase", -20.0, -3.0], ["vase", 20.0, -13.0], ["vase", 5.0, 3.0], ["vase", -2.0, -12.0]],
		"arrivals": [["arrive", 23.0, -12.0], ["arrive", -23.0, -2.0], ["arrive", 0.0, -15.0]]},
	{"id": "3_barranco", "name": "Barranco del puente", "scenario": 2, "parts": [
		["zone", "void", 0.0, -0.5, 47.2, 7.0, [Rect2(-2.5, -4.5, 5.0, 8.0)]],
		["post", "guard", 0.0, -7.5, 2, "melee", 180.0], ["post", "camp", -14.0, -9.0, 3, "any", 180.0],
		["post", "perch", 14.0, -9.0, 2, "ranged", 180.0], ["post", "guard", -15.0, 7.0, 2, "melee", 180.0],
		["wall", "tree", 18.0, 8.0, 1.4, 4.0, 1.4], ["wall", "tree", -20.0, -13.0, 1.4, 4.0, 1.4],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -20.0, -9.0], ["vase", 20.0, -12.0], ["vase", 8.0, 6.0], ["vase", -8.0, 6.0]]},
	{"id": "3_vado", "name": "Vado con troncos", "scenario": 2, "parts": [
		["zone", "ford", 0.0, -1.0, 47.2, 8.0],
		["event", "logs", 0.0, -1.0, {"river": Rect2(-23.6, -5.0, 47.2, 8.0)}],
		["post", "camp", -12.0, -9.0, 3, "melee", 180.0], ["post", "perch", 12.0, -9.0, 3, "ranged", 180.0],
		["post", "guard", -15.0, 6.0, 2, "any", 180.0],
		["wall", "tree", -20.0, 9.0, 1.4, 4.0, 1.4], ["wall", "tree", 19.0, 10.0, 1.4, 4.0, 1.4],
		["vase", -21.0, 13.0], ["vase", 21.0, 13.0], ["vase", -20.0, -13.0], ["vase", 20.0, -13.0], ["vase", 8.0, 6.0], ["vase", -4.0, -9.0]]},
	{"id": "3_refugio", "name": "Refugio de Pipo", "scenario": 2, "parts": [
		["model", "tent", -10.0, -9.0, 4.5, 20.0], ["model", "tent", 0.0, -11.0, 4.5, 0.0], ["model", "tent", 11.0, -9.0, 4.5, -20.0],
		["event", "refugees", 0.0, -5.0, {"refugees": 4}],
		["post", "fight", -4.0, -3.0, 3, "melee", 90.0], ["post", "fight", 5.0, -6.0, 2, "melee", -90.0],
		["post", "guard", -16.0, -2.0, 2, "ranged", 180.0], ["post", "camp", 16.0, -3.0, 2, "any", 180.0],
		["wall", "tree", -20.0, 8.0, 1.4, 4.0, 1.4], ["wall", "tree", 20.0, 9.0, 1.4, 4.0, 1.4],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -20.0, -13.0], ["vase", 20.0, -13.0], ["vase", 8.0, 5.0], ["vase", -8.0, 5.0]]},
	{"id": "3_hongos", "name": "Hongos explosivos", "scenario": 2, "parts": [
		["prop", "mushroom", -10.0, -6.0], ["prop", "mushroom", -6.0, 2.0], ["prop", "mushroom", 4.0, -2.0],
		["prop", "mushroom", 11.0, -7.0], ["prop", "mushroom", 14.0, 3.0], ["prop", "mushroom", -16.0, -1.0],
		["prop", "mushroom", 0.0, -8.0],
		["post", "camp", -9.0, -3.0, 3, "melee", 180.0], ["post", "camp", 9.0, -4.0, 3, "any", 180.0],
		["post", "perch", 0.0, -10.5, 2, "ranged", 180.0],
		["wall", "tree", -20.0, 8.0, 1.4, 4.0, 1.4], ["wall", "tree", 20.0, 9.0, 1.4, 4.0, 1.4],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -20.0, -13.0], ["vase", 20.0, -13.0], ["vase", 8.0, 6.0], ["vase", -8.0, 8.0]]},
	{"id": "3_lianas", "name": "Puente de lianas", "scenario": 2, "parts": [
		["zone", "void", 0.0, -2.0, 47.2, 10.0, [Rect2(-1.5, -7.5, 3.0, 11.0), Rect2(-19.0, -4.0, 8.0, 7.5), Rect2(11.0, -4.0, 8.0, 7.5)]],
		["post", "perch", -15.0, -2.0, 2, "ranged", 180.0], ["post", "perch", 15.0, -2.0, 2, "ranged", 180.0],
		["post", "guard", -6.0, -10.0, 2, "melee", 180.0], ["post", "sleep", 8.0, -10.0, 1, "gronk", 180.0],
		["post", "camp", -14.0, 8.0, 2, "melee", 180.0],
		["wall", "tree", 19.0, 9.0, 1.4, 4.0, 1.4], ["wall", "tree", -21.0, -12.0, 1.4, 4.0, 1.4],
		["vase", -21.0, 13.0], ["vase", 21.0, 13.0], ["vase", -15.0, -3.0], ["vase", 15.0, -3.0], ["vase", 8.0, 8.0], ["vase", -20.0, -9.0]]},
	{"id": "3_claro", "name": "Claro del ojo", "scenario": 2, "parts": [
		["prop", "giant_eye", 0.0, -5.0],
		["wall", "tree", -10.0, -2.0, 1.4, 4.0, 1.4], ["prop", "shade", -10.0, -2.0],
		["wall", "tree", 10.0, -2.0, 1.4, 4.0, 1.4], ["prop", "shade", 10.0, -2.0],
		["wall", "tree", -6.0, 5.5, 1.4, 4.0, 1.4], ["prop", "shade", -6.0, 5.5],
		["wall", "tree", 6.5, 5.0, 1.4, 4.0, 1.4], ["prop", "shade", 6.5, 5.0],
		["wall", "tree", -16.0, -9.0, 1.4, 4.0, 1.4], ["prop", "shade", -16.0, -9.0],
		["wall", "tree", 16.0, -9.0, 1.4, 4.0, 1.4], ["prop", "shade", 16.0, -9.0],
		["post", "camp", -15.0, -3.0, 3, "melee", 180.0], ["post", "camp", 15.0, -3.0, 3, "any", 180.0],
		["post", "guard", 0.0, 0.5, 2, "ranged", 180.0],
		["vase", -21.0, 12.0], ["vase", 21.0, 12.0], ["vase", -20.0, -13.0], ["vase", 20.0, -13.0], ["vase", 12.0, 8.0], ["vase", -12.0, 8.0]]},
	{"id": "3_telaranas", "name": "Telarañas", "scenario": 2, "parts": [
		["web", -10.0, -4.0, 3.2], ["web", 8.0, -6.0, 3.0], ["web", 0.0, 1.5, 2.6], ["web", -15.0, 6.0, 2.8],
		["web", 15.0, 4.0, 3.0], ["web", 18.0, -10.0, 2.5],
		["wall", "tree", -20.0, -3.0, 1.4, 4.0, 1.4], ["wall", "tree", 4.0, -10.0, 1.4, 4.0, 1.4],
		["wall", "tree", 20.0, 9.0, 1.4, 4.0, 1.4], ["wall", "tree", -6.0, 8.0, 1.4, 4.0, 1.4],
		["post", "camp", -10.0, -7.5, 3, "melee", 180.0], ["post", "perch", -2.0, -8.5, 2, "ranged", 180.0],
		["post", "camp", 13.0, -1.5, 3, "any", 180.0], ["post", "guard", -17.0, -9.0, 2, "melee", 180.0],
		["vase", -21.0, 12.0], ["vase", 21.0, 13.0], ["vase", -20.0, -13.0], ["vase", 21.0, -2.0], ["vase", 8.0, 7.0], ["vase", -12.0, 1.0]]},
]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for room: Dictionary in ROOMS:
		var scene: Node3D = _build(room)
		var packed := PackedScene.new()
		var err: int = packed.pack(scene)
		if err != OK:
			push_error("No se pudo armar %s" % room["id"])
			continue
		ResourceSaver.save(packed, OUT + room["id"] + ".tscn")
		scene.free()
		print("sala ", room["id"])
	quit()


func _build(room: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "RoomTemplate"
	root.set_script(load("res://scripts/rooms/room_template.gd"))
	root.set("template_name", room["name"])
	root.set("hand_made", true)
	var groups := {}
	for group_name: String in ["Rocks", "Features", "Posts", "Arrivals", "VaseSpots", "FeatureSpots"]:
		var holder := Node3D.new()
		holder.name = group_name
		root.add_child(holder)
		holder.owner = root
		groups[group_name] = holder
	var arrivals: Array = room.get("arrivals", SIDE_ARRIVALS)
	for part: Array in room["parts"] + arrivals:
		var node: Node3D = _part(part)
		if node == null:
			continue
		var holder: Node3D = groups[_group_for(part[0])]
		holder.add_child(node, true)
		node.owner = root
	# Lugares para cofres y eventos (por si la sala la usa otro tipo): en las esquinas libres.
	for spot: Vector3 in [Vector3(-19, 0, 12), Vector3(19, 0, 12), Vector3(-19, 0, -12), Vector3(19, 0, -12)]:
		var marker := Marker3D.new()
		groups["FeatureSpots"].add_child(marker, true)
		marker.owner = root
		marker.position = spot
	return root


func _group_for(kind: String) -> String:
	match kind:
		"rock": return "Rocks"
		"stall": return "Rocks"
		"post": return "Posts"
		"arrive": return "Arrivals"
		"vase": return "VaseSpots"
	return "Features"


func _part(part: Array) -> Node3D:
	match part[0]:
		"stall":
			var stall := StaticBody3D.new()
			stall.set_script(load("res://scripts/rooms/features/room_stall.gd"))
			stall.position = Vector3(part[1], 0, part[2])
			return stall
		"web":
			var web := Node3D.new()
			web.set_script(load("res://scripts/rooms/features/room_web.gd"))
			web.position = Vector3(part[1], 0, part[2])
			web.set("radius", part[3])
			return web
		"rock":
			var rock := StaticBody3D.new()
			rock.set_script(load("res://scripts/rooms/rock_prop.gd"))
			rock.position = Vector3(part[1], 0, part[2])
			rock.set("size", Vector3(part[3], part[4], part[5]))
			return rock
		"wall":
			var wall := StaticBody3D.new()
			wall.set_script(load("res://scripts/rooms/features/room_wall.gd"))
			wall.position = Vector3(part[2], 0, part[3])
			wall.set("style", StringName(part[1]))
			wall.set("size", Vector3(part[4], part[5], part[6]))
			return wall
		"zone":
			var zone := Node3D.new()
			zone.set_script(load("res://scripts/rooms/features/room_zone.gd"))
			zone.position = Vector3(part[2], 0, part[3])
			zone.set("kind", StringName(part[1]))
			zone.set("size", Vector2(part[4], part[5]))
			if part.size() > 6:
				var rects: Array[Rect2] = []
				rects.assign(part[6])
				zone.set("bridges", rects)
			if part.size() > 7:
				zone.set("radius", part[7])
			return zone
		"prop":
			var prop := Node3D.new()
			prop.set_script(load("res://scripts/rooms/features/room_prop.gd"))
			prop.position = Vector3(part[2], 0, part[3])
			prop.set("kind", StringName(part[1]))
			return prop
		"event":
			var event := Node3D.new()
			event.set_script(load("res://scripts/rooms/features/room_event_feature.gd"))
			event.position = Vector3(part[2], 0, part[3])
			event.set("kind", StringName(part[1]))
			for key: String in part[4]:
				event.set(key, part[4][key])
			return event
		"post":
			var post := Marker3D.new()
			post.set_script(load("res://scripts/rooms/room_post.gd"))
			post.position = Vector3(part[2], 0, part[3])
			post.set("kind", StringName(part[1]))
			post.set("size", part[4])
			post.set("prefer", StringName(part[5]))
			post.set("facing_deg", part[6])
			return post
		"arrive", "vase":
			var marker := Marker3D.new()
			marker.position = Vector3(part[1], 0, part[2])
			return marker
		"model":
			var scene := load(KAYKIT[part[1]]) as PackedScene
			var model: Node3D = scene.instantiate()
			model.position = Vector3(part[2], 0, part[3])
			model.scale = Vector3.ONE * part[4]
			model.rotation.y = deg_to_rad(part[5])
			return model
	return null
