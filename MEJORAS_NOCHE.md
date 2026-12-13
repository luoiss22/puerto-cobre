# Mejoras de la noche (rama mejoras-noche)

Esta rama sale de fix/rendimiento. Cada cambio va en su propio commit, así que
si algo no te gusta puedes quitarlo con `git revert <commit>` sin tocar lo demás.

Para probar sin pantalla dejé un bot que juega solo:

    godot --headless --path . --fixed-fps 60 res://_perf/bot.tscn -- --plan=route

Imprime cada dos segundos la vida del coche, las estrellas, el avance del arresto,
los crímenes que se registran y los avisos del HUD.

## Cambios

### 1. La policía ya no te sube las estrellas al embestirte
Commit: "Stop police rams from raising the wanted level"

Qué pasaba: con una estrella, las patrullas te chocaban a toda velocidad, cada
choque contaba como crimen tuyo ("chocar_patrulla") y en unos 6 segundos ya
tenías tres estrellas y el coche explotaba. El bot lo reproducía siempre.

Qué cambié:
- En un choque entre coches la culpa es del que iba más rápido hacia el otro.
  Si la patrulla te pega, no cuenta como crimen ni como daño tuyo a la patrulla.
- Cerca de tu coche la patrulla iguala tu velocidad y solo te alcanza con un
  margen que sube con las estrellas: 3 m/s con una estrella (empuja sin hacer
  daño), 7 con tres, 14 con seis. Se ajusta en `ajustes.cfg`, `[policia] embestida`.

Qué revisar a mano: una persecución de 1 y de 3 estrellas. Con una estrella te
deben estorbar y empujar, con tres o más ya deben pegarte fuerte.
