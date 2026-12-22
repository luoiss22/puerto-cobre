class_name ColonialObra
extends RefCounted

## Piezas que dependen del terreno (bardas, escalones, matas), en el mismo formato que las mallas de
## tools/bake_colonial.gd para que usen su material: número de material en UV2.x y metros en UV.

## Nombre -> [número, color, toma pintura del lote], como en tools/bake_colonial.gd
const MATERIALES := {
	"muro": [0, "d8cdb8", true], "moldura": [1, "ddd6c8", false], "cantera": [2, "b6b0a4", false], "mamposteria": [4, "9c9080", false],
	"ladrillo": [5, "9a6a50", false], "madera": [6, "5a5146", false], "hierro": [12, "24262a", false], "hoja": [16, "4d5f34", false], "flor": [16, "7d4a5c", false],
}

var tono := 0
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _i := PackedInt32Array()


## Cuatro puntos en orden; `floor_y` es el nivel del suelo, de donde se mide la humedad
func cara(points: Array, normal: Vector3, material: String, floor_y: float, stain_top := 0.0, light := 1.0) -> void:
	var entry: Array = MATERIALES[material]
	var color := Color(entry[1])
	color.a = 0.0 if entry[2] else 1.0
	var flat := absf(normal.y) > 0.94
	var along := Vector3.RIGHT if flat else Vector3(normal.z, 0.0, -normal.x).normalized()
	var top := -INF
	var low := INF
	for p: Vector3 in points:
		top = maxf(top, p.y)
		low = minf(low, p.y)
	var first := _v.size()
	for p: Vector3 in points:
		_v.append(p)
		_n.append(normal)
		_c.append(color)
		_uv.append(Vector2(p.x, -p.z) if flat else Vector2(p.dot(along), p.y - floor_y))
		var stain := stain_top * (p.y - low) / maxf(0.01, top - low) if not flat else 0.0
		_uv2.append(Vector2(float(entry[0]) + 0.05 + 0.9 * stain, tono + 0.05 + 0.9 * light))
	var order := [0, 1, 2, 0, 2, 3]
	if ((points[2] - points[0]) as Vector3).cross(points[1] - points[0]).dot(normal) < 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for k: int in order:
		_i.append(first + k)


func caja(size: Vector3, xform: Transform3D, material: String, floor_y: float, stain := 0.0) -> void:
	var h := size * 0.5
	for axis in 3:
		for sign: float in [-1.0, 1.0]:
			if axis == 1 and sign < 0.0:
				continue
			var n := Vector3.ZERO
			n[axis] = sign
			var u := Vector3.ZERO
			var w := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			w[(axis + 2) % 3] = h[(axis + 2) % 3]
			var c := n * h[axis]
			cara([xform * (c - u - w), xform * (c + u - w), xform * (c + u + w), xform * (c - u + w)], xform.basis * n, material, floor_y, stain)


## Mata que se asoma sobre una barda; de vez en cuando con flor
func mata(at: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	var bloom := rng.randf() < 0.3
	for k in 30:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.35, 0.8), rng.randf_range(-1, 1)).normalized()
		var c := at + dir * radius * rng.randf_range(0.35, 1.0)
		var t := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 0.4), rng.randf_range(-1, 1)).normalized() * radius * 0.25
		var s := t.cross(Vector3(rng.randf_range(-1, 1), 1, rng.randf_range(-1, 1))).normalized() * radius * 0.14
		var n := (dir + Vector3.UP * 0.6).normalized()
		var kind := "flor" if bloom and rng.randf() < 0.4 else "hoja"
		cara([c - t, c - s, c + t, c + s], n, kind, at.y, 0.0, 0.6 + 0.4 * dir.y)
		cara([c - t, c + s, c + t, c - s], -n, kind, at.y, 0.0, 0.5)


func malla() -> ArrayMesh:
	if _v.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _uv2
	arrays[Mesh.ARRAY_INDEX] = _i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
