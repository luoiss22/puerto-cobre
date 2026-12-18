extends SceneTree

# Hornea el mobiliario de Poly Haven y ambientCG (CC0) a mallas ligeras para la ciudad.
# Toma el nivel de detalle que Godot genera al importar, junta las piezas que comparten
# material y deja cada objeto con la base en y = 0. Los de pared quedan con la espalda en z = 0.
# Uso: godot --headless --path . -s tools/bake_fixtures.gd

const SRC := "res://assets/city/opciones/%s/%s.gltf"
const OUT := "res://assets/city/fixtures/%s.res"

# nombre: [carpeta, pieza, ancla, triángulos máximos]
const LIST := {
	"barril": ["Barrel_01", "", "base", 500],
	"caja": ["cardboard_box_01", "", "base", 250],
	"barrera": ["concrete_road_barrier", "", "base", 400],
	"barrera2": ["concrete_road_barrier_02", "", "base", 400],
	"coche_lona": ["covered_car", "", "base", 1600],
	"aire": ["exterior_aircon_unit", "exterior_aircon_unit", "wall", 500],
	"aire_oxido": ["exterior_aircon_unit", "exterior_aircon_unit_rusted", "wall", 500],
	"banco": ["folding_wooden_stool", "", "base", 300],
	"diablito": ["hand_truck", "", "base", 500],
	"zaguan": ["large_iron_gate", "", "base", 1400],
	"llanta": ["old_tyre", "", "base", 400],
	"banca_madera": ["painted_wooden_bench", "", "base", 700],
	"reja": ["plastic_crate_01", "", "base", 400],
	"reja2": ["plastic_crate_02", "", "base", 400],
	"generador": ["portable_generator", "", "base", 700],
	"caja_luz": ["power_box_01", "", "wall", 400],
	"gas": ["propane_tank", "", "base", 500],
	"gas_chico": ["small_lpg_tank", "", "base", 500],
	"cortina": ["rollershutter_door", "rollershutter_door", "wall", 600],
	"cortina_grafiti": ["rollershutter_door", "rollershutter_door_graffiti", "wall", 600],
	"ventana": ["rollershutter_window_01", "rollershutter_window_01", "wall", 600],
	"ventana_grafiti": ["rollershutter_window_01", "rollershutter_window_01_graffiti", "wall", 600],
	"camara": ["security_camera_01", "", "base", 400],
	"farol_pared": ["street_lamp_02", "", "base", 900],
	"bolsa": ["trashbag", "", "base", 300],
	"registro": ["water_manhole_cover", "", "base", 300],
	"picnic": ["wooden_picnic_table", "", "base", 3000],
}
const FRUIT := ["Apple001", "Avocado001", "Lemon001", "Mango001", "Melon001"]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/city/fixtures"))
	for name: String in LIST:
		var spec: Array = LIST[name]
		var scene: Node = (load(SRC % [spec[0], spec[0]]) as PackedScene).instantiate()
		var parts := []
		_collect(scene, Transform3D.IDENTITY, spec[1], parts)
		_save(name, parts, spec[2], spec[3])
		scene.free()
	for fruit: String in FRUIT:
		var mesh: Mesh = load("res://assets/city/opciones/fruta_%s/3D%s_LQ-1K-JPG.obj" % [fruit, fruit])
		_save("fruta_" + fruit.trim_suffix("001").to_lower(), [[mesh, Transform3D.IDENTITY]], "base", 120)
	quit()


func _collect(node: Node, parent: Transform3D, piece: String, out: Array) -> void:
	var t := parent
	if node is Node3D:
		t = parent * (node as Node3D).transform
	if node is MeshInstance3D and (piece == "" or node.name == piece):
		out.append([(node as MeshInstance3D).mesh, t])
	for child in node.get_children():
		_collect(child, t, piece, out)


func _save(name: String, parts: Array, anchor: String, budget: int) -> void:
	var box := AABB()
	var total := 0
	for i in parts.size():
		var ab: AABB = parts[i][1] * (parts[i][0] as Mesh).get_aabb()
		box = ab if i == 0 else box.merge(ab)
		for s in (parts[i][0] as Mesh).get_surface_count():
			total += (parts[i][0] as Mesh).surface_get_array_index_len(s) / 3
	var shift := Vector3(-box.get_center().x, -box.position.y, -box.position.z if anchor == "wall" else -box.get_center().z)
	var groups := {}
	var kept := 0
	for part: Array in parts:
		var source := ImporterMesh.from_mesh(part[0])
		source.generate_lods(60.0, 25.0, [])
		for s in source.get_surface_count():
			var arrays := source.get_surface_arrays(s)
			var share := float(budget) * float(arrays[Mesh.ARRAY_INDEX].size() / 3) / float(maxi(total, 1))
			var best: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for lod in source.get_surface_lod_count(s):
				var indices := source.get_surface_lod_indices(s, lod)
				if best.size() / 3 <= share:
					break
				best = indices
			arrays[Mesh.ARRAY_INDEX] = best
			kept += best.size() / 3
			var temp := ArrayMesh.new()
			temp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var material := source.get_surface_material(s)
			if material == null:
				material = (part[0] as Mesh).surface_get_material(s)
			if not groups.has(material):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				groups[material] = st
			(groups[material] as SurfaceTool).append_from(temp, 0, Transform3D(Basis.IDENTITY, shift) * part[1])
	var mesh := ArrayMesh.new()
	for material: Material in groups:
		(groups[material] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	mesh.resource_name = name
	var err := ResourceSaver.save(mesh, OUT % name, ResourceSaver.FLAG_COMPRESS)
	print("BAKE %s: %d -> %d tris, %d surf, %s, err %d" % [name, total, kept, mesh.get_surface_count(), mesh.get_aabb().size, err])
