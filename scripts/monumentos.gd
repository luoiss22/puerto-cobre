extends Node3D

const Port := preload("res://scripts/puerto_industrial.gd")
const City := preload("res://scripts/edificios_publicos.gd")
const Leisure := preload("res://scripts/paseos.gd")
var _carousel: Node3D
var _swings: Node3D
var _flame: Node3D
var _time := 0.0


func build(specials: Array[Vector2]) -> void:
	name = "Monumentos"
	var port := Port.new()
	if StreetPlan.FABRIL in StreetPlan.active:
		for deck: Array in StreetPlan.decks:
			var a: Vector2 = deck[0]
			if a.x == StreetLayouts.BRIDGE_X:
				port.bridge(self, a, deck[1], deck[2])
		_flame = port.refinery(self)
	if StreetPlan.CERRO in StreetPlan.active:
		preload("res://scripts/mirador_cantera.gd").new().construir(self)
	if StreetPlan.COAST in StreetPlan.active:
		port.ship(self)
	var city := City.new()
	var leisure := Leisure.new()
	for p in specials:
		if not StreetLayouts.SIGHTS.has(p):
			continue
		var height := CityGrid.ground_y(p.x, p.y) + CityGrid.SIDEWALK_Y
		match p:
			StreetLayouts.PALACE, StreetLayouts.HOSPITAL, StreetLayouts.TERMINAL, StreetLayouts.CEMETERY:
				city.site(self, StreetLayouts.SIGHTS[p], p, height)
				city.build(p)
				city.finish()
			StreetLayouts.MINE:
				port.site(self, StreetLayouts.SIGHTS[p], p, height)
				port.mine()
				port.finish()
			_:
				leisure.site(self, StreetLayouts.SIGHTS[p], p, height)
				match p:
					StreetLayouts.FAIR:
						_carousel = leisure.carousel()
						_swings = leisure.swings()
						leisure.fair()
					StreetLayouts.DRIVE_IN:
						leisure.cinema()
					StreetLayouts.MOTEL:
						leisure.motel()
					StreetLayouts.ARENA_LOT:
						leisure.arena()
				leisure.finish()


func _process(delta: float) -> void:
	_time += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	if _carousel != null and eye.distance_squared_to(_carousel.global_position) < 370.0 * 370.0:
		_carousel.rotation.y = fmod(_time * 0.45, TAU)
		_swings.rotation.y = fmod(-_time * 0.95, TAU)
	if _flame != null and eye.distance_squared_to(_flame.global_position) < 580.0 * 580.0:
		_flame.scale.y = 1.0 + sin(_time * 9.7) * 0.13 + sin(_time * 15.4) * 0.08
		_flame.rotation.z = 0.14 + sin(_time * 4.3) * 0.09
