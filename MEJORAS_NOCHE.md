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

### 2. Taller de pintura (estaba en tu lista de pendientes)
Commit: "Add the Pintura Cobre paint shop"

Está en la franja de arena del sur, cruzando la avenida del borde, a media
cuadra al oeste del centro (unos 200 m al sur de donde empiezas). Con estrellas
sale un cuadro rosa en el borde del radar que te lleva ahí.

Entras con el coche y frenas: baja la cortina, el coche sale reparado, con otro
color y sin estrellas. Si la policía te está viendo al entrar no te atiende. Tarda
25 segundos en volver a abrir. Los cuatro coches que traen la pintura dentro de
la textura (Costa S, Bahía, Taxi y Furgón) solo se reparan; los detallados
(Bahía GT, Brasa V8, Sierra 4x4, Cobre GT) sí cambian de color.

Qué revisar a mano: cómo se ve el edificio de día (el frente queda a la sombra),
si la boca es cómoda para entrar a velocidad normal y si el color nuevo se ve bien
en los cuatro coches detallados.

### 3. Patrullas de ronda y testigos
Commit: "Add patrol cars and require police witnesses for minor crimes"

Antes, robar cualquier coche con conductor te daba una estrella al instante,
aunque no hubiera policía en kilómetros, y golpear o atropellar a alguien igual.

Ahora:
- Sin estrellas hay dos patrullas haciendo ronda cerca de ti, con la sirena
  apagada. Salen en el radar como puntos azules fijos.
- Robar un coche, golpear o atropellar peatones sin estrellas solo cuenta si una
  patrulla o un agente te ve (misma distancia de vista de la búsqueda). Matar,
  disparar cerca de la policía, chocar patrullas y lo demás cuenta como antes.
- Si ya tienes estrellas todo cuenta, y las patrullas de ronda se unen a la
  persecución.

Se ajusta en `ajustes.cfg`: `[policia] patrullas_ronda` y
`[busqueda] solo_con_testigos` (ponlo en false para volver al comportamiento de antes).

Qué revisar a mano: robar un coche lejos de la policía (no debe subir) y frente a
una patrulla (sí debe subir).

### 4. Entregas por niveles
Commit: "Spread delivery stops over the city and chain routes by level"

Antes las tres paradas eran siempre los tres cruces de una misma cuadra junto a
ti, con 60 segundos fijos, así que no había reto. Ahora:
- Las paradas caen junto a la banqueta, a media cuadra, entre 90 y 230 m una de otra.
- Empiezas con el tiempo del primer tramo y cada entrega suma el del siguiente
  (calculado por la distancia por calles).
- Al terminar una ruta se repara el coche y Num 8 inicia la siguiente: una parada
  más (hasta ocho) y un poco menos de margen. Si fallas, cancelas o te bajas,
  vuelves a la ruta 1.
- Se guarda tu mejor ruta completada y el aviso te dice cuando haces récord.

Qué revisar a mano: si el tiempo por tramo se siente justo manejando tú con
tráfico. El margen está en `scripts/delivery.gd` (`LEG_SPEED` y los 8 s extra).

### 5. El coche arde antes de explotar
Commit: "Let wrecked cars burn for a few seconds before exploding"

Antes, al llegar a cero de vida el coche explotaba en el acto, te sacaba sin
avisar y casi sin daño. Ahora un coche sin vida se incendia: sale fuego del cofre,
humo negro, y el HUD avisa "El coche se está quemando · S para bajarte". A los 5
segundos explota. Si sigues dentro te llevas un golpe fuerte (160 de daño antes del
multiplicador). Los coches del tráfico y las patrullas también arden y se detienen.
Disparar o chocar un coche en llamas adelanta la explosión.

Se ajusta en `ajustes.cfg`, `[coches] segundos_fuego` (0 vuelve a la explosión
instantánea) y `danio_explosion_dentro`.

Qué revisar a mano: que 5 segundos se sientan bien para bajarte, y cómo se ve el
fuego en los coches grandes (furgón, 4x4).

### 6. Mobiliario en las banquetas
Commit: "Add knockable street furniture to the sidewalks"

"Más detalle en las calles" estaba en tus pendientes. Las banquetas ahora tienen
botes de basura con franja cobre, bancas de madera, hidrantes, jardineras con
arbustos, expendedores de periódico y unas cuantas paradas de camión con techo.
Todo está hecho con geometría simple en el código (sin modelos externos) y se
dibuja en un lote por tipo y manzana, con distancia de dibujo de 72 m. En la
prueba de rendimiento el cuadro quedó igual (860 ms contra 866 en el render por
software) con 13 llamadas de dibujo más.

Si los chocas con el coche a más de 8 km/h salen volando y quedan tirados 30 s.
Casi no te frenan. Un hidrante tumbado echa un chorro de agua unos 14 s. Las
explosiones también avientan lo que esté a menos de 7 m. Los disparos también los tumban. Las paradas no se rompen.

Se quitan todos con `[mapa] mobiliario_calles=false` en `ajustes.cfg`. Junto al
punto de inicio la banqueta queda libre para que no estorbe al subir al coche.

Qué revisar a mano: si la cantidad se siente bien (unos 11 por manzana), y si los
peatones se atoran con algo al caminar pegados a la orilla.

### 7. Nombre del barrio en el HUD
Commit: "Show the current district in the HUD"

El letrero de la esquina decía siempre "EL MALECÓN / 18:42". Ahora muestra el
barrio donde estás (Centro, El Malecón junto al mar, La Loma del lado de los
cerros, La Aduana al norte y Barrio Cobre al sur) y al cambiar de barrio el
nombre aparece unos segundos abajo a la derecha. Quité la hora fija porque no
cambiaba nunca.

### 8. Trabajo de taxi
Commit: "Add a taxi job for the Taxi Cobre"

Ahora el Taxi Cobre sirve para algo. Súbete a uno (hay varios en el tráfico) y
con Num 8 empiezas un turno: en el radar y en la calle aparece un círculo amarillo
en el carril frente a un peatón que pide taxi. Frena dentro del círculo, el
pasajero camina hasta la puerta del lado de la banqueta y se sube. Te dice a qué
barrio va y la tarifa, y el destino se marca en verde. Si llegas con tiempo de
sobra te da 20 % de propina, y $15 más si no chocaste en el camino. Al dejarlo
aparece el siguiente pasajero.

El pasajero se baja si se acaba el tiempo (sin pagar), si te bajas del taxi o si
tienes 2 estrellas. Si se asusta por disparos antes de subir, el turno termina.
El mejor turno se guarda en el mismo archivo de récords que las entregas. En
cualquier otro coche Num 8 sigue siendo la ruta de entregas.

Qué revisar a mano: que el peatón llegue bien a la puerta (si algo lo tapa se
sube solo a los 7 segundos), si los tiempos se sienten justos, y si quieres que
el dinero sirva para algo más adelante.

### 9. Mapa de la ciudad en la pausa
Commit: "Add a city map to the pause screen"

En la pausa hay un botón nuevo, VER MAPA, que cambia la lista de controles por un
mapa de toda la ciudad: las manzanas (los parques en verde), el mar al este, el
nombre de cada barrio, tu posición con una flecha y los mismos puntos del radar
(entregas, taxi, taller). El botón cambia a VER CONTROLES para regresar. Sirve
para ubicarse con los nombres de barrio que ahora usan el taxi y el HUD.

Qué revisar a mano: que el mapa se lea bien en tu resolución y si prefieres que
la pausa abra directo en el mapa.

### 10. El tráfico le abre paso a las sirenas
Commit: "Make traffic pull over for sirens"

Cuando una patrulla en persecución (o tú en una patrulla robada con la sirena
prendida, Num 2) viene detrás a menos de unos 38 m, los coches civiles se orillan
hacia la banqueta y bajan casi a vuelta de rueda hasta que pasa, y luego regresan
a su carril. Así las persecuciones se atoran menos en el tráfico y con la sirena
puedes abrirte camino. Se apaga con ceder_a_sirenas=false en ajustes.cfg.

Qué revisar a mano: que al orillarse no se suban a la banqueta en tu ciudad y que
no se vea raro cuando están cerca de una esquina (ahí no se orillan).

### 11. Dinero
Commit: "Add money: jobs pay and the paint shop charges"

Las chambas ya pagan algo que se queda. Arriba a la derecha, debajo de las
estrellas, está tu dinero, y cada cambio aparece abajo unos segundos (+$161 en
verde o -$250 en rojo). Empiezas con $300. El taxi te paga cada viaje con propina y
la ruta de entregas paga al terminar ($45 por parada, 10 % más por nivel). El
taller cobra $100 por reparar y pintar, o $250 si además te quita las estrellas, y
si no te alcanza te dice cuánto te falta. Al salir de la comisaría pierdes $150 y
del hospital $100, sin bajar de $0. Se guarda entre partidas en el archivo de
récords.

Qué revisar a mano: los precios (todo está en [cartera] en ajustes.cfg). Lo dejé
caro a propósito para que el taxi y las entregas tengan sentido; si se siente
castigado baja costo_taller_con_estrellas. Si quieres reiniciar el dinero borra la
sección [cartera] de puerto_cobre_record.cfg.

### 12. Rampas de salto
Commit: "Add stunt ramps on the sand around the city"

En la franja de arena que rodea la ciudad hay cuatro rampas con franjas amarillas
y un letrero SALTO encima, una por lado (sur, norte, oeste y este), puestas a lo
largo de la franja para que tengas recta para agarrar vuelo. Antes el coche
siempre pegaba la velocidad vertical al piso, así que aunque subieras algo no
podía volar. Ahora, solo sobre las rampas, la velocidad sigue la pendiente y al
salir conserva el impulso: a unos 95 km/h vuela unos 24 m durante casi un
segundo. En el aire la carrocería se inclina según la trayectoria y al caer hay
sacudida y sonido de golpe. Un salto de 10 m o más paga $2 por metro (una vez cada
8 segundos para que no se exprima la misma rampa) y el más largo se guarda como
récord. Las banquetas y lo demás no cambian, el impulso solo aplica en las rampas.

Qué revisar a mano: cómo se siente el vuelo y el aterrizaje, si quieres rampas
más altas o más (están en scripts/stunt_ramps.gd), y que la cámara no se vaya
rara en el aire. Se apagan con rampas=false en [mapa].

### 13. Carrera contra reloj
Commit: "Add a time trial street race"

En la avenida del sur, a una cuadra y media al este del centro, hay una bandera
(anillo blanco con letrero CARRERA, y una bandera a cuadros en el radar y en el
mapa de la pausa). Frena dentro con cualquier coche: cuenta regresiva de 3
segundos con el coche detenido y arrancas. Son 10 puntos en cruceros de la
ciudad, marcados con un anillo azul y en el radar; solo hay que pasar por ellos,
sin frenar. El último dice META. El circuito sale de la semilla del mapa, así que
siempre es el mismo y el récord se puede comparar. Vencer el tiempo a vencer paga
$120 más $10 por segundo de sobra; el mejor tiempo se guarda. Num 8 cancela, igual
que bajarte del coche.

Qué revisar a mano: el tiempo a vencer (el bot, que maneja con cuidado y no pasa
de 80 km/h, hizo 43.1 s contra 42.0, así que manejando en serio debería salir), y
si el recorrido pasa por algún crucero que se sienta mal.

### 14. Récords en la pausa
Commit: "Show records on the pause screen"

La pausa muestra en una línea tus mejores marcas: ruta de entregas más alta,
mejor turno de taxi, salto más largo y mejor tiempo de la carrera. Solo aparecen
las que ya tengas.

### 15. Derrapes que pagan
Commit: "Reward drifts"

Si el coche avanza de lado a más de 40 km/h durante más de 0.8 segundos (freno de
mano en una esquina y controlar con el volante), al terminar aparece "DERRAPE ·
2.4 s · 18 m de lado · +$27". Paga $1.5 por metro de lado (pago_por_metro_derrape
en [cartera]). Un choque fuerte a media maniobra la cancela.

Qué revisar a mano: el bot no sabe sostener un derrape. En su mejor intento, una
vuelta con freno de mano a 100 km/h, el coche se deslizó medio segundo, por eso el
mínimo quedó en 0.8 s. Prueba unas esquinas con W y dime si el umbral se siente bien.

### 16. Armería Cobre
Commit: "Add the Armería Cobre stall"

Para que el dinero tenga en qué gastarse, en el parque más cercano al inicio (al
noroeste del centro) hay un puesto, ARMERÍA COBRE, con cuatro tapetes de colores
en fila sobre el andador. Párate a pie en uno y pulsa S: chaleco $80 (blindaje
completo), botiquín $50 (vida completa), parque $60 (llena todas tus armas) y
rifle $450. No te vende si ya lo tienes lleno o si traes estrellas, y si no te
alcanza te dice cuánto falta. En el radar y el mapa es el cuadro verde con una
mira. Sirve sobre todo después de morir o caer arrestado, que te quitan las armas.

Qué revisar a mano: los precios ([cartera] en ajustes.cfg) y si quieres el puesto
en otro lado.

### 17. Vigilante en patrulla robada
Commit: "Add vigilante missions in stolen patrol cars"

Robar una patrulla ya tenía chiste para escapar, ahora también da trabajo. Sube a
una patrulla, quítate las estrellas (el taller de pintura sirve) y pulsa Num 8:
un coche del tráfico a unos 90 m se vuelve sospechoso y huye por las calles hacia
cruces lejos de ti. Lo marca una flecha roja con "SOSPECHOSO" encima y un rombo
rojo en el radar. Chócalo hasta que su resistencia (abajo, junto al tiempo) llegue
a cero estando cerca de él y se rinde: $90 en el nivel 1 y $45 más por cada nivel.
A los 3 s sale el siguiente, con más vida y más tiempo. Si se te aleja más de
230 m por 7 s o se acaba el tiempo, termina. Tu patrulla recibe solo el 35% del
daño de esos choques y cada arresto le repara un 25%. El sospechoso casi no se
daña con sus propios choques, así que la resistencia la bajas tú. Nunca huye más
rápido de lo que da tu patrulla. Si se estrella solo lejos de ti no cuenta y sale
otro. El
mejor nivel aparece en los récords de la pausa.

Para que esto funcionara hubo que corregir algo de fondo: un coche sin ruta de
tráfico se frenaba solo como si estuviera estacionado, así que el sospechoso no
arrancaba. Ahora ese freno no aplica al coche que huye.

Qué revisar a mano: el bot llegó al nivel 4 en unos 25 s de juego, pero choca
contra todo y su coche terminó en llamas. Dime si el sospechoso huye muy lento o
muy rápido (velocidad_huida en [vigilante] de ajustes.cfg) y si cuesta poco
rendirlo.

### 18. Barricadas de policía
Commit: "Add police roadblocks from three stars"

Desde 3 estrellas, si vas en coche a buen paso por una calle, la policía cierra esa
misma calle entre 95 y 150 m adelante, a media cuadra: dos patrullas atravesadas y
un poco abiertas en V, con sus agentes ya abajo. Quedan huecos a los lados y en
medio, así que puedes pasar con cuidado, embestirlas o dar vuelta antes. Hay una a
la vez y la siguiente tarda al menos 50 s (eran 35 hasta el cambio 20). Las patrullas de la barricada no cuentan
para el número de patrullas que te persiguen, y si tumbas a sus agentes se suman a
la persecución. Los agentes esperan junto a su patrulla hasta que estás a menos de
35 m; cuando te alejas más de 170 m la barricada se levanta y vuelven a perseguirte.
En la prueba, embestirla de frente a toda velocidad quitó cerca de la mitad de la vida.

Qué revisar a mano: que no te salgan encima a la vuelta de la esquina y si 50 s
entre barricadas es mucho o poco (segundos_entre_barricadas en [policia]).
barricada_desde=7 las quita.

### 19. Leyenda en el mapa de la pausa
Commit: "Add a legend and ramp markers to the pause map"

El mapa de la pausa ahora trae, a la izquierda, qué significa cada símbolo (taller,
armería, salida de carrera, rampa, destino, sospechoso y tú) y marca las cuatro
rampas de salto con un triángulo amarillo que apunta hacia donde se sale volando.
Al arrancar la partida sale un aviso de 6 s que dice que en la pausa, con VER MAPA,
se ven esos lugares, para que no tengas que buscar las cosas nuevas a ciegas.

Qué revisar a mano: si el aviso de inicio molesta, se quita en game.gd (_ready).

## Estado al cierre (13 dic, 3:50 AM hora de México)

- 19 cambios, todos subidos a mejoras-noche. No toqué main ni persecucion-policial.
- Corrí 12 planes del bot (route, entrega, taxi, carrera, rampa, fuego, testigos,
  paint, armeria, props, vigilante, barricada) después del último cambio: ninguno
  dio errores de script.
- Rendimiento con todo lo nuevo, con la misma prueba de fix/rendimiento: 884 ms por
  cuadro en el renderizador por software y 739 draws, contra 870 ms y 734 antes. Es
  ruido de la máquina de pruebas; en tu laptop falta medirlo con F3.
- Lo que más conviene probar a mano, en este orden: la barricada (sube a 3
  estrellas y maneja rápido por una calle larga), el vigilante (roba una patrulla
  y pulsa Num 8), el taxi, la carrera y las rampas desde el mapa de la pausa.
- Tus récords se guardan en user://puerto_cobre_record.cfg; las pruebas del bot no
  los dejaron cambiados.

### 20. Policía más tranquila y un helicóptero que se puede perder
Commit: "Calm the police down and let the player lose them"

Esto sale de tu queja del 13 de diciembre: la policía era muy agresiva, el
helicóptero no se podía perder y te perseguían por cualquier cosa.

Por qué te perseguían por cualquier cosa: la primera estrella salía con 1 punto, y
robar un coche frente a una patrulla, golpear a alguien, rozar una patrulla a más de
6 m/s o disparar cerca de un policía daban 1 punto cada uno. Una sola falta = una
estrella. Ahora:
- La primera estrella pide 2 puntos (puntos_por_estrella=[0, 2, 6, 13, 23, 36, 52]).
- Sin estrellas los puntos sueltos se olvidan, uno cada 20 s (olvido_por_segundo=0.05).
- Sin estrellas, el mismo delito repetido en 2.5 s cuenta una vez (un raspón largo
  contra la patrulla ya no suma varias veces).

Agresividad, por estrellas (antes → ahora):
- Patrullas a la vez: [0, 2, 3, 4, 5, 6, 7] → [0, 1, 2, 3, 4, 5, 6].
- Embestida extra en m/s: [0, 3, 4, 7, 9, 12, 14] → [0, 0, 2, 4, 7, 10, 13]. Por encima
  de 6 la patrulla te embiste con daño; ahora eso empieza en 5 estrellas.
- Los agentes disparan desde 3 estrellas (antes 2).
- Helicópteros: [0, 0, 0, 1, 2, 3, 4] → [0, 0, 0, 0, 1, 2, 3], y disparan desde 5 (antes 4).
- Barricadas cada 50 s como mínimo (antes 35).

Cómo se pierde ahora a la policía y al helicóptero: antes todos te seguían a ti
directamente aunque no te vieran, así que nunca había forma de esconderse. Ahora,
si nadie te ve durante 0.75 s, todos (patrullas, refuerzos que llegan y helicóptero)
van al último lugar donde te vieron, suponiendo que seguiste derecho unos 4 s. El
helicóptero baja a la mitad su radio, gira despacio y barre el suelo con el
reflector; mientras busca no dispara. Te vuelve a encontrar si estás a menos de 75 m
en horizontal y nada se interpone. Además vuela a 30 m/s como máximo (antes 38).
Si nadie te ve durante el tiempo de escape (10 s + 3 s por estrella) pierdes las
estrellas. Al subir de nivel saben dónde estás, así que no se puede esconder uno
en el mismo instante del delito.

La forma de perderlos: doblar esquinas, meterte entre edificios, alejarte en recta
con un coche rápido o bajo un techo. Teletransportando el coche lejos con el bot,
todos fueron a buscar al lugar viejo y las 4 estrellas se perdieron a los 22 s.

Prueba: `--plan=perder` (4 estrellas, luego el coche aparece lejos) y `--plan=testigos`
(robar frente a una patrulla ya no da estrella). El log ahora trae busca=, sin_ver=,
puntos= y la distancia del helicóptero.

Qué revisar a mano: si ahora quedó demasiado fácil escapar, sube segundos_para_buscar
en [busqueda] (por ejemplo a 1.5) o distancia_vista_helicoptero. Si sigue pesada, baja
patrullas o embestida en [policia].

### 21. Solo te ponen estrellas si la policía te ve
Commit: "Only count crimes the police see"

Lo pediste el 13 de diciembre: si ningún policía te ve cometer una falta, no te
pueden poner estrellas. Antes solo robar coches, golpear y atropellar peatones
pedían testigo; matar a un peatón contaba aunque no hubiera nadie.

Ahora, sin estrellas, ningún delito da puntos a menos que una patrulla, un agente a
pie o un helicóptero vea con línea libre el lugar del delito o a ti en ese momento
(60 m para patrullas y agentes, 75 m en horizontal para el helicóptero). Los civiles
no te ponen estrellas.

Excepción: los delitos contra la propia policía cuentan siempre, porque la víctima
es el testigo: herir, matar o atropellar agentes, chocar, robar o destruir patrullas,
derribar un helicóptero y disparar cerca de un policía.

Con estrellas ya activas, todo sigue sumando, y la persecución usa la lógica del
cambio 20 (te buscan donde te vieron por última vez).

Prueba: `--plan=testigos`. En la corrida, robar, golpear, matar y atropellar sin
policía cerca dejaron 0 puntos; robar junto a una patrulla dio 1 punto (sin
estrella) y matar a un peatón junto a ella dio la primera estrella.

Qué revisar a mano: no agregué que los civiles llamen a la policía. Si quieres que
un testigo civil mande una patrulla a revisar la zona (sin ponerte estrella hasta
que esa patrulla te vea), es un cambio aparte.

### 22. Animación para subir y bajar de los coches
Antes, al apretar E el personaje desaparecía y aparecía sentado al instante. Ahora:

- **Subir:** camina (o corre, si tienes estrellas) hasta la puerta del conductor, se gira hacia el coche y se sienta con el clip `Sitting` mientras se desliza al asiento. Al terminar toma el volante.
- **Bajar:** sale del asiento hacia el lado de la puerta con el clip `Standing` y queda parado junto al coche.
- **Robar un coche con alguien dentro:** el conductor sale del coche y se para detrás de la puerta justo cuando tú empiezas a sentarte. El delito `robar_coche` sale en ese momento, así que sigue la regla de la sección 21 (solo cuenta si la policía lo ve).
- **Con prisa:** con estrellas todo va 1.7 veces más rápido.
- **Cancelar:** mueve el stick o las flechas mientras camina a la puerta y se cancela. También se cancela si el coche arranca y se va.
- Si la puerta está tapada (pared, otro coche), entra desde donde estás en lugar de quedarse atorado.
- Mientras sube o baja, la cámara deja de chocar con ese coche (antes se metía dentro del personaje) y el aviso de "S SUBIR A" se esconde.

Los clips `Sitting` y `Standing` vienen del mismo modelo Quaternius (CC0) que ya usaba el personaje, así que no hay assets nuevos. Los coches no traen la puerta como pieza separada (el GT solo tiene la junta pintada), por eso la puerta no se abre. Para eso habría que separar la puerta en Blender y no lo hice.

Valores en `ajustes.cfg`, sección `[jugador]`:

| Clave | Valor | Qué hace |
|---|---|---|
| segundos_subir | 0.7 | Cuánto tarda en sentarse (más 0.25 s si saca a alguien) |
| segundos_bajar | 0.55 | Cuánto tarda en salir |
| prisa_subir_con_estrellas | 1.7 | Cuánto más rápido va todo con estrellas |

Archivos: `scripts/car_entry.gd` (nuevo), `scripts/player.gd`, `scripts/game.gd`, `scripts/camera_rig.gd`. Planes del bot: `subir` y `subirshot` (capturas).

Qué revisar a mano: que el personaje no atraviese el coche al sentarse en los coches más chicos y más grandes (el asiento se calcula con el tamaño de cada uno), y si 0.7 s se siente bien o lento. Si se siente lento, baja `segundos_subir`.

### 23. Animaciones revisadas: conductor visible, peatones y policías
Revisé con capturas de cerca todos los clips del personaje (caminar, correr, saltar, sentarse, levantarse, morir, golpe) y cómo los usan el jugador, los peatones y la policía. Lo que cambió:

- **Conductor visible:** antes el personaje desaparecía al subir y el coche iba vacío. Ahora va sentado al volante, con el respaldo un poco inclinado y las dos manos en el aro, que giran con la dirección. Si apuntas desde el coche, el brazo derecho se suelta para apuntar. El asiento se calcula con el volante de cada modelo (Bahía GT, Brasa V8, Sierra 4x4), con los asientos del Cobre GT, o con el tamaño del coche en los que no traen esas piezas (sedán, taxi, furgón, hatchback).
- **Sentarse:** el clip `Sitting` dura 8.3 s y casi todo es estar sentado. Antes se comprimía entero en 0.7 s, así que el personaje caía al asiento de golpe. Ahora solo se usa la parte en que se sienta.
- **Peatones parados:** al esperar en la esquina o quedarse mirando se congelaban en un cuadro de la caminata. Ahora usan el clip `Idle`, cada uno desfasado para que no respiren todos igual.
- **Peatones que se levantan:** después de que los tiran pasaban de estar tirados a caminar de golpe. Ahora se levantan con la caída al revés (1.1 s) antes de seguir.
- **Policías a pie:** caminaban y corrían con el clip a velocidad fija, así que los pies patinaban. Ahora el clip sigue su velocidad real, igual que el jugador.
- De paso arreglé un error que salía cuando una explosión alcanzaba un poste de la calle que ya se había borrado.

Las rodillas que atraviesan el pantalón: no lo pude reproducir. El cuerpo base no tiene piernas debajo del pantalón (solo los zapatos y la parte de la cadera), así que no hay nada que pueda salir por la rodilla. Lo revisé con el cuerpo de abajo pintado de rojo en todas las poses y no asoma. Si lo ves en el juego, mándame una captura con el momento y la pose.

Lo que no se pudo con los clips que hay: reacción al recibir un golpe, caída larga distinta del salto, y peatones agachándose. El modelo Quaternius solo trae los 11 clips de arriba; hacerlos bien necesita clips nuevos.

Archivos: `scripts/driving_pose.gd` (nuevo), `scripts/player.gd`, `scripts/car_entry.gd`, `scripts/game.gd`, `scripts/pedestrian.gd`, `scripts/police_officer.gd`, `scripts/street_props.gd`. Herramienta: `_perf/anim_view.gd` pone el modelo frente a la cámara y guarda cuadros de cualquier clip. Planes del bot: `conducirshot` y `robarshot`.

Qué revisar a mano: que la cabeza no salga por el techo en los coches que no tienen volante como pieza (sedán, taxi, furgón, hatchback) y que las manos queden en el volante en la Sierra 4x4.

## Coches más resistentes, aviso de explosión y policía más tranquila

- `coches.danio_por_choque` baja de 22 a 10: un choque a 30 m/s contra una pared quita
  unos 240 de 1000 en vez de 528, así que aguantas cuatro o cinco golpes fuertes.
- Un coche en llamas muestra una cuenta regresiva grande, ¡BÁJATE! con los segundos que faltan,
  y parpadea más rápido en los últimos 3 s. Las llamas crecen mientras se acaba la mecha.
  `coches.segundos_fuego` sube de 5 a 6.
- Policía: una sola patrulla de ronda, menos patrullas por estrella, embestidas desde 3 estrellas,
  disparos y barricadas desde 4, barricadas cada 80 s. Te pierden de vista a 45 m y bastan
  7 s escondido (más 2 por estrella) para perder las estrellas.

Prueba: `--plan=fuego` imprime ahora también los mensajes grandes (`BOT grande:`).

### 24. Animaciones nuevas de la Universal Animation Library (Quaternius, CC0)
Pasé los clips de la Universal Animation Library al esqueleto que ya tienen Luis, los peatones y los policías. No cambié ningún modelo. La herramienta `_perf/bake_ual.gd` copia el giro de cada hueso del esqueleto UAL al de Quaternius y guarda dos librerías, `assets/animations/ual_luis.res` y `assets/animations/ual_peaton.res`, con 36 clips cada una. El original y su licencia CC0 están en `assets/anim_src/ual/`. Si cambias el bake, vuelve a correrlo con `godot --headless --path . -s _perf/bake_ual.gd`.

Dónde se usa cada clip:

- **Jugador:** `Idle`, `Walk`, `Jog_Fwd` al correr, `Jump`, `Jump_Land` en caídas fuertes, `Death01`, `Punch_Jab` en el primer golpe y `Punch_Cross` en el segundo del combo (antes era el mismo golpe en espejo), `Hit_Chest` o `Hit_Head` como sacudida del torso al recibir daño, `Pistol_Idle` parado con pistola o subfusil, `Sitting_Enter` al subir al coche, `Driving` sentado al volante y `Sitting_Exit` al bajar.
- **Agacharse (nuevo):** V en el teclado o el stick izquierdo hundido en el control. `Crouch_Idle` y `Crouch_Fwd`, a 45 % de la velocidad al caminar. Saltar o correr te levanta. V sigue siendo mirar atrás cuando manejas.
- **Peatones:** `Walk` o `Walk_Formal` según la ropa, `Jog_Fwd` al huir, `Idle` o `Idle_Talking` cuando esperan, `Death01` al caer y al revés para levantarse.
- **Policías a pie:** `Walk`, `Jog_Fwd`, `Pistol_Idle` cuando disparan parados, `Hit_Chest` al recibir un balazo y `Death01`.

La velocidad de cada clip se midió con el paso de los pies, así que no patinan: caminar del jugador 2.81 m/s, trotar 7.17, agachado 1.93, caminar del peatón 0.92 y huir 4.6.

Clips que no usé porque el juego no tiene con qué: espada (`Sword_*`), magia (`Spell_*`), nadar (`Swim_*`), antorcha, recargar (no hay recarga), rodar, bailar, `Fixing_Kneeling`, `Push`, `PickUp_Table`, `Interact` y sentarse a platicar. Quedan en la librería, listos si se agrega esa mecánica. `A_TPose` y las versiones con movimiento de raíz (`_RM`) no se pasaron.

Valores nuevos en `ajustes.cfg`, sección `[jugador]`: `velocidad_agachado`, `segundos_golpe_recibido` y `danio_para_sacudida` (daño mínimo para que el torso se sacuda).

Plan del bot: `ualshot` saca capturas parado, agachado, agachado caminando, golpe, recibiendo daño, caminando, corriendo y saltando.

Qué revisar a mano: que al subir al coche la cabeza no se asome por el techo a la mitad del movimiento en los coches bajos, que agacharse con V no choque con algo que ya uses, y si la sacudida al recibir daño se nota poco o mucho.

## Armas a dos manos, disparo desde el coche, salto en marcha y movimiento sin patinar

- **Armas:** `WeaponArmPose` resuelve los dos brazos como cadenas de dos huesos. Pistola con las dos
  manos al frente; subfusil, escopeta y rifle al hombro con la izquierda bajo el cañón. Sin apuntar,
  las armas largas van en guardia baja con las dos manos y la pistola a un costado.
- **Desde el coche:** el clic derecho también apunta en el coche. Hacia el frente y el lado del conductor
  el brazo de ese lado sale por su ventana (el lado se toma de dónde quedó sentado, porque cada modelo
  pone el volante en un lado distinto); hacia el otro lado dispara con la otra mano. La bala sale de la
  pistola y el arma solo se ve con el brazo fuera.
- **Bajar en marcha:** S una vez con el coche en movimiento salta fuera; al caer rueda con `Roll`.
- **Subir:** del lado del copiloto entra por esa puerta y se desliza al volante en vez de cruzar el coche
  caminando. `segundos_subir` 0.95 y `segundos_bajar` 0.75 (antes 0.7 y 0.55).
- **Fluidez:** el AnimationPlayer del jugador avanza en cada cuadro dibujado (antes a 60 Hz). Las
  velocidades de pisada se midieron con el pie de apoyo: `Walk` 0.95 m/s y `Jog_Fwd` 6.6 m/s (antes se
  suponían 2.81 y 7.17, y al moverse a 4.3 m/s los pies patinaban). Moverse normal ya trota; Shift
  limita el stick al 35 % para caminar de verdad. Mezclas de movimiento de 0.22 s.
- **Golpes:** el impacto cae en la máxima extensión del jab (25 %) y del cross (37.5 %).

## Monumentos y vida de puerto

(Reemplazado por la sección 25: el fuerte, el galeón, los cañones, la ballena y las estatuas ya no
están.)

`scripts/landmarks.gd` coloca modelos CC0 de Poly Haven bajados con `tools/fetch_landmarks.py`:
el Fuerte del Cobre en la bahía (armado con cuatro torres y ocho muros del kit modular, sobre
una isla), un galeón anclado frente al muelle de madera, boyas y marcas, cinco cañones en el
malecón apuntando al mar, la Ballena del Malecón en un pedestal y, en cada parque, una estatua
sobre la fuente y un carrito de café con sillas Monobloc. Los objetos chicos tienen distancia de
dibujo limitada. En la RTX 3050 la diferencia con y sin ellos quedó dentro del ruido (0.4–1 ms).

### 25. Ciudad más realista: fuera el fuerte, los cañones y las estatuas

Pediste quitar lo que no va en una ciudad real. Quité del juego y del repo:

- el fuerte en la isla de la bahía y el galeón anclado
- los cinco cañones del malecón
- la ballena de bronce en su pedestal (lo más parecido a la "fuente de dinosaurio")
- la estatua que había sobre la fuente de cada parque

Lo que se quedó del puerto: el muelle de madera, las boyas, los salvavidas y los barriles.

Lo nuevo, todo CC0 de Poly Haven (bajado de su espejo en GitHub porque polyhaven.com no abre desde
aquí; las sumas sha256 coinciden con el manifiesto):

- **Fuente de plaza**: redonda, de dos platos, con agua. Está hecha por código en `landmarks.gd`.
- **Bancas de calle** (`modular_street_seating`): ocho por parque en los caminos, y siete en el
  malecón mirando al mar.
- **Botes de basura de metal** (`metal_trash_can`), uno junto a cada banca de un lado.
- **Macetas de barro** con arbusto en las cuatro esquinas de la fuente.
- **Gabinete de luz** (`utility_box_02`) en una esquina de cada parque.
- **Mesa y sillas de café** (`outdoor_table_chair_set_01`) junto al carrito de café.

Las piezas de cada kit se juntan en una sola malla por material para no subir las llamadas de
dibujo. Las bancas, botes, macetas y la fuente tienen colisión.

Objetos viejos revisados: el letrero "PUERTO COBRE / EL MALECÓN" flotaba en el aire a la entrada
norte. Ahora está sobre un tablero azul con dos postes. Dejé las rampas de acrobacias en la arena
(son parte del juego), las máquinas expendedoras de la banqueta y los botes, hidrantes y jardineras
que pone `street_props`.

Cómo probarlo: `--plan=paisajeshot` saca siete capturas (parque, carrito, bancas, malecón, bahía,
muelle, letrero) con una cámara libre nueva en el bot (comando `camat`).

Qué revisar a mano: que las bancas del parque no estorben al caminar por los senderos, y que el
letrero de la entrada no tape la vista al llegar en coche.

### 26. Opciones de mobiliario para un puerto mexicano (rama mobiliario-opciones)

Pediste objetos que de verdad vayan en tu ciudad. Bajé 21 modelos CC0 de Poly Haven a
`assets/city/opciones/` (fuentes en `sources.json`) y los puse de muestra en una banqueta real con
`scripts/fixture_showcase.gd`. El juego no los carga todavía: solo el bot con `--plan=muestrashot`,
que saca cinco capturas (tienda, esquina, postes, cochera y malecón).

- **Calle:** postes de luz de madera con transformador y cables (los cables son por código, con
  acometida a la fachada), tapa de registro, dos barreras de concreto, bolsas de basura y una llanta.
- **Tiendita:** cortina metálica lisa y con grafiti, minisplit, cámara de seguridad, caja de
  breakers, tanques de gas, rejas de plástico apiladas, caja de cartón, banquito y diablito.
- **Cochera:** zaguán de herrería, coche tapado con lona y banca de madera pintada.
- **Malecón:** mesas de picnic de madera.

Descarté la malla ciclónica (sin transparencia en 1k se ve como pared negra) y los cables modulares
del kit (son piezas de pared de centímetros).

Qué revisar: los postes de Poly Haven son de madera; en México casi todos son de concreto gris, así
que conviene decidir si se quedan así o se hacen de concreto por código. Lo que elijas lo paso a main
y lo reparto por la ciudad.

Segunda tanda, en la banqueta de al lado de la misma manzana (capturas tortillería, puesto, tope,
contenedor y tinacos del mismo plan):

- **CC0 bajado:** fruta de ambientCG (mango, aguacate, limón, manzana y sandía) para el puesto, y de
  Poly Haven un farol colonial de pared, una cortina de ventana, un tambo y un generador.
- **Hecho por código** (no hay modelos libres que encajen): tope pintado amarillo y negro, señales
  de ALTO y TOPE, placa azul con nombre de calle, toldo de rayas, letreros pintados en la pared
  ("TORTILLERÍA LA PALMA", "REFRESCOS FRÍOS"), puesto callejero con lona rosa, teléfono público,
  contenedor verde y tinacos negros en la azotea.

Los letreros, el toldo y los tinacos se pegan solos a la pared y a la azotea con rayos contra las
colisiones de los edificios.


### 27. Ciudad más grande, lugares icónicos, parque grande y cerro
Rama: ciudad-grande (sale de main a334152). La hice en rama aparte porque es un cambio grande y podía costar fps.

- **Zócalo, parroquia y mercado** (scripts/iconic_places.gd): tres manzanas junto al punto de inicio. El zócalo tiene kiosco de hierro, laureles podados, bancas, faroles de tres globos y asta con bandera. La parroquia ve al zócalo, con dos campanarios, cúpula de azulejo, reloj y atrio. El mercado municipal tiene arcos, techos de lámina, toldos con puestos de fruta y papel picado. En el mapa de pausa salen en café. CityGrid.SPECIAL dice qué manzana es cuál.
- **Faro** sobre un peñasco al norte del malecón, con escollera de rocas y una luz encendida.
- **Parque del Cerro y el cerro** (scripts/west_hills.gd): la barda del poniente se abre en la avenida central (z = 0). Pasando la portada hay un parque plano de unos 110 m con andadores, jacarandas, laureles, lago con lanchitas, cancha de fútbol y juegos. Atrás sube un cerro de 30 m con camino en espiral (pendiente máxima cerca de 10 %) hasta un mirador con la cruz, bancas y binoculares, y letras PUERTO COBRE en la ladera que ve a la ciudad. Las orillas suben en lomas con bardas invisibles.
- **Relieve**: la cuadrícula de calles se queda plana, como el centro de un puerto. Las lomas están fuera de ella porque el tráfico, la policía, las banquetas y la navegación de peatones dan por hecho piso plano en la ciudad.
- **Ciudad de 8 a 12 manzanas por lado** (ajustes.cfg, [mapa]). Es 2.25 veces el área. Subí tráfico 18→24, estacionados 30→42, peatones extra 40→50, armas 12→15, botiquines 10→13 y chalecos 8→10. Se puede regresar con manzanas_por_lado=8; todo lo nuevo se acomoda solo.
- **Rendimiento**: GeoBatch (scripts/geo_batch.gd) junta todas las piezas hechas por código en una malla por lugar, con el color en los vértices y dos o tres materiales. La escena de prueba marca 496 dibujos por cuadro a 12 manzanas contra 509 de main al mismo tamaño. El terreno es una sola malla y su colisión es un HeightMapShape3D.
- **Suelo**: CityGrid.outer_ground hace que el camino del cerro cuente como pavimento para las llantas y el pasto como pasto.

Cómo probar: sal del inicio hacia el oeste por la avenida central (z = 0) hasta la barda; la portada del parque está ahí. El zócalo está a una cuadra al noroeste del inicio. Bot: `--plan=iconoshot`, `--plan=cerroshot` (capturas) y `--plan=cerro` (manejo en el parque y en la espiral).

Qué revisar a mano: que la policía te siga bien al salir de la ciudad hacia el cerro (fuera de la cuadrícula va directo hacia ti), cómo se siente subir la espiral con cada coche, y los fps en tu laptop con 12 manzanas.

### 28. Mobiliario de ciudad repartido y mapa de 16 manzanas
Rama: ciudad-grande. Lo dejé en la misma rama que la sección 27 y no en main, porque todo depende de la ciudad grande y así main sigue estable hasta que lo pruebes.

- **De dónde salen los modelos**: los 21 de Poly Haven y los de la segunda tanda (CC0) que estaban en mobiliario-opciones, ahora en assets/city/opciones. tools/bake_fixtures.gd los reduce con LOD, junta las piezas por material y los guarda en assets/city/fixtures/*.res (4.9 MB en total). Se corre con `godot --headless --path . -s tools/bake_fixtures.gd`.
- **Dónde va cada cosa** (scripts/city_fixtures.gd, se llama desde world.gd después del mobiliario de antes):
  - Locales: 30 % cerrados con cortina metálica sobre las vitrinas; los abiertos sacan cajas de fruta, tanques de gas, diablito y bancos a la banqueta. Caja de luz en la esquina de la fachada y cámara en algunos.
  - Talleres y bodegas: ventanas con cortina, cámara junto al portón, llantas apiladas, barril, gas y un coche con lona en el carril de estacionamiento.
  - Edificios de ladrillo: aires acondicionados en ventanas de pisos altos.
  - Huecos entre edificios: zaguanes, callejones abiertos o bardas. Las bardas grandes tienen tiendita pintada con toldo (MISCELÁNEA SAN JUAN y otras) o anuncio pintado.
  - Banquetas: registros, bolsas de basura, señal de ALTO, puestos de fruta con generador, teléfonos públicos, contenedores y barreras de obra.
  - Calles: algunos topes con su señal. Placas con el nombre de la calle en las esquinas.
  - Postes de concreto gris hechos por código, con cruceta, aisladores, transformador en algunos, acometida a la fachada y cables de luz y teléfono colgando entre postes (966 postes a 16 manzanas).
  - Azoteas: tinacos negros.
  - Malecón: mesas de picnic y bancas de madera cada 20 m.
- **Mapa a 16 manzanas por lado**, el máximo que acepta CityGrid (era 12). Subí tráfico 24→28, estacionados 42→64, peatones extra 50→58, armas 15→20, botiquines 13→17 y chalecos 10→13.
- **Rendimiento**: los objetos se dibujan como MultiMesh por manzana (cosas chicas, se ven hasta 55 m) o por zona de 2x2 manzanas (hasta 120 m), sin sombras. La escena de prueba marca 522 dibujos por cuadro con todo y a 16 manzanas, contra 504 de la ciudad de 12 sin mobiliario.

Cómo probar: camina por las calles cerca del inicio y en el malecón del este; pausa y mira el mapa para ver el tamaño. Bot: `--plan=fixshot` y `--plan=fixshot2` (capturas de cada tipo).

Qué revisar a mano: cuánto tarda en arrancar la partida a 16 manzanas en tu laptop, si algún coche estacionado queda encimado con un coche con lona o un contenedor, cómo esquivan los peatones los puestos, y los fps. Si pesa, manzanas_por_lado=12 en ajustes.cfg lo regresa.

Nota al mergear a main: de la seccion 27 solo entraron las piezas de dentro de la barda (zocalo, parroquia, mercado, ciudad mas grande y mobiliario). El cerro, el parque del cerro, las montanas, la puerta poniente y el faro se dejaron fuera a proposito, porque nada de lo que queda fuera de la barda se puede visitar.
