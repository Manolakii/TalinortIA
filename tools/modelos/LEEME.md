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
