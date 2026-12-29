# Informe visual de TalinortIA

Estado al 2026-12-29, rama `mejora-visual` (sale de `fase-8`, commit `f57c534`). Es solo un relevamiento: no se cambió ninguna escena ni script.

## Resumen

- **Motor:** Godot 4.7.2 estándar (GDScript), renderer **Forward+**.
- **Casi todo el escenario se arma por código** con formas simples (esferas, cajas, cilindros) y texturas de ruido. No hay texturas de foto ni pintadas para el escenario: `assets/textures/` está vacía.
- **Conviven tres estilos** en la misma pantalla: piso y rocas con ruido semirrealista, árboles y props low poly de KayKit con color plano, y árboles armados con bolas. El estilo decidido en el GDD es "estilizado semirrealista", y dice explícitamente "ni low poly plano".
- **El cuadrado rosa es un error ya identificado y reproducido:** las chispas de daño se dibujan de 1 m en vez de 8 a 14 cm (ver la sección 7).

## 1. Motor y configuración de render

| Qué | Valor | Dónde |
| --- | --- | --- |
| Versión | Godot 4.7 (en esta compu, 4.7.2-stable) | `project.godot`, `config/features` |
| Renderer | Forward+ | `project.godot` |
| Resolución base | 1920×1080, ventana de 1600×900 | `project.godot`, `[display]` |
| Estirado | `canvas_items`, aspecto `expand` | `project.godot` |
| MSAA del proyecto | 4x, pero lo pisa el preset al arrancar | `project.godot`, `game_settings.gd` |
| TAA, FXAA, SDFGI, VoxelGI, SSR, niebla volumétrica, decals, reflection probes | No se usa ninguno | |

**Presets de calidad** (`data/quality/*.tres`, los aplica `scripts/autoload/game_settings.gd`; el de fábrica es Alto):

| | Bajo | Medio | Alto |
| --- | --- | --- | --- |
| SSAO | no | sí | sí |
| SSIL | no | no | sí |
| Glow | sí | sí | sí |
| Niebla | no | sí | sí |
| Atlas de sombras | 2048 | 4096 | 4096 |
| Calidad de sombra suave (0 a 5) | 1 | 2 | 3 |
| Densidad de pasto | 0,35 | 0,7 | 1,0 |
| Densidad de decoración | 0,5 | 0,8 | 1,0 |
| Escala de render 3D | 0,75 | 0,9 | 1,0 |
| MSAA | no | 2x | 2x |

**Ojo:** SSAO, SSIL, glow y niebla se prenden y apagan desde el preset. Cambiar esos cuatro interruptores en la escena no tiene efecto; sus intensidades y radios sí.

**Carga medida** (preset Alto, 1080p, RTX 4060, un jugador, recién entrado a la sala):

| Sala | Llamadas de dibujo | Primitivas |
| --- | --- | --- |
| Cementerio de Gronks (1-1) | 757 | 428.000 |
| Pozo sin fondo (1-2) | 236 | 399.000 |
| Árboles vigías (1-3) | 305 | 456.000 |

Son números de una sola captura por sala, sin medir fps. Para medir rendimiento está `tools/benchmark.gd`.

## 2. Cómo se arma el mapa

Todas las salas comparten una escena base, que tiene el piso, las cuatro paredes del borde, el sol, el entorno, la cámara y el HUD. Lo propio de cada sala se agrega arriba y se cambia entero al cruzar una puerta.

1. **Escena base:** `scenes/rooms/test_room_talinorthland.tscn`. De ella heredan `scenes/run/stage_run.tscn` (la partida), `scenes/hub/birig_bamba.tscn` (el hub) y `scenes/rooms/combat_room_talinorthland.tscn`.
2. **`scripts/run/stage_run.gd`, `build_room()`:** elige la plantilla con la semilla de la partida, aplica las variantes, la agrega, saca el pasto donde hay agua, barro o vacío, pone vasijas y decoración, y al final la luz y el clima.
3. **Plantillas de sala** (raíz `RoomTemplate`):
   - **25 salas hechas a mano** en `scenes/rooms/hand/` (8 del 1-1, 8 del 1-2 y 9 del 1-3), para combate, élite y aguante. Las genera `tools/rooms/generar_salas.gd`. **Si se vuelve a correr ese generador, se pisan los cambios hechos a mano en los `.tscn`.**
   - **4 plantillas viejas** en `scenes/rooms/templates/`, para eventos, tesoro y boss.
4. **Piezas de sala** en `scripts/rooms/features/`: `room_wall.gd` (paredes y árboles que chocan), `room_zone.gd` (agua, vado, barro, vacío y pasto alto), `room_prop.gd` (hongos y árboles vigías), `room_stall.gd` (puestos), `room_web.gd` (telarañas) y `room_event_feature.gd` (torre, troncos, árbol que cae).
5. **Decoración al azar:** `scripts/rooms/room_decor.gd`, con un tema por escenario. En las salas hechas a mano y en el boss solo decora **afuera** de las paredes.
6. **Variantes:** `scripts/rooms/room_variants.gd` (espejada, puente roto, etc.) y `scripts/rooms/weather/` (`night_veil.gd` y `rain.gd`).

Interior de la sala: x de -23,6 a 23,6 y z de -15,6 (norte, puertas) a 15,6 (sur, entrada).

**Cuidado al tocar lo visual:** en las piezas de sala, la malla y la colisión se crean en el mismo script. Cambiar `size`, `radius` o `bridges` cambia el gameplay. Para mejorar solo el aspecto hay que tocar las mallas y los materiales (`Deco`, `_build()`), no esos valores.

## 3. Pasto, árboles, piedras, muros y agua

### Pasto y piso (`scripts/rooms/ground_with_grass.gd`)

- **Piso:** un plano de 110×80 m con el shader `ground_talinorthland.gdshader`. Pasto y tierra son dos mezclas de colores con ruido, sin texturas. La máscara de tierra es una imagen de 4 píxeles por metro generada al cargar.
- **La máscara usa siempre la misma semilla (1337):** las manchas de tierra están en el mismo lugar en todas las salas de todos los escenarios.
- **Pasto:** un solo `MultiMesh` de unas 88.000 briznas en Alto (30 por m² en 64×46 m). Cada brizna tiene 3 triángulos, 0,32 m de alto y 0,05 m de ancho, y se mueve con el viento. No proyecta sombras.
- **Color del pasto:** es fijo, igual en los tres escenarios. Lo que cambia entre ellos es la luz.
- **Pasto alto (Pastizal):** otro `MultiMesh` en `room_zone.gd`, con prismas de color liso, sin viento ni degradé.

### Árboles

Hay dos tipos muy distintos que se ven juntos:

- **KayKit** (`room_decor.gd`): conos y copas low poly, de 50 a 1.100 triángulos, agrandados unas 4 veces y teñidos con un color. Van sobre todo afuera de las paredes. En el Bosque Tuerto son una masa verde muy saturada y de aspecto plástico.
- **`Deco.tree`** (`scripts/rooms/features/deco.gd`): tronco cilíndrico con raíces y una copa hecha con 7 esferas con ruido. Son los que chocan y los vigías.

Ningún árbol se mueve con el viento.

### Piedras

- **Rocas de sala** (`scripts/rooms/rock_prop.gd`): una **esfera estirada** con `rock_material.tres`. La silueta es un huevo liso; el relieve es solo del mapa de normales.
- **Piedritas de orillas y bordes** (`room_zone.gd`, `_stone()`): esferas de 10 lados con el mismo material, sin sombra.
- **Rocas de KayKit** (`room_decor.gd`): de 18 a 71 triángulos, con caras planas. No combinan con las otras.

### Muros

- **Borde de la sala** (en la escena base): cuatro cajas lisas con textura de ruido de roca. Norte 50×3×1 m, sur 50×0,8×1 m y costados 1×2×34 m. **Es lo que se ve más placeholder**, porque aparece en todas las salas como una barra recta.
- **Paredes de sala** (`room_wall.gd` y `deco.gd`): piezas compuestas por estilo: empalizada, muro de bloques, casa derrumbada, raíces, huesos, cerco y carreta. Cada bloque o tronco es un nodo aparte, y eso explica las 757 llamadas de dibujo del Cementerio.
- **Puertas** (`room_door.gd`): postes y dintel de cajas con el material de roca.
- **Columnas del boss** (`boss_arena.gd`): cilindros lisos.

### Agua, barro y vacío (`scripts/rooms/features/room_zone.gd`)

- **Agua honda, vado y barro:** un plano con `room_zone.gdshader`, que hace orilla irregular, ondas, espuma y charcos solo con ruido. No usa refracción, profundidad real ni reflejos de la escena.
- **El plano está apoyado sobre el piso** (de 3 a 5 cm arriba): no hay cauce hundido.
- **Vacío:** otro plano con `pit.gdshader`, que se oscurece hacia adentro. No hay paredes internas. En el 1-2 se ve marrón parejo en vez de negro (no investigué por qué). El "polvo que cae" son cuadraditos, así está hecho el shader.
- **Orillas:** piedritas y juncos (`MultiMesh` de prismas de color liso). Los puentes son cajas.

### Artefacto de cuadrícula

En las capturas, el agua y la tierra muestran bloquecitos cuadrados. Los dos shaders usan el mismo tipo de ruido (`fract(sin(...))`, interpolado por celdas), que es el sospechoso principal.

**Actualización 2026-12-29:** confirmado en el piso. Los bloquecitos siguen ahí sin SSAO, sin SSIL y sin relieve; salen del ruido. En el agua no lo probé (ver `docs/DECISIONES.md`).

## 4. Luces, sombras y WorldEnvironment

**Sol** (`Sun`, un `DirectionalLight3D` en la escena base):

- Sombras prendidas, modo ortogonal (un solo mapa, sin cascadas), distancia máxima de 70 m, `shadow_blur` 1,6.
- Orientación en planta fija (35°). Solo cambia la inclinación.
- Color, energía e inclinación los pone cada escenario.

**Entorno** (`WorldEnvironment` de la escena base):

- Fondo de cielo procedural; la luz ambiente y los reflejos salen de ese cielo.
- Tonemap **ACES**, con blanco en 6,0.
- SSAO: radio 1,2, intensidad 1,8. SSIL: intensidad 0,8.
- Glow: intensidad 0,6, bloom 0,04, umbral HDR 1,2.
- Niebla por distancia, contraste 1,08 y saturación 1,12 (los pisa la luz de cada escenario).

**Luz por escenario** (`LightPreset`, en `data/rooms/stage1.tres`; la aplica `_apply_light()` en `stage_run.gd`):

| Luz | Sol (energía e inclinación) | Ambiente | Niebla | Saturación | Contraste |
| --- | --- | --- | --- | --- | --- |
| 1-1 Llanuras Gronk | cálido, 1,5, -55° | 0,75 | 0,0022 | 1,05 | 1,08 |
| 1-2 Ciudad Derrumbe | naranja, 1,35, -32° | 0,70 | 0,0040 | 1,00 | 1,12 |
| 1-3 Bosque Tuerto | verdoso, 1,2, -62° | 0,65 | 0,0045 | 1,05 | 1,12 |
| 1-4 Boss | rosado, 1,35, -32° | 0,70 | 0,0060 | 1,10 | 1,18 |
| Noche | azul, 0,32, -58° | 0,28 | 0,0080 | 0,80 | 1,15 |
| Lluvia | gris, 1,0, -64° | 0,75 | 0,0060 | 0,82 | 1,14 |

**Luces puntuales:** hay `OmniLight3D` en las antorchas y los jugadores de noche, los braseros, los cofres, el arma de Pipo, los cristales del boss y los neones del hub. El hub (`birig_bamba.gd`) reemplaza el cielo por un fondo violeta oscuro y oculta el pasto.

## 5. Materiales, shaders y origen de los assets

### Materiales

- `assets/materials/rock_material.tres`: ruido con mapa de normales, proyectado en 3D (triplanar). Lo usan rocas, puertas, columnas y piedritas. La escena base tiene **una copia aparte** de este material para las paredes del borde: si se mejora uno, hay que mejorar los dos.
- `Deco.material()`: materiales con ruido de color creados por código, sin mapa de normales (por eso madera, revoque y hojas se ven planos de cerca).
- `Fx.flat_material()`: color liso, para vasijas, efectos y detalles.
- **Contorno:** `outline.gdshader`, solo en personajes y enemigos (decidido en el GDD).

### Shaders (`assets/shaders/`)

| Shader | Para qué |
| --- | --- |
| `ground_talinorthland` | Piso de pasto y tierra |
| `grass_blade` | Briznas con viento |
| `room_zone` | Barro, agua y vado |
| `pit` | Vacío |
| `outline` | Contorno de personajes y enemigos |
| `player_ring` | Aro del jugador y aros de efectos |
| `telegraph` | Avisos de ataque (naranja) y zarpazos |
| `range_rings` | Alcances del Croco |
| `fury_aura` | Aura de Furia de Tali, también en efectos de Agucci |
| `shadow_rim` | Posesión de Agucci |
| `revive_badge`, `circle_mask` | Insignia de revivir y retratos |

Todos los shaders son nuestros.

### Modelos y texturas

| Assets | Origen | Licencia |
| --- | --- | --- |
| Enemigos humanoides (`assets/models/kaykit/characters/`) | KayKit, Adventurers Character Pack 1.0 | CC0 |
| Árboles, rocas, plantas y props (`assets/models/kaykit/nature/` y `props/`) | KayKit, Medieval Hexagon Pack 1.0 | CC0 |
| Personajes: Tali, Pipo, Champaka, Maestro, Stewie, Agucci y Yole (`assets/models/characters/`) | Hechos en Blender a partir de los diseños del grupo (`tools/modelos/`, `art_src/`) | Propios |
| Piezas de interfaz (`assets/ui/skin/`) | Hechas en Blender | Propias |
| Fondo del menú (`assets/ui/menu/`) | Generado con Higgsfield | Propio |
| Fuentes Cinzel y Signika | Natanael Gama y Anna Giedryś | SIL OFL 1.1 |

- Todos los modelos de escenario de KayKit comparten una sola textura de paleta de colores (`hexagons_medieval.png`): no tienen detalle de superficie.
- **Siguen siendo placeholders armados con formas simples:** el Croco (cápsula), los Gronks, el Gronk Gigante y el mímico.
- **Falta en `CREDITS.md`:** los modelos de personajes hechos por el grupo no figuran.

## 6. Cámara

Está en `scripts/camera/shared_camera.gd` y los números en `data/camera_config.tres`. **Está decidida en el GDD: no cambiarla.**

| Qué | Valor |
| --- | --- |
| Ángulo | 55° hacia abajo, mirando al norte, sin rotar |
| FOV vertical | 32° |
| Distancia al centro del grupo | 33,1 m (se calcula para que un personaje mida 75 px a 1080p) |
| Alejamiento máximo | 12%, o sea 37,1 m |
| Planos de corte | 1 m y 200 m |

**Qué implica para lo visual:**

- Se ven unos 19 m de alto por 34 m de ancho a la altura del centro: el piso ocupa casi toda la pantalla, y nunca se ve el horizonte ni el cielo.
- De los objetos se ve sobre todo la parte de arriba. Conviene trabajar siluetas, copas y bordes superiores.
- La pared sur y los árboles de abajo quedan entre la cámara y los jugadores. `scripts/rooms/occlusion_helper.gd` vuelve semitransparente la pared o roca que tapa a un jugador y dibuja su silueta.

## 7. El cuadrado rosa en combate

> **Arreglado el 2026-12-29** en la rama `mejora-visual` (ver `docs/DECISIONES.md`). Lo que sigue describe cómo estaba antes.

**Qué es:** las chispas que saltan cuando **un enemigo le pega a un jugador**. Tendrían que ser 8 chispitas, pero se dibujan como cuadrados de 1×1 m, uno encima del otro.

**Dónde:** `scripts/fx/hit_effects.gd`, función `_base()`.

**Causa:**

1. Cada partícula es un cuadrado de 1 m, y el tamaño real se da por escala (`scale_amount` de 0,08 a 0,14).
2. El material usa `BILLBOARD_PARTICLES` (mira siempre a la cámara) **sin activar `billboard_keep_scale`**. En ese modo Godot descarta la escala, así que cada chispa queda de 1 m.
3. El material tampoco tiene textura, así que se ve un cuadrado de borde duro.
4. El color rosa es `HURT_COLOR` (1,0 / 0,55 / 0,55).

**Por qué aparece "a veces":** solo cuando el jugador recibe daño de un golpe, y se desvanece en 0,28 s. Los daños por tiempo no lo muestran.

**Comprobado:** con un script temporal, fuera del repo, disparé el mismo efecto dos veces. Como está hoy sale un cuadrado rosa de 1 m sobre el personaje. Activando `billboard_keep_scale` solo en memoria, salen chispitas rosas del tamaño pensado.

**El mismo error con otros colores:**

| Efecto | Color | Tamaño pensado | Tamaño real |
| --- | --- | --- | --- |
| Golpe a un enemigo | crema | 8 a 14 cm | 1 m |
| Crítico | dorado | 12 a 22 cm | 1 m |
| Muerte de un enemigo | violeta | 35 a 70 cm | 1 m |
| Polvo de la esquiva | beige | 20 a 40 cm | 1 m |

El humo de las garras de Agucci y el de la Posesión (`agucci_weapons.gd` y `possession_fx.gd`) tampoco activan esa opción. Ahí no se ven cuadrados porque tienen una textura redonda, pero ignoran la variación y el crecimiento de tamaño.

**Arreglo propuesto (sin aplicar):** activar `billboard_keep_scale` y ponerles una textura redonda y suave. Al achicarse, los golpes se van a notar menos, así que después hay que revisar los tamaños para no perder impacto.

## 8. Archivos más importantes para revisar lo visual

**Luz, cámara y calidad**
- `scenes/rooms/test_room_talinorthland.tscn`: sol, entorno y paredes del borde
- `data/rooms/stage1.tres`: luz de cada escenario
- `scripts/run/stage_run.gd`: arma la sala y aplica luz y clima
- `scripts/autoload/game_settings.gd` y `data/quality/*.tres`: presets
- `scripts/camera/shared_camera.gd` y `data/camera_config.tres`

**Escenario**
- `scripts/rooms/ground_with_grass.gd`
- `assets/shaders/ground_talinorthland.gdshader` y `grass_blade.gdshader`
- `scripts/rooms/features/deco.gd`: casi todas las paredes y los árboles
- `scripts/rooms/features/room_wall.gd`
- `scripts/rooms/features/room_zone.gd`, `assets/shaders/room_zone.gdshader` y `pit.gdshader`
- `scripts/rooms/room_decor.gd`: modelos de KayKit y sus tintes
- `scripts/rooms/rock_prop.gd` y `assets/materials/rock_material.tres`
- `scripts/rooms/room_door.gd`
- `tools/rooms/generar_salas.gd`

**Personajes y efectos**
- `scripts/characters/player_model.gd` y `scripts/enemies/enemy_model.gd`
- `assets/shaders/outline.gdshader` y `player_ring.gdshader`
- `scripts/fx/hit_effects.gd`: el cuadrado rosa
- `scripts/fx/fx.gd` y `scripts/combat/telegraph.gd`

**Criterio de estilo**
- `docs/GDD.md`, sección "Estilo visual"
- `docs/referencias/estilos_A_B_cerca.png` y `estilos_A_B_lejos.png` (se eligió la opción B)

## 9. Por dónde conviene empezar

Es una propuesta, ordenada por cuánto se nota contra lo que cuesta:

1. Arreglar las partículas de golpe (el cuadrado rosa y sus variantes).
2. Cambiar las paredes del borde, que se ven en todas las salas.
3. Unificar los árboles: que los de KayKit y los de `Deco` parezcan del mismo juego.
4. Mejorar el piso: texturas o mejor ruido, y manchas de tierra distintas por sala.
5. Darles forma de roca a las rocas (hoy son esferas estiradas).
6. Darles profundidad al agua y al vacío.

**Lo que no hay que romper:** las colisiones, la cámara, los colores reservados (naranja para avisos, violeta para sombra, verde agua para curación y dorado para oro), los enemigos más apagados que los jugadores y los 60 fps a 1080p.
