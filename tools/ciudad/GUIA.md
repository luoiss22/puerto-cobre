# Cómo se hace un distrito

La Isla Amurallada se llena por distritos. Cada uno es de una sola persona y son **sólo estos archivos**:

| Archivo | Qué lleva |
|---|---|
| `tools/ciudad/<id>.py` | Los modelos: casas, edificios únicos, puestos, faroles... Se exportan a `assets/ciudad/<id>.bin` |
| `scripts/distritos/<id>_trazo.gd` | Límites, calles y cambios al relieve. Extiende `base_trazo.gd` |
| `scripts/distritos/<id>.gd` | Qué se pone y dónde. Extiende `res://scripts/ciudad_obra.gd` |

No se tocan otros archivos (varios trabajan al mismo tiempo en esta carpeta). Si la base tiene una falla o le
falta algo, se dice en el reporte final con el cambio exacto; mientras, se rodea desde los archivos propios.
Nada de commits, cambios de rama, `--import`, `class_name` ni borrar cosas ajenas. Comentarios y nombres en español.

## Qué busca Luis (lo más importante)
"Más variedad, que no se vea todo repetido ni generado; distritos con vibes, pero no todo igual."
- La referencia de calidad y ambiente son las imágenes `docs/disenos_casas/distrito_*.jpg` y el mapa
  `docs/disenos_casas/distritos_mapa.png`. Míralas antes de empezar.
- Cada distrito tiene su trazo de calles, su mezcla de casas, sus colores y al menos **tres lugares únicos** que
  sirvan para ubicarse. Las calles principales y las plazas se acomodan a mano, casa por casa; lo de atrás se
  llena con `hilera(... azar)` y `rellena`.
- Mínimo **40 modelos distintos** de casa por distrito urbano (los pueblos y las quintas, 25), con anchos, alturas,
  techos y colores variados. El estilo dominante anda en 65 %; el resto se cuela de otros. Además de
  `C.casa(letra, ancho, semilla)` haz modelos propios con las piezas de `estilos_casas.py`/`distritos.py`.
- Que haya respiro: patios, plazuelas, árboles, bardas, esquinas que rematan, calles que no son rectas ni paralelas.
- Nada flotando, encimado, hundido, parpadeando ni atravesado en la calle. Sin textos inventados en inglés.

## Coordenadas
Metros en (X, Z); el norte es -Z. Centro de la isla: `GranPlata.CENTRO` (3582, -60). Ángulos en grados: 0 oriente, 90 sur,
180 poniente, 270 norte. `GranPlata.polar(radio, angulo_en_radianes)`. Radio del eje de cada muro: `GranPlata.eje(muro, a)`,
con muro 0 el de afuera, 1 el de en medio y 2 el del centro. Zonas: 0 campos, 1 ciudad, 2 centro. Los muros miden más de
300 m de alto y ocupan de -33 a +92 m de su eje; `gajo()` y `pon()` ya los respetan. Cada uno tiene puertas en 0, 90, 180
y 270 grados: **las calzadas y lo que está frente a las puertas y los elevadores (primeros 60 m a los lados de la puerta) quedan libres.**
Calles que ya existen, en `GranPlata.calles`: "Ronda de la Ciudad", "Ronda Real", "Ronda del Palacio", "Glorieta del Palacio",
"Ronda de los Campos", "Ronda de la Ribera", "Calzada del Oriente/Sur/Puente/Norte" (cada 90 grados), y cada 30 grados
"Calle Real N", "Calle de la Ciudad N", "Camino de los Campos N" (N = grados / 30). `street_distance` vale 7 en la orilla de cualquier calzada.

## Modelos (`tools/ciudad/<id>.py`)
Lee el encabezado de `tools/ciudad/kit.py`, y `tools/ciudad/relojes.py` como ejemplo. La Pieza se dibuja de frente (u a lo largo,
o hacia la calle, z arriba) con `P.caja, P.tronco, P.torno, P.vano, P.rosca, P.tubo, P.cara` y las ayudas `ec.ventana, ec.puerta,
ec.dos_aguas_frente, ec.dos_aguas_lado, ec.silueta, ec.viga, ec.chimenea, ec.toldo, ec.balcon, ec.jardinera, ec.bola`.
- Materiales: primero `ds.activa('m')` (u otra letra) para tener los de ese estilo, y los propios con `kit.material(nombre, color, capa, clase=...)`.
  Los muros con `clase=kit.MURO` toman un tinte distinto en cada casa. Si activas otra letra, sus nombres pisan a los anteriores.
- La función que arma un modelo se llama tres veces y debe dar lo mismo: su propio `random.Random(semilla)`.
- `grupo='unico'` para lo que se ve por todos lados (torres, fuentes, kioscos). `choque='malla'` para arcos, puentes y escaleras.
- Copas, arbustos y flores: `kit.follaje(...)`, nunca cajas ni bolas de pocas caras.
- Presupuesto: casas hasta 4,000 triángulos de cerca y 250 de lejos; un lugar único, hasta 12,000 y 900.
- Exportar: `bash tools/ciudad/turno.sh modelos <id>` (segundos; imprime medidas y triángulos).

## Acomodo (`scripts/distritos/<id>.gd`)
Lee completo `scripts/ciudad_obra.gd`: `pon, hilera, rellena, piso, banda, barda, agua, mata, arbol, aparta, farol, calle, en, grupo`.
- Primero las plazas y lo único (`aparta` para reservar lugar), luego las calles a mano, luego `hilera` con azar y al final `rellena`.
- `media` es del eje de la calle a la fachada: media calzada + banqueta (AVENIDA 7, CALLE 5, ANGOSTA 4.2, CALLEJON 3.2). Pon
  banquetas con `banda`. Los callejones de losa pueden ir sin banqueta.
- Plantas y muebles del juego con `mata`/`arbol`: pino_1..3, fresno_3..5, tabachin_3, tabachin_5 (busca más en `scripts/kit_catalog.gd` y `scripts/verdor.gd`).
- La gente y los coches estacionados salen solos: `piso` y `banda` anotan plazas y banquetas, y `pon` anota las bancas. Si pones
  bancas sin `pon`, llama a `asiento`. El carácter del distrito (cuánta gente, qué ropa, qué coches) va en `CARACTER`, en
  `scripts/ciudad_vida.gd`.
- Densidad: de 500 a 1,500 piezas por distrito urbano. `vivir(mundo)` es para letreros, agua que se mueve y pocas luces.

## Trazo (`<id>_trazo.gd`)
Todo estático y sin guardar estado: se usa desde varios hilos. `calles()` regresa [nombre, línea, media, piso]; los cruces se
unen solos y las puntas a menos de 16 m de una calle de la isla se pegan a ella. Cada calle nueva debe conectar por las dos
puntas o terminar en una plaza. Entre calles casi paralelas deja 24 m o más. No llames desde aquí a `CityGrid` ni a `StreetPlan`
(salvo sus constantes). `relieve(p, y)` cambia el terreno (cuadrícula de 4 m); suaviza las orillas.

## Probar
`bash tools/ciudad/turno.sh prueba <id> --vistas=<archivo> --out=<carpeta> [--aerea] [--fps] [--noche]`
Usa una carpeta propia dentro del scratchpad para vistas y fotos. Formato de cada línea: `nombre x alto z  x alto z` (cámara y a dónde mira, altos
sobre el suelo; 1.7 es a la altura de una persona). Tarda unos 20 s, y 55 s cuando cambió el trazo; hay turnos, así que puede
esperar: usa un límite de tiempo de 600000 ms. **Mira tú las fotos** con Read (de calle, de techos y aérea), corrige y repite hasta que quede
al nivel de las imágenes de referencia. Junta los cambios antes de probar. La prueba imprime repetidos, rechazos y pendientes fuertes.

## Terminado cuando
1. Se ve bien en al menos 8 fotos a nivel de calle de lugares distintos, 2 de techos y la aérea, revisadas por ti.
2. Cero errores de código, cero pares iguales a menos de 34 m, sin avisos de calles sin trazar ni pendientes fuertes nuevas.
3. `--fps` en 3 vistas de calle: menos de 400 llamadas de dibujo y de 2.5 millones de triángulos en cada una.
4. Reporte corto: qué lugares únicos hay con sus coordenadas (X, Z), cuántas piezas y modelos, las 4 mejores vistas (la línea
   completa, para repetirlas), lo que quedó pendiente y lo que haya que cambiar en la base.
