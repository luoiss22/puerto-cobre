extends RefCounted

## Subir por las escaleras marinas de la presa (presa_salidas.gd). Adelante o Espacio suben, atrás baja,
## Z apura y V suelta. Sin tecla el cuerpo se queda agarrado.

const Controles := preload("res://scripts/controles.gd")
const Salidas := preload("res://scripts/presa_salidas.gd")
const SUBE := 2.2
const PRISA := 3.6
## Lo que sube el cuerpo en una vuelta de la animación "Climb" (tools/bake_nado.gd)
const CICLO := 1.28

var activa := false
var _linea := PackedVector3Array()
var _va := 0.0
var _largo := 0.0
## Por si acaba de soltarse, que no se vuelva a agarrar de inmediato
var _suelta := 0.0


func soltar() -> void:
	activa = false
	_suelta = 0.6


## Se agarra de la escalera que tenga a la mano si camina o nada hacia ella
func agarrar(p: PlayerController, rumbo: Vector3, sube: bool, delta: float) -> bool:
	_suelta = maxf(0.0, _suelta - delta)
	if _suelta > 0.0 or not sube and rumbo.is_zero_approx():
		return false
	var at := p.global_position
	if not Presa.TERRENO.has_point(Vector2(at.x, at.z)):
		return false
	for linea in Salidas.recorridos:
		if absf(linea[0].x - at.x) > 9.0 or absf(linea[0].z - at.z) > 9.0:
			continue
		var antes := 0.0
		for i in range(1, linea.size()):
			var a := linea[i - 1]
			var tramo := a.distance_to(linea[i])
			if linea[i].y - a.y > 2.0 and at.y > a.y - 2.0 and at.y < a.y + 1.8:
				var fuera := linea[-1] - a
				var hacia := Vector3(fuera.x, 0, fuera.z).normalized()
				var d := Vector3(at.x - a.x, 0, at.z - a.z)
				if d.length() < 1.3 and (sube or rumbo.dot(hacia) > 0.45):
					_linea = linea
					_va = antes + clampf(at.y - a.y, 0.0, tramo)
					_largo = 0.0
					for k in range(1, linea.size()):
						_largo += linea[k - 1].distance_to(linea[k])
					activa = true
					p.velocity = Vector3.ZERO
					p.crouching = false
					p.visual.rotation = Vector3(0, atan2(-hacia.x, -hacia.z), 0)
					return true
			antes += tramo
	return false


## Falso cuando ya llegó arriba o se soltó
func paso(p: PlayerController, delta: float) -> bool:
	if p.is_dead or p.controls_locked and not activa:
		soltar()
		return false
	var manda := not p.controls_locked
	if manda and Input.is_action_just_pressed("crouch"):
		var espalda := p.visual.global_basis.z
		soltar()
		p.velocity = Vector3(espalda.x, 0, espalda.z) * 2.5
		return false
	var eje := -Controles.stick().y if manda else 0.0
	if manda and Input.is_action_pressed("jump"):
		eje = 1.0
	var tramo := _tramo()
	var parado := absf(eje) < 0.2
	var paso_y := 0.0 if parado else eje * (PRISA if Input.is_action_pressed("sprint") else SUBE)
	_va += paso_y * delta
	if _va >= _largo:
		soltar()
		var fin := _linea[-1] - _linea[-2]
		p.global_position = _linea[-1]
		p.velocity = fin.normalized() * 2.0
		return false
	if _va <= 0.0 and paso_y < 0.0:
		soltar()
		return false
	_va = maxf(0.0, _va)
	p.velocity = Vector3.ZERO
	p.global_position = p.global_position.move_toward(_punto(), 6.0 * delta)
	if tramo.y > 0.7:
		p._play_animation("Climb", 0.2)
		p.animator.speed_scale = paso_y / CICLO
	else:
		p._play_animation("Walk" if not parado else "Idle", 0.2)
		p.animator.speed_scale = signf(paso_y) if not parado else 1.0
	return true


func _tramo() -> Vector3:
	var falta := _va
	for i in range(1, _linea.size()):
		var d := _linea[i - 1].distance_to(_linea[i])
		if falta <= d or i == _linea.size() - 1:
			return (_linea[i] - _linea[i - 1]).normalized()
		falta -= d
	return Vector3.UP


func _punto() -> Vector3:
	var falta := _va
	for i in range(1, _linea.size()):
		var d := _linea[i - 1].distance_to(_linea[i])
		if falta <= d:
			return _linea[i - 1].lerp(_linea[i], falta / d)
		falta -= d
	return _linea[-1]
