class_name RelieveOclusor
extends RefCounted

## Los cerros de la isla grande tapan lo que queda atrás. Una lámina burda sigue el terreno siempre por
## debajo del suelo visible: cada vértice toma la cota más baja de sus alrededores, así nunca esconde una
## calle hundida ni el pie de una casa. Las partes planas y bajas no llevan, porque no tapan nada.

const PASO := 14.0
const HOLGURA := 0.6
const MINIMO := 2.5


static func poner(parent: Node3D) -> void:
	var border := CityGrid.half_extent()
	var area := Rect2(-border, -border, border * 2.0, border * 2.0)
	if Ensanche.enabled:
		area = area.merge(Ensanche.BOUNDS)
	var count := Vector2i(ceili(area.size.x / PASO) + 1, ceili(area.size.y / PASO) + 1)
	# Cotas a medio paso; de ahí sale el mínimo de cada vértice
	var fine := Vector2i(count.x * 2 + 1, count.y * 2 + 1)
	var samples := PackedFloat32Array()
	samples.resize(fine.x * fine.y)
	for r in fine.y:
		for c in fine.x:
			samples[r * fine.x + c] = CityGrid.ground_y(area.position.x + (c - 1) * PASO * 0.5, area.position.y + (r - 1) * PASO * 0.5)
	var vertices := PackedVector3Array()
	var high := PackedByteArray()
	for r in count.y:
		for c in count.x:
			var low := INF
			for dr in range(-2, 3):
				for dc in range(-2, 3):
					var i := clampi(r * 2 + 1 + dr, 0, fine.y - 1) * fine.x + clampi(c * 2 + 1 + dc, 0, fine.x - 1)
					low = minf(low, samples[i])
			vertices.append(Vector3(area.position.x + c * PASO, low - HOLGURA, area.position.y + r * PASO))
			high.append(1 if low > MINIMO else 0)
	var indices := PackedInt32Array()
	for r in count.y - 1:
		for c in count.x - 1:
			var a := r * count.x + c
			if high[a] + high[a + 1] + high[a + count.x] + high[a + count.x + 1] == 0:
				continue
			indices.append_array([a, a + 1, a + count.x, a + 1, a + count.x + 1, a + count.x])
	if indices.is_empty():
		return
	var shape := ArrayOccluder3D.new()
	shape.set_arrays(vertices, indices)
	var node := OccluderInstance3D.new()
	node.name = "RelieveOclusor"
	node.occluder = shape
	parent.add_child(node)
