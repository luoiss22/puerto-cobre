extends RefCounted

## Dónde quedaron las bancas y los puestos de mercado de las islas. Cada quien los anota al ponerlos y luego
## islas_vida.gd les da gente. El frente de la banca, hacia donde se ve al sentarse, es +Z.

static var bancas: Array[Transform3D] = []
static var puestos: Array[Transform3D] = []


static func limpia() -> void:
	bancas.clear()
	puestos.clear()


static func banca(t: Transform3D) -> void:
	bancas.append(t.orthonormalized())


static func puesto(t: Transform3D) -> void:
	puestos.append(t.orthonormalized())
