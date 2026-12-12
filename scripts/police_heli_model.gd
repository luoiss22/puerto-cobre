extends Node3D

## Modelo en metros para equipos donde no se puede ejecutar Blender
## Morro hacia -Z; ambos rotores conservan su pivote y sus ejes de giro

func _init() -> void:
	var navy := _material(Color("263d60"))
	var white := _material(Color("eeeada"))
	var stripe := _material(Color("609bb6"))
	var glass := _material(Color("76b5cc"), 0.22)
	var metal := _material(Color("343d45"), 0.4)
	var rubber := _material(Color("171e25"))
	_oval(self, Vector3(1.2, 1.05, 2.45), Vector3.ZERO, navy)
	_oval(self, Vector3(1.16, 0.66, 2.37), Vector3(0.0, -0.42, -0.05), white)
	_oval(self, Vector3(1.13, 0.84, 1.47), Vector3(0.0, 0.32, -1.45), glass)
	_tube(self, Vector3(0.0, 1.04, -1.5), Vector3(0.0, 0.02, -2.91), 0.045, navy)
	_oval(self, Vector3(0.72, 0.4, 1.25), Vector3(0.0, 1.0, 0.6), navy)
	for side: float in [-1.0, 1.0]:
		_box(self, Vector3(0.04, 0.16, 2.7), Vector3(side * 1.16, -0.23, 0.15), stripe)
		_box(self, Vector3(0.045, 0.5, 0.7), Vector3(side * 1.17, 0.38, 0.38), glass)
		_box(self, Vector3(0.07, 0.06, 0.3), Vector3(side * 1.2, -0.01, 0.75), metal)
		_tube(self, Vector3(side * 0.9, -0.7, -1.1), Vector3(side * 1.18, -1.35, -1.1), 0.065, metal)
		_tube(self, Vector3(side * 0.9, -0.7, 1.1), Vector3(side * 1.18, -1.35, 1.1), 0.065, metal)
		_tube(self, Vector3(side * 1.18, -1.35, -1.9), Vector3(side * 1.18, -1.35, 1.9), 0.085, rubber)
		_tube(self, Vector3(side * 1.18, -1.35, -1.9), Vector3(side * 1.18, -1.07, -2.25), 0.085, rubber)
		var label := Label3D.new()
		label.text = "POLICÍA"
		label.font = preload("res://assets/fonts/barlow-condensed.ttf")
		label.font_size = 96
		label.pixel_size = 0.005
		label.position = Vector3(side * 1.21, -0.5, 0.2)
		label.rotation.y = side * PI * 0.5
		label.modulate = Color("243d60")
		label.outline_size = 0
		label.no_depth_test = false
		add_child(label)
	var tail := CylinderMesh.new()
	tail.top_radius = 0.13
	tail.bottom_radius = 0.42
	tail.height = 4.5
	tail.radial_segments = 12
	var boom := _mesh(self, tail, Vector3(0.0, 0.48, 4.2), navy)
	boom.quaternion = Quaternion(Vector3.UP, Vector3(0.0, 0.1, 1.0).normalized())
	var fin := PrismMesh.new()
	fin.size = Vector3(0.14, 1.7, 1.35)
	_mesh(self, fin, Vector3(0.0, 1.03, 6.22), navy)
	_box(self, Vector3(2.7, 0.1, 0.65), Vector3(0.0, 0.61, 5.3), white)
	_tube(self, Vector3(0.0, 1.0, 0.1), Vector3(0.0, 1.7, 0.1), 0.12, metal)
	var main := Node3D.new()
	main.name = "MainRotor"
	main.position = Vector3(0.0, 1.7, 0.1)
	add_child(main)
	_oval(main, Vector3(0.3, 0.12, 0.3), Vector3.ZERO, metal)
	for angle: float in [0.0, PI * 0.5]:
		var blade := _box(main, Vector3(10.0, 0.055, 0.26), Vector3.ZERO, rubber)
		blade.rotation.y = angle
		for side: float in [-1.0, 1.0]:
			var tip := _box(main, Vector3(0.4, 0.06, 0.27), Vector3(side * 4.8 * cos(angle), 0.0, -side * 4.8 * sin(angle)), white)
			tip.rotation.y = angle
	var rear := Node3D.new()
	rear.name = "TailRotor"
	rear.position = Vector3(0.29, 1.05, 6.25)
	add_child(rear)
	_box(rear, Vector3(0.06, 1.9, 0.16), Vector3.ZERO, rubber)
	_box(rear, Vector3(0.06, 0.16, 1.9), Vector3.ZERO, white)
	_oval(self, Vector3(0.28, 0.22, 0.32), Vector3(0.0, -0.9, -1.6), metal)


func _material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.55
	return material


func _mesh(parent: Node3D, shape: Mesh, offset: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material
	instance.position = offset
	parent.add_child(instance)
	return instance


func _oval(parent: Node3D, size: Vector3, offset: Vector3, material: Material) -> void:
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 20
	shape.rings = 10
	_mesh(parent, shape, offset, material).scale = size


func _box(parent: Node3D, size: Vector3, offset: Vector3, material: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _mesh(parent, shape, offset, material)


func _tube(parent: Node3D, start: Vector3, end: Vector3, radius: float, material: Material) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = start.distance_to(end)
	shape.radial_segments = 8
	_mesh(parent, shape, (start + end) * 0.5, material).quaternion = Quaternion(Vector3.UP, (end - start).normalized())
