# Modelos de prueba (Blender)

Scripts para el Maestro Uwey y Stewie, la tortuga del Alma de la Tortuga (2026-12-03, a partir de los diseños del grupo). Se corren en Blender, en este orden:

1. `*_body.py`: arma las piezas.
2. `*_rig.py`: arma el esqueleto, los pesos y une las piezas en un solo cuerpo.
3. `*_anims.py`: arma las animaciones, una por pista NLA.

Los scripts leen `gen_helpers.py` desde la carpeta temporal donde se hicieron. Si los volvés a correr, cambiá esa ruta.

Después se exporta a `.glb` con las animaciones por pista NLA, en `assets/models/characters/maestro/`.

## Yole Sajor (2026-12-06)

El mapache del mercado negro, a partir de los recortes 3D definitivos del grupo. Mismo orden: `yole_body.py` → `yole_rig.py` → `yole_anims.py`, en la misma escena de Blender. El primero se corre así (lee `gen_helpers.py` de esta carpeta):

```python
HERE = r"<ruta a tools/modelos>"; exec(open(HERE + r"\yole_body.py", encoding="utf-8").read())
```

Los otros dos se corren con `exec(open(...).read())` sin nada más. La copia armada está en `art_src/yole_prueba.blend`.

A diferencia de los otros, Yole queda en varias mallas (cuerpo, chaleco, bermuda, cinturones, guantelete, banda, aros, bolsón) y los yuyos van en un `.glb` aparte, porque la escena de Godot los cuelga de la mano. Exportar:

- `yole_prueba.glb`: seleccionar `Yole`, `Yole_Esqueleto` y las mallas pesadas, con **Active Scene** (si no, se cuela la otra escena del archivo), **Selected Objects**, animación en modo **Actions** y **Force Sampling**.
- `yole_yuyos_prueba.glb`: solo `Yole` y `Yole_Yuyos`, sin animación.

Ambos van en `assets/models/characters/yole/`. La escena del NPC es `scenes/hub/yole_sajor.tscn`.

## Agucci (2026-12-09)

A partir de las hojas del grupo (`agucci base`, `Armas de Agucci`, `agucci sombra consumida`). Orden: `agucci_body.py` → `agucci_rig.py` → `agucci_anims.py`, y aparte `agucci_weapons.py` (katana, vaina y subfusil en la colección `Agucci_armas`). El primero y el de armas se corren con `HERE` como el de Yole. El rig y las animaciones piden antes unas variables (`COL`, `ROOT`, `RIG_NAME`, `BODY_NAME`, `PREFIX`), así sirven también para la Sombra consumida, que usa el mismo esqueleto.

Las acciones se llaman `A_Idle`, `A_Walk`, etc. en Blender; al exportar se les saca el `A_` (renombrar, exportar, volver a renombrar) para que Godot vea `Idle`. La copia armada está en `art_src/agucci_prueba.blend`, con objetos `Prev_*` que muestran dónde va cada arma sobre el cuerpo: esas posiciones son las constantes de `scripts/characters/agucci/agucci_weapons.gd` (pasadas a ejes de glTF: x, z, -y).

Cada arma va en su `.glb` exportado en el origen: `katana_prueba.glb`, `vaina_prueba.glb`, `subfusil_prueba.glb`, en `assets/models/characters/agucci/`.

### Sombra consumida (Posesión)

`agucci_sombra_body.py` corre el cuerpo normal en otra colección (`Agucci_sombra`, raíz `Agucci_S`) y le cambia las piezas: saca la capucha, el brazo izquierdo, el antebrazo derecho y las botas, y suma pelo, ojos rojos, grietas, brazos y grebas de sombra con púas y garras, púas en el lomo y la capa en jirones. Después:

```python
COL, ROOT, RIG_NAME, BODY_NAME = "Agucci_sombra", "Agucci_S", "Agucci_S_Esqueleto", "Agucci_S_Cuerpo"
exec(open(HERE + r"\agucci_rig.py", encoding="utf-8").read())
```

Las animaciones **no** se rehacen para la sombra: `agucci_sombra_link.py` le pone a su esqueleto una pista NLA por cada acción `A_*` del normal (y los huesos en modo de rotación XYZ; si no, las animaciones no lo mueven). Cada vez que se corra `agucci_anims.py` (que borra y rehace las acciones) hay que volver a correr `agucci_sombra_link.py`. Para exportar los dos `.glb` de una: `agucci_export.py`. Las piezas de sombra usan sus propios materiales (`A_Sombra`, `A_SombraLuz`), para poder cambiarlos en Godot.

## Gronk, Gronk Gigante, cofre y mímico (2026-12-30)

Estos dos se corren sin abrir Blender y exportan solos el `.glb`:

```
blender -b --factory-startup -P tools/modelos/gronk.py -- assets/models/characters/gronk/gronk.glb
blender -b --factory-startup -P tools/modelos/gronk.py -- assets/models/characters/gronk/gronk_gigante.glb gigante
blender -b --factory-startup -P tools/modelos/cofre.py -- assets/models/props
blender -b --factory-startup -P tools/modelos/carreta.py -- assets/models/props
blender -b --factory-startup -P tools/modelos/nave.py -- assets/models/props
```

- `gronk.py` arma los dos Gronks (el Gigante es el mismo cuerpo con cuerno roto, púas y grietas de sombra) con sus animaciones, en `assets/models/characters/gronk/`.
- `carreta.py` arma la carreta de los Talinorteanos y una rueda, en `assets/models/props/`. La rueda va aparte, con el origen en el eje: la gira Godot. Los pasajeros son los de KayKit.
- `nave.py` (2026-12-31) arma la nave de fletes de Yole y sus dos motores, en `assets/models/props/`. Los motores van aparte, con el origen en el eje: los gira Godot (`FreightShip`). Sirve para el final del stage y para la nave estacionada en Birig Bamba.
- `cofre.py` arma base y tapa del cofre y del mímico, en `assets/models/props/`. La tapa va aparte y con el origen en la bisagra: la abre Godot.

## Tali nuevo (2026-12-30)

Está en `tali2/` y no usa el Blender abierto. Necesita Python con `numpy scipy pillow scikit-image xatlas fast-simplification numba`, y una carpeta con los dibujos del grupo como `ref_front.png`, `ref_side.png` y `ref_back.png` (1024 x 1024; no están en el repo).

```
python sculpt.py <raw> head|arms|feet|coat|under     # esculpe cada parte
python assemble.py <raw> tali.npz                    # junta, simplifica y despliega
python paint.py tali.npz <dibujos> tali_color.png 2048
blender -b --factory-startup -P rig.py -- tali.npz tali_color.png tali.glb tali.blend
```

`rig.py` arma el esqueleto y corre `anims.py`, que hace las animaciones y mueve la protuberancia, y `coat.py`, que mueve el tapado (peso, balanceo, viento y cuánto se abre están en los números de arriba de todo). Los colores finales están en `GRADE`, en `paint.py`: van más oscuros que el dibujo porque el material del juego los aclara.

## Furia de Tali (2026-12-30)

Está en `furia2/`. Usa lo mismo que Tali nuevo (`tali2/` tiene que estar al lado) y los dibujos de la bestia como `ref_front.png`, `ref_side.png` y `ref_back.png`.

```
python sculpt.py <raw> head|arms|legs|tail|vest|under|gear|hard   # esculpe cada parte
python assemble.py <raw> furia.npz                                # junta, simplifica y despliega
python paint.py furia.npz <dibujos> furia_color.png 2048          # pinta la textura
python bones.py furia.npz huesos.npz                              # guarda los puntos del esqueleto para Blender
blender -b --factory-startup -P rig.py -- furia.npz huesos.npz furia_color.png tali_furia.glb tali_furia.blend
```

`garb.py` es la ropa, `hard.py` lo duro (cuernos, garras, dientes, placas, pinchos) y `anims.py` las 11 animaciones. El chaleco se mueve con el mismo sistema que el tapado (`tali2/coat.py`). La copia armada está en `art_src/tali_furia.blend`.

## Los demás personajes (2026-12-30)

Desde el Croco, todos comparten las herramientas de `comun/`, y cada personaje tiene su carpeta (`croco/`, `croco_arma/`…) con sus medidas, piezas, pintura, pesos y animaciones. Hacen falta los dibujos del grupo alineados (`comun/alinear.py`) y las mismas bibliotecas de Python que Tali.

```
python comun/sculpt.py <personaje> <raw>                       # esculpe todas las piezas
python comun/assemble.py <personaje> <raw> modelo.npz          # junta, simplifica y despliega
python <personaje>/paint.py modelo.npz <dibujos> color.png 2048
python <personaje>/bones.py modelo.npz huesos.npz
blender -b --factory-startup -P <personaje>/rig.py -- modelo.npz huesos.npz color.png salida.glb copia.blend
blender -b --factory-startup -P comun/objeto.py -- croco_arma modelo.npz color.png salida.glb .001 copia.blend   # lo que no tiene esqueleto
```

`comun/pose.py` arma las poses: pies apoyados, manos que agarran un arma en un lugar exacto, cola y telas con peso. El arma del Croco tiene un nudo por pieza, y el juego muestra las del modo que toca (`scripts/characters/croco/croco_weapon.gd`). Para ver cualquier modelo de cerca: `scenes/visual_tests/model_viewer.tscn`.

Las telas con pliegues van en `DRAPE` (en el `piezas.py` de cada personaje): empareja la luz del paño para que las aristas no se vean como vetas blancas. La Sombra consumida (`agucci_sombra/`) reusa piezas, esqueleto y animaciones de `agucci/`, y se pinta con los dibujos alineados de Agucci.

Un arma que va siempre en la mano puede ir en el mismo archivo que el personaje: `carry()` en `comun/rig.py` la cuelga de un hueso (así está hecha la de Pipo). Las piezas duras se pintan con `edges` y `shade_near` de `comun/pincel.py`.

Champaka no es simétrico: las raíces se arman con `ROOTS` (`champaka/base.py`) y la red de micelio con `web()`, y la pintura usa esas mismas cuentas. Las plantas de la Floración no tienen esqueleto: se arman en fila (`floracion/parts.py`) y `floracion/export.py` las centra y las exporta por separado.

El Maestro lleva el bastón (`maestro_baston/`) con `carry()`, y en `maestro/anims.py` la mano puede correrse a lo largo (`slide`). Su bata usa el movimiento del tapado de Tali (`tali2/coat.py`). `rig.py` pide además `baston=<baston.npz>,<baston.png>`.

Stewie anda en cuatro patas con el mismo esqueleto: las de adelante usan los huesos de los brazos (`pose.hands`) y las de atrás los de las piernas (`pose.feet`). Para eso `comun/pose.py` tiene `MOVES` (qué huesos, además de la cadera, pueden trasladarse) y `K_POLE` (hacia dónde doblan las rodillas); si no se tocan, los demás personajes salen igual que siempre. Su dibujo tiene otra escala (ver `stewie/medidas.py`).
