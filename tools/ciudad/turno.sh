#!/bin/bash
# Turnos para no ahogar la compu: a lo más dos exportaciones de Blender y dos juegos abiertos a la vez.
#   bash tools/ciudad/turno.sh modelos <distrito>              arma assets/ciudad/<distrito>.bin
#   bash tools/ciudad/turno.sh prueba <distrito> [opciones]    abre _perf/distrito.tscn con ese distrito
# Cada distrito usa su propia carpeta de datos, para que uno no le borre el relieve horneado a otro.
cd "$(dirname "$0")/../.." || exit 1
QUE=$1; ID=$2; shift 2
BASE=$(cygpath "$LOCALAPPDATA")/Temp/claude/ciudad; mkdir -p "$BASE"
BLENDER=$(cygpath "$LOCALAPPDATA")/Programs/Blender/blender-5.3.1-windows-x64/blender.exe
GODOT=${GODOT:-$(git rev-parse --path-format=absolute --git-common-dir)/../.tools/godot/Godot.exe}
toma() { # nombre, lugares, segundos después de los que un turno se da por abandonado
  while :; do
    for n in $(seq "$2"); do
      T="$BASE/turno_$1_$n"
      if mkdir "$T" 2>/dev/null; then trap 'rmdir "$T" 2>/dev/null' EXIT; return; fi
      E=$(( $(date +%s) - $(stat -c %Y "$T" 2>/dev/null || date +%s) ))
      [ "$E" -gt "$3" ] && rmdir "$T" 2>/dev/null
    done
    sleep 1
  done
}
if [ "$QUE" = modelos ]; then
  toma blender 2 300
  timeout 280 "$BLENDER" --background --factory-startup --python "tools/ciudad/$ID.py" 2>&1 | grep -E "MODELO|GUARDADO|Error|error:|File |^    " | grep -v HIPEW
elif [ "$QUE" = prueba ]; then
  toma godot 2 260
  mkdir -p "$BASE/datos_$ID"
  export APPDATA="$LOCALAPPDATA\\Temp\\claude\\ciudad\\datos_$ID"
  L="$BASE/$ID.log"
  timeout 240 "$GODOT" --path . --rendering-driver opengl3 --resolution 1280x720 res://_perf/distrito.tscn -- --distrito="$ID" "$@" > "$L" 2>&1 &
  P=$!; trap 'kill $P 2>/dev/null; rmdir "$T" 2>/dev/null' EXIT TERM INT
  # Se corta sola al primer error de código
  while kill -0 $P 2>/dev/null; do
    if grep -qm1 "SCRIPT ERROR" "$L"; then sleep 1; kill $P; echo "CORTADA POR ERROR:"; grep -m3 -A6 "SCRIPT ERROR" "$L" | cut -c1-200; exit 1; fi
    sleep 1
  done
  grep -E "^(CIUDAD|DISTRITO|AVISO|REPETIDO|FOTO|FPS|LISTO|CALLE|CARGA)|SCRIPT ERROR|Parse Error|ERROR: Failed" -A2 "$L" | grep -vE "^--$|GDScript backtrace" | cut -c1-240 | head -80
fi
