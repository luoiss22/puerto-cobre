extends "res://scripts/presa_elevador.gd"

## Elevador de coches de la muralla, uno junto a cada puerta, por dentro. Funciona igual que los de la presa;
## aquí sólo cambian el sitio, la altura, los rieles y el puente a la calle de arriba.
## El eje z del nodo va del muro hacia adentro, así que se entra por z positiva y se sale arriba por z negativa.

var _muro := 0
var _cual := 0


func build_en(muro: int, cual: int) -> void:
	_muro = muro
	_cual = cual
	abajo = GranPlata.NIVELES[muro] + 0.03
	arriba = GranPlata.NIVELES[muro] + Muralla.ALTOS[muro] - Muralla.PISO + 0.01
	viaje = 16.0
	var q := Muralla.en(muro, Muralla.elevador_u(muro, cual))
	var d := Vector2(-q.z, -q.w)
	var centro := Vector2(q.x, q.y) + d * Muralla.ELEVADOR_O
	armar(Transform3D(Basis(Vector3(d.y, 0.0, -d.x), Vector3.UP, Vector3(d.x, 0.0, d.y)), Vector3(centro.x, 0.0, centro.y)))
	_torre()


func _anotar(y: float) -> void:
	Muralla.cabinas[_muro * 4 + _cual] = y


## Rieles pegados al muro, los dos portales y el puente que cruza el pretil
func _torre() -> void:
	var g := GeoBatch.new()
	var acero := g.material(Color("4a4f52"), 0.6, 0.5)
	var cobre := g.material(Color("b4623a"), 0.45, 0.5)
	var piedra := g.material(Color("a9aba7"), 0.9)
	var asfalto := g.material(Color("3b3d40"), 0.95)
	var pon := func(p: Vector3, size: Vector3, tono: String, solido := false) -> void:
		g.box(size, Transform3D(Basis.IDENTITY, p), tono, solido)
	var al_eje := Muralla.ELEVADOR_O
	var alto := arriba - abajo
	for x: float in [-5.75, 5.75]:
		# El riel llega al suelo y lo sujeta un brazo al muro cada 24 m
		pon.call(Vector3(x, abajo + alto * 0.5 + 3.0, -6.6), Vector3(0.9, alto + 8.0, 1.1), acero, true)
		pon.call(Vector3(x - signf(x) * 0.5, abajo + alto * 0.5 + 3.0, -6.6), Vector3(0.12, alto + 8.0, 0.4), cobre)
		for k in range(1, int(alto / 24.0) + 1):
			pon.call(Vector3(x, abajo + k * 24.0, -(al_eje - 14.0 + 6.6) * 0.5), Vector3(0.6, 0.8, al_eje - 14.0 - 6.6), acero)
		# Portal de abajo, del lado por donde se entra
		pon.call(Vector3(x, abajo + 5.5, 12.0), Vector3(0.8, 12.0, 0.8), acero, true)
		# Costados del puente, que tapan el corte del pretil
		pon.call(Vector3(x, arriba + 0.3, -(al_eje - 15.9)), Vector3(1.3, 3.8, 5.4), piedra, true)
		pon.call(Vector3(x, arriba + 0.55, -10.4), Vector3(0.35, 1.1, 5.2), cobre, true)
	pon.call(Vector3(0, abajo + 11.2, 12.0), Vector3(12.3, 0.7, 0.9), acero)
	pon.call(Vector3(0, arriba + 8.4, -9.4), Vector3(12.3, 0.8, 5.2), acero)
	# Piso del puente: de la cabina a la calle, a ras de las dos
	pon.call(Vector3(0, arriba - 0.41, -(al_eje - 13.4 + 8.7) * 0.5), Vector3(11.2, 0.8, al_eje - 13.4 - 8.7), asfalto, true)
	g.commit(self, 2200.0, true)
