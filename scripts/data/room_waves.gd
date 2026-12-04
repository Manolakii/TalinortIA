class_name RoomWaves
extends Resource
## Oleadas de una sala de combate (GDD, Tipos de sala: 2 o 3 oleadas).
## Cada oleada es un texto fácil de editar: "id:cantidad" o "id:cantidad:élites", separados
## por coma. Ejemplo: "talinorteano_cegado:5, soldado_agucci:2:1" = 5 cegados y 2 soldados,
## de los cuales 1 es élite. Las cantidades son de 1 jugador en Normal; se escalan solas.

@export var room_name: String = "Sala de combate"
@export var waves: Array[String] = []
## Pausa antes de cada oleada.
@export var wave_delay: float = 1.5
## Zona donde aparecen los enemigos (centrada en la sala) y distancia mínima a los jugadores.
@export var spawn_area: Vector2 = Vector2(42.0, 26.0)
@export var min_spawn_distance: float = 9.0

@export_group("Estilo Hades (pedido del grupo, 2026-12-03)")
## La primera tanda ya está en la sala, en grupos ("puestos"), esperando. Las siguientes llegan
## caminando desde los bordes de la sala (nunca aparecen de la nada).
@export var first_wave_waits: bool = true
## Cuántos enemigos por puesto, más o menos.
@export var per_camp: int = 3
## Distancia mínima entre puestos.
@export var camp_spacing: float = 8.0
## Los puestos quedan a la vista al entrar: a lo sumo a esta distancia del grupo.
@export var camp_max_distance: float = 12.5
## Se despiertan si un jugador se acerca a esta distancia...
@export var alert_radius: float = 8.0
## ...y despiertan a los de su mismo grupo (2026-12-03, pedido del grupo: los demás se despiertan
## cuando te los cruzás o les pegás, no todos de golpe).
@export var group_alert_radius: float = 5.0
## Si es mayor a 0, cuando se despierta el primero el resto de la sala se suma después de este
## tiempo. Apagado por pedido del grupo (2026-12-03).
@export var alert_all_after: float = 0.0


class Entry:
	var enemy_id: StringName
	var count: int
	var elites: int


## Convierte una oleada de texto en entradas.
static func parse_wave(text: String) -> Array[Entry]:
	var result: Array[Entry] = []
	for part: String in text.split(",", false):
		var fields: PackedStringArray = part.strip_edges().split(":")
		if fields.size() < 2:
			continue
		var entry := Entry.new()
		entry.enemy_id = StringName(fields[0].strip_edges())
		entry.count = int(fields[1])
		entry.elites = clampi(int(fields[2]) if fields.size() > 2 else 0, 0, entry.count)
		result.append(entry)
	return result
