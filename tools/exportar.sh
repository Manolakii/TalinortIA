#!/bin/bash
# Arma el ejecutable de Windows en export/TalinortIA_prueba.zip (Git Bash).
# Exporta una copia limpia de lo último commiteado: así no molesta si Godot está abierto y todos los que
# lo bajan tienen exactamente la misma versión.
# Uso: bash tools/exportar.sh "C:/ruta/Godot_console.exe"
# Hace falta tener las plantillas de exportación de esa versión de Godot (Editor > Administrar plantillas).
set -e
GODOT="$1"
[ -x "$GODOT" ] || { echo "Falta la ruta de Godot"; exit 1; }
REPO="$(cd "$(dirname "$0")/.." && pwd)"
COPY="$(mktemp -d)"
trap 'rm -rf "$COPY"' EXIT
git -C "$REPO" archive HEAD | tar -x -C "$COPY"
OUT="$COPY/export/TalinortIA"
mkdir -p "$OUT" "$REPO/export"
WIN="$(cygpath -m "$COPY")"
"$GODOT" --headless --path "$WIN" --import > "$COPY/import.log" 2>&1 || true
"$GODOT" --headless --path "$WIN" --export-release Windows "$WIN/export/TalinortIA/TalinortIA.exe" > "$COPY/export.log" 2>&1 || true
grep -h "ERROR" "$COPY/export.log" || true
[ -s "$OUT/TalinortIA.exe" ] && [ -s "$OUT/TalinortIA.pck" ] || { tail -20 "$COPY/export.log"; echo "No se pudo exportar"; exit 1; }
cp "$REPO/docs/LEEME_ejecutable.txt" "$OUT/LEEME.txt"
cp "$REPO/CREDITS.md" "$OUT/CREDITOS.txt"
mkdir -p "$OUT/licencias"
cp "$REPO"/assets/fonts/OFL_*.txt "$REPO"/assets/models/kaykit/LICENSE_*.txt "$OUT/licencias/"
curl -fsSL -o "$OUT/licencias/Godot.txt" "https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/COPYRIGHT.txt"
rm -f "$REPO/export/TalinortIA_prueba.zip"
# El tar de Windows arma un .zip que se abre bien en cualquier programa.
(cd "$COPY/export" && /c/Windows/System32/tar.exe -a -c -f "$(cygpath -w "$REPO/export")\\TalinortIA_prueba.zip" TalinortIA)
ls -la "$REPO/export/TalinortIA_prueba.zip"
