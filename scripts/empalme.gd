extends RefCounted

## Una curva continua en la entrada. Los dos paños vecinos usan la misma
## dirección en su vértice común, incluso si pertenecen a celdas distintas.
static func guarnicion(p: Vector3, normal: Vector3) -> Vector3:
	var q := Vector2(p.x,p.z)
	if distancia(q)>13.0:
		return normal
	var x := Vector2(.42,0)
	var z := Vector2(0,.42)
	var grad := Vector3(StreetPlan.street_distance(q+x)-StreetPlan.street_distance(q-x),0,StreetPlan.street_distance(q+z)-StreetPlan.street_distance(q-z))
	return grad.normalized() if grad.length()>.12 else normal


static func distancia(p: Vector2) -> float:
	return p.distance_to(Vector2(-287,-548))


static func nivel(p: Vector3, alto: float) -> float:
	var d := distancia(Vector2(p.x,p.z))
	return lerpf(.056,alto,smoothstep(6.6,11.4,d))

