extends RefCounted

## Lo que puede cambiar cada distrito en el terreno. Los <id>_trazo.gd lo extienden; todo es estático porque
## se usa desde varios hilos mientras se hornea el relieve: nada de guardar estado aquí.
## Piso de las calles: Ensanche.Piso.ASFALTO, Ensanche.Piso.LOSA (adoquín y losa).

## Cada <id>_trazo.gd declara además su nombre en el mapa: const NOMBRE := "LOS RELOJES"

static func contiene(_p: Vector2) -> bool:
	return false


## [nombre, PackedVector2Array, media anchura, piso]. Las medias: StreetPlan.AVENIDA 7, CALLE 5, ANGOSTA 4.2, CALLEJON 3.2
static func calles() -> Array:
	return []


static func relieve(_p: Vector2, y: float) -> float:
	return y


static func pisado(_p: Vector2) -> float:
	return 1.0


# --- Ayudas -------------------------------------------------------------------------------

static func angulo(p: Vector2) -> float:
	return (p - GranPlata.CENTRO).angle()


## True dentro del gajo de a0 a a1 grados (0 oriente, 90 sur, 180 poniente, 270 norte) de una zona: 0 los campos,
## 1 la ciudad, 2 el centro. No incluye lo que ocupan los muros
static func gajo(p: Vector2, zona: int, a0: float, a1: float) -> bool:
	if fposmod(rad_to_deg(angulo(p)) - a0, 360.0) > a1 - a0:
		return false
	if zona == 2:
		return GranPlata.del_muro(2, p) < -36.0
	return GranPlata.del_muro(zona + 1, p) > 94.0 and GranPlata.del_muro(zona, p) < -36.0


## Punto entre dos muros: t = 0 al pie del de adentro y 1 al pie del de afuera, dejando libre lo que ocupan
## los muros y su ronda de servicio. entre = 1 es la ciudad (muros 1 y 2) y 0 los campos (muros 0 y 1)
static func franja(entre: int, a: float, t: float) -> Vector2:
	var dentro := GranPlata.eje(entre + 1, a) + 100.0
	var fuera := GranPlata.eje(entre, a) - 42.0
	return GranPlata.polar(lerpf(dentro, fuera, t), a)


## Curva suave que pasa por los puntos
static func curva(puntos: Array, paso := 9.0) -> PackedVector2Array:
	var c := Curve2D.new()
	for i in puntos.size():
		var antes: Vector2 = puntos[maxi(0, i - 1)]
		var despues: Vector2 = puntos[mini(puntos.size() - 1, i + 1)]
		var t := (despues - antes) / 6.0
		c.add_point(puntos[i], -t, t)
	c.bake_interval = 1.0
	var n := maxi(1, roundi(c.get_baked_length() / paso))
	var linea := PackedVector2Array()
	for i in n + 1:
		linea.append(c.sample_baked(c.get_baked_length() * i / n))
	return linea
