# Estilo de la interfaz

*2026-11-29.* Rehacer todas las interfaces y elementos en pantalla, porque las actuales (cajas planas con borde de color) se ven genéricas. Este documento junta el estudio de los juegos de referencia, cómo bajarlo al lore y el plan para integrarlo.

**Dirección elegida por el grupo:** el cartel de arriba de la C (pergamino con placa de pizarra) y los paneles de la B (bronce grabado con gemas). Lo que muestra cada panel sale del kit de cada personaje y del arte del grupo, nunca de los bocetos.

## Qué hacen los juegos de referencia

| Juego | Qué tomar |
| --- | --- |
| **Hades** | Marcos pintados a mano con mucha personalidad, tipografía con carácter, íconos de bendiciones redondos con el color de cada dios. El HUD de combate es mínimo y va en las esquinas; lo cargado está en los menús. Los menús son parte del mundo (el espejo, el contrato). |
| **Ravenswatch** | Cuentos oscuros: marcos metálicos con ornamento, retrato del héroe en un marco redondo, habilidades en anillos. Barra abajo al centro, muy legible en co-op. |
| **Diablo III** | Materiales reales en la interfaz: piedra, hierro, cuero. Orbes de vida y recurso, huecos de habilidad con marco y número de atajo. Todo pesa y "es un objeto". |
| **Torchlight II** | La misma idea que Diablo pero más colorida y amable: bronce, engranajes, colores saturados. |
| **V Rising** | Gótico sobrio: barra de habilidades abajo al centro, marcos finos oscuros con un acento de color (rojo sangre). Mucho espacio negativo. |
| **Gunfire Reborn** | Estilizado y limpio: formas gruesas, íconos pintados de colores, números grandes y legibles, decoración tomada de la cultura del juego (sellos, pergaminos). Se lee de lejos. |

**Lo que comparten todos:**
- La interfaz está hecha de **materiales del mundo** (madera, metal, pergamino), no de rectángulos.
- Los marcos tienen **forma** (esquinas, remaches, adornos); los íconos tienen **marco propio**.
- La **tipografía tiene carácter**: una fuente para títulos y otra limpia para números y textos chicos.
- Mucha **jerarquía**: lo importante (vida, habilidades listas) grande y con brillo; lo secundario chico y apagado.
- Animación: los íconos "se encienden" al cargarse, la vida baja con un rastro, los números saltan.

## Bajarlo al lore

- **Talinorthland (partida, Stage 1):** madera tallada, piedra, soga y cuero, pintura tribal, hueso. Medio torcido y hecho a mano, como si lo hubiera armado la tribu. Cálido.
- **Birig Bamba (hub y tienda de Yole Sajor):** chapa, remaches y neón de cantina espacial; carteles atornillados.
- **Humor:** textos con la voz del juego, detalles graciosos (un parche, un clavo de más, una etiqueta de "se cayó de un camión" en la tienda).
- **Colores reservados (decidido, no cambian):** P1 azul, P2 rojo, P3 verde lima, P4 amarillo; naranja = avisos enemigos; violeta = sombra; verde agua = curación; dorado = oro y recompensa.

## Direcciones bocetadas (Higgsfield)

Bocetos del HUD de partida sobre una captura real, en `docs/referencias/ui/` (`hud_actual.jpg` es como se ve hoy):

| Boceto | Estilo |
| --- | --- |
| `hud_A_madera.jpg` | Madera tallada y piedra, atada con soga, glifos tribales y huesos. La más "Talinorthland" y la más distinta a lo actual. |
| `hud_B_bronce.jpg` | Bronce y hierro con grabados y gemas del color del jugador. Más épica, estilo Diablo III y Ravenswatch. |
| `hud_C_pintado.jpg` | Pergamino y pizarra con bordes de pincel, estilo Gunfire Reborn. La más limpia, pero la más parecida a lo actual. |

Los bocetos inventan textos y nombres: solo valen por el estilo.

## Cómo se integra en Godot

1. Las imágenes generadas **no** se usan enteras: son la guía.
2. De la dirección elegida se generan **piezas sueltas** con fondo transparente: marcos y barras como 9-slice (`StyleBoxTexture`, se estiran sin deformarse), marcos de retrato y de habilidad, cartel de título, botones.
3. Las piezas se juntan en un **`Theme`** de Godot, así todos los menús lo heredan.
4. El texto lo dibuja **siempre** el juego, con una fuente libre (OFL) para títulos y otra para números.
5. Orden: HUD de partida, elegir objeto, pausa y opciones, tienda, pantalla de unión, resultados y el resto.

Lo generado con Higgsfield cuenta como hecho por el grupo (decidido 2026-11-29), anotado en `CREDITS.md`.

## Estado (2026-11-29)

| Pieza | Dónde |
| --- | --- |
| Piel: piezas de Blender, fuentes y tema global | `scripts/ui/ui_skin.gd`, `assets/ui/skin/`, `tools/ui/ui_piezas.py` |
| HUD de partida y cartel de la sala | `scripts/ui/hud.gd` |
| Menú de inicio (nuevo, primera pantalla) | `scenes/ui/main_menu.tscn` |
| Pantalla de unión, pausa, opciones, fin de sala y estadísticas | `join_screen.gd`, `pause_menu.gd`, `options_menu.gd`, `room_result.gd`, `run_stats_panel.gd` |
| Elegir mejora u objeto, tienda de Yole, McoinIA, logros, inventario | `reward_picker.gd`, `shop_panel.gd`, `mcoinia_panel.gd`, `achievements_panel.gd`, `inventory_panel.gd` |
| Diálogos, consejos, barra del boss e intro | `dialogue_box.gd`, `hint_banner.gd`, `boss_bar.gd`, `intro.gd` |

**En pausa (2026-11-29):** el grupo se queda con la piel actual y las fuentes Cinzel + Signika; la interfaz se retoma cuando contraten el plan de Higgsfield. **Pendiente para entonces:** versión chapa y neón para Birig Bamba (hoy usa el mismo bronce), íconos con arte para Croco y el Maestro, y los carteles del mundo 3D (nombres de puertas y de lugares del hub).
