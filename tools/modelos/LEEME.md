# Modelos de prueba (Blender)

Scripts para el Maestro Uwey y Stewie, la tortuga del Alma de la Tortuga (2026-12-03, a partir de los diseños del grupo). Se corren en Blender, en este orden:

1. `*_body.py`: arma las piezas.
2. `*_rig.py`: arma el esqueleto, los pesos y une las piezas en un solo cuerpo.
3. `*_anims.py`: arma las animaciones, una por pista NLA.

Los scripts leen `gen_helpers.py` desde la carpeta temporal donde se hicieron. Si los volvés a correr, cambiá esa ruta.

Después se exporta a `.glb` con las animaciones por pista NLA, en `assets/models/characters/maestro/`.
