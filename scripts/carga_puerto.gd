extends RefCounted

## Superficies de lámina, cerrojos y franjas en la misma malla del patio.
## El contenedor conserva su cuerpo liso. Ninguna nervadura es física.
static func modulo(g: GeoBatch, base: Transform3D, tono: String, largo := 11.7, alto := 3.1, fondo := 3.6) -> void:
	var x := largo*.5
	var y := alto*.5
	var z := fondo*.5
	var pintura := Color(tono)
	var valle := g.material(pintura.darkened(.27))
	var borde := g.material(pintura.darkened(.49))
	var claro := g.material(pintura.lightened(.13))
	var cromo := g.material(Color("ccc7af"))
	var sombra := g.material(Color("202c30"))
	var ocre := g.material(Color("f6b945"))
	g.box(Vector3(largo,alto,fondo),base,g.material(pintura),true)
	# Acero nervado. Una cara inclinada y una en sombra por cada pliegue.
	var n := roundi(largo/.55)
	for i in n:
		var u := -x+.16+(largo-.32)*i/n
		var a := Vector3(u,y+.009,-z+.12)
		var b := a + Vector3(.12,.067,0)
		var cruz := Vector3.BACK*(fondo-.24)
		g.quad(base*a,base*b,base*(b+cruz),base*(a+cruz),base.basis.y,valle)
		for s: float in [-1,1]:
			var v := Vector3(u,-y+.14,s*(z+.01))
			var tope := Vector3.UP*(alto-.28)
			var arista := v+Vector3(.13,0,.053*s)
			var fin := arista+Vector3(.10,0,-.051*s)
			g.quad(base*v,base*arista,base*(arista+tope),base*(v+tope),base.basis.z*s,valle)
			g.quad(base*arista,base*fin,base*(fin+tope),base*(arista+tope),base.basis.z*s,claro)
	for s: float in [-1,1]:
		var frente := base * Transform3D(Basis(Vector3.UP,PI*.5*s),Vector3(s*x,0,0))
		_placa(g,frente,0,0,.012,fondo,alto,borde)
		for lado: float in [-1,1]:
			_placa(g,frente,z*lado*.48,0,.026,z*.92,alto-.25,valle)
			_placa(g,frente,z*lado*.48,0,.033,z*.83,alto-.42,g.material(pintura))
			for k: float in [.21,.76]:
				_placa(g,frente,z*lado*k,0,.052,.092,alto-.25,cromo)
				_placa(g,frente,z*lado*k+.09,-y*.42,.065,.29,.084,sombra)
			_placa(g,frente,lado*(z-.13),y-.13,.04,.21,.20,ocre)
		var costado := base * Transform3D(Basis(Vector3.UP,0 if s>0 else PI),Vector3(0,0,s*z))
		for j: float in [-1,1]:
			_placa(g,costado,0,j*(y-.072),.026,largo,.144,borde)
			_placa(g,costado,j*(x-.09),0,.03,.18,alto,claro)
			_placa(g,costado,j*(x-.24),y-.23,.078,.39,.19,ocre)
			var arriba := base * Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,y,0))
			_placa(g,arriba,(x-.10)*j,(z-.09)*s,.012,.2,.18,sombra)
		_placa(g,costado,x-1.12,.24,.074,1.46,1.08,sombra)
		for j in 4:
			_placa(g,costado,x-1.14,.59-.23*j,.082,1.06-.126*j,.098,cromo)
		# Cada naviera utiliza su propia marca y franjas de identificación.
		var marca := posmod(tono.hash(),4)
		if marca==0:
			for j in 3:
				_placa(g,costado,-x+1.65+j*.39,.68-j*.34,.078,1.9,.21,cromo if j!=1 else ocre)
		elif marca==1:
			for j in 3:
				_placa(g,costado,-x+1.05+j*.52,0,.078,.36,2.79,ocre if j==1 else sombra)
		elif marca==2:
			_placa(g,costado,-x+1.84,0,.078,2.62,1.47,cromo)
			for j in 4:
				_placa(g,costado,-x+1.10+j*.49,.06,.09,.34,.47+.17*j,valle)
		else:
			_placa(g,costado,0,-.83,.079,largo-.41,.19,ocre)


static func _placa(g: GeoBatch,t: Transform3D,u: float,v: float,z: float,w: float,h: float,color: String) -> void:
	var a := t*Vector3(u-w*.5,v-h*.5,z)
	var b := a+t.basis.x*w
	g.quad(a,b,b+t.basis.y*h,a+t.basis.y*h,t.basis.z,color)

## Travesaños y maquinaria sin colisión, unidos al pórtico original.
static func aparejo(g: GeoBatch,t: Transform3D) -> void:
	# Líneas y franjas de seguridad junto a las ruedas.
	for s: float in [-1,1]:
		for i in 11:
			var puntos: Array[Vector3] = []
			for q: Vector2 in [Vector2(0,0),Vector2(.22,0),Vector2(1,.96),Vector2(.78,.96)]:
				var v := t*Vector3(-5.36+i*.98+q.x,0,s*(3.51+q.y))
				puntos.append(CityGrid.lift(Vector3(v.x,.093,v.z)))
			g.quad(puntos[0],puntos[1],puntos[2],puntos[3],Vector3.UP,g.material(Color("e7b95d")))
	var marino := g.material(Color("18343c"))
	var acero := g.material(Color("465157"))
	var ocre := g.material(Color("e38a1d"))
	var marfil := g.material(Color("dedac5"))
	var vidrio := g.material(Color("347585"))
	for s: float in [-1,1]:
		for j in 3:
			var frente := t.translated_local(Vector3(0,0,1.622*s))
			var v := Vector3(-3.43,2.4+4.84*j,0)
			var u := Vector3(3.43,7.24+4.84*j,0)
			_viga(g,frente,v,u,.25,acero)
			_viga(g,frente,Vector3(u.x,v.y,0),Vector3(v.x,u.y,0),.25,acero)
		var pata := t.translated_local(Vector3(4*s,0,0))
		for j in 4:
			g.box(Vector3(1.54,.55,3.24),pata.translated_local(Vector3(0,2.08+j*1.01,0)),marino)
		for j in [-1,1]:
			var rueda := pata.translated_local(Vector3(1.8*s,1.0,1.8*j))
			rueda.basis *= Basis(Vector3.BACK,PI/2)
			g.cyl(.83,.83,.37,rueda,marino,12)
		# Estayes y poleas
		_viga(g,t,Vector3(0,27.75,.57*s),Vector3(21,24.22,.37*s),.115,marino)
		_viga(g,t,Vector3(0,27.75,.57*s),Vector3(-10,24.22,.37*s),.115,marino)
		_viga(g,t,Vector3(18.33,21.6,.39*s),Vector3(19,12.65,.12*s),.07,marino)
		g.box(Vector3(.14,.81,5.29),t.translated_local(Vector3(5.99*s,18,0)),acero)
	g.box(Vector3(3.8,1.47,.09),t.translated_local(Vector3(1.8,20.29,3.42)),vidrio)
	g.box(Vector3(4.37,.18,3.88),t.translated_local(Vector3(1.8,21.37,1.7)),marfil)
	for i in 5:
		g.box(Vector3(.11,1.51,.14),t.translated_local(Vector3(i*.91,20.29,3.46)),marino)
	g.box(Vector3(2.76,.84,2.48),t.translated_local(Vector3(19,21.37,0)),marino)
	g.box(Vector3(1.42,1.13,.74),t.translated_local(Vector3(19,12.91,0)),ocre)
	g.box(Vector3(1.62,.33,1.98),t.translated_local(Vector3(0,27.91,0)),marino)
	for s: float in [-1,1]:
		for i in 6:
			g.box(Vector3(.32,3.6,.1),t.translated_local(Vector3(-11+i*.8,21,1.83*s)),marino)


static func _viga(g: GeoBatch,t: Transform3D,a: Vector3,b: Vector3,w: float,mat: String) -> void:
	var rot := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	g.box(Vector3(w,b.distance_to(a),w),t*Transform3D(rot,(a+b)*.5),mat)


## Esquinas pintadas sobre el asfalto. Proyectadas al suelo en cada extremo.
static func marcas(g: GeoBatch,p: Vector2,dx: float,dz: float,ancho := .15) -> void:
	var u := Vector2(dx,0)
	var v := Vector2(0,dz)
	var w := Vector2(0,ancho * signf(dx)) if dz==0 else Vector2(ancho * signf(dz),0)
	var pts: Array[Vector3] = []
	for q: Vector2 in [p,p+u+v,p+u+v+w,p+w]:
		pts.append(CityGrid.lift(Vector3(q.x,.085,q.y)))
	g.quad(pts[0],pts[1],pts[2],pts[3],Vector3.UP,g.material(Color("e7b95d")))


static func cajon(g: GeoBatch,p: Vector2) -> void:
	for x: float in [-1,1]:
		for z: float in [-1,1]:
			var esquina := p + Vector2(x*6.14,z*2.14)
			marcas(g,esquina,-x*1.86,0)
			marcas(g,esquina,0,-z*.83)

## Aprovecha únicamente suelo del muelle ya reservado para maniobras.
## Queda libre el rectángulo de rodadura del pórtico y su acceso.
static func muelle(isla: Node3D,g: GeoBatch) -> void:
	for grua: float in [1020,1110]:
		for lado: float in [-1,1]:
			for fila in 4:
				var p := Vector2(grua+lado*(16+float(fila%2)*11),-271+floorf(fila*.5)*8)
				if StreetPlan.street_distance(p)<StreetPlan.AVENIDA+5.8 or not isla._free(p,4.6):
					continue
				var nivel := CityGrid.ground_y(p.x,p.y)
				var minimo := nivel
				for s: float in [-1,1]:
					for t: float in [-1,1]:
						var h := CityGrid.ground_y(p.x+4.1*s,p.y+1.34*t)
						nivel = maxf(h,nivel)
						minimo = minf(h,minimo)
				if nivel-minimo>.18:
					continue
				var base := Transform3D(Basis.IDENTITY,Vector3(p.x,nivel,p.y))
				g.box(Vector3(8.34,.35,2.86),base.translated_local(Vector3(0,-.175,0)),g.material(Color("747067")))
				for piso in (1+posmod(fila+int(lado)+int(grua/10),3)):
					var tono: String = ["284e68","a7472a","af7a2e","44746b","d7cdac"][posmod(piso+fila+int(lado),5)]
					modulo(g,base.translated_local(Vector3(0,1.3+2.6*piso,0)),tono,8.2,2.6,2.62)
				isla._take(p,4.6)
