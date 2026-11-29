# Bocetos de piel de interfaz (2026-11-29)

Scripts para probar pieles nuevas sin tocar el juego. Las imágenes que salen están en
`docs/referencias/ui/ideas_2026-11-29/`.

1. Piezas en Blender (mismos nombres y tamaños que `assets/ui/skin/`):
   `blender -b -P ideas_piezas.py -- <cantina|planetas|comic> <carpeta>/<idea>`
2. Fuentes (OFL, de Google Fonts) en `<carpeta>/fonts/`: Bungee, Rye, Bangers y Comic Neue.
3. Capturas de las pantallas reales con esa piel: copiar `ideas_shots.gd` y `fake_input.gd` a la
   raíz del proyecto y correr `godot --path . -s ideas_shots.gd -- <idea> <carpeta> <salida>`
   (después borrar las copias). Usa `UiSkin.sketch_dir`, no guarda progreso ni consejos.
4. Lámina 2x2 para comparar: `godot -s lamina.gd -- <salidas> <destino> <pantallas...>`.

## Mezcla y fuentes (2026-11-29)

- `mezcla_piezas.py`: la piel actual con detalles de cada planeta.
  `blender -b -P mezcla_piezas.py -- tools/ui/ui_piezas.py <mezcla|mezcla2> <carpeta>/<variante>`
- Fuentes de prueba en `ideas_shots.gd` (`FONTS`): se combinan piel y letra con `+`, por ejemplo
  `actual+f_rye` o `mezcla2+f_lilita`.
- `muestra_fuentes.gd`: recortes a tamaño real (menú, elegir objeto, tienda), una fila por opción.
