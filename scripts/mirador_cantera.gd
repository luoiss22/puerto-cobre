extends "res://scripts/escenario.gd"

## Terraza baja en la explanada existente. El centro permanece transitable.
func construir(parent: Node3D) -> void:
	var p := StreetLayouts.MIRADOR_CANTERA
	site(parent,"Mirador de la Cantera",p,CityGrid.ground_y(p.x,p.y))
	drum(Vector3(0,-0.36,0),8.72,8.93,0.82,"c59670",true,36)
	drum(Vector3(0,0.052,0),6.74,6.74,0.025,"d6bc91",false,36)
	for k in 12:
		var a := TAU*k/12.0
		var radio := Vector3(sin(a),0,cos(a))
		beam(radio*1.4+Vector3.UP*.07,radio*6.72+Vector3.UP*.07,.043,"946849")
		if k in [0,4,8]:
			continue
		var asiento := radio*7.68
		box(asiento + Vector3.UP*.29,Vector3(3.52,.5,.57),"ad7e55",true,a)
		box(asiento + Vector3.UP*.58,Vector3(3.62,.12,.67),IVORY,false,a)
	for s in [-1.0,1.0]:
		var x: float = s * 4.6
		for i in [-1,1]:
			for j in [-1,1]:
				box(Vector3(x+1.37*i,1.61,2.2*j),Vector3(.18,3.16,.18),"694934",true)
			box(Vector3(x+1.37*i,3.21,0),Vector3(.23,.28,5.48),"774733")
		for j in 12:
			box(Vector3(x,3.41,-2.53+j*.46),Vector3(3.72,.17,.29),"94633b")
		for j in [-1,1]:
			var jardin := Vector3(x,.36,j*3.34)
			drum(jardin,.96,.74,.68,"a15037",true,10)
			for i in 9:
				var hoja := Vector3(cos(i*2.4),.42+i*.123,sin(i*2.4))
				var tf := at(jardin + Vector3.UP*.29 + hoja*.48)
				tf.basis = Basis(Quaternion(Vector3.UP,hoja.normalized())) * Basis.from_scale(Vector3(.25,hoja.length()*.58,.23))
				g.sphere(1.0,tf,paint("548168" if i%2 else "42664d"),6)
	finish(240.0)

