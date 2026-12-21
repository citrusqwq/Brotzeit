extends RefCounted

# Flat brass inlay. Keeping the artwork in one mesh leaves the cutting plane clear.
var motif
var anchor=Vector2.ZERO
var scale=Vector2.ONE

func point(p):
	var q=anchor+p*scale
	motif[0].append(Vector3(q.x,.006,q.y))
	motif[1].append(q)
	motif[2].append(Color.WHITE)

func stroke(a,b,width):
	var d=(b-a).normalized().orthogonal()*width*.5
	var index=motif[0].size()
	for q in [a-d,a+d,b+d,b-d]:point(q)
	for i in [0,1,2,0,2,3]:motif[3].append(index+i)

func flake(x,z,r):
	anchor=Vector2(x,z)
	scale=Vector2.ONE*r
	for i in 6:
		var u=Vector2.UP.rotated(i*PI/3.)
		stroke(Vector2.ZERO,u,.076)
		for side in [-1,1]:
			stroke(u*.54,u*.8+u.orthogonal()*.25*side,.073)
			stroke(u*.26,u*.42+u.orthogonal()*.15*side,.066)

func stag(side):
	anchor=Vector2(4.24*side,.05)
	scale=Vector2(side,1.)*.88
	# A leaping deer facing the centre of the board.
	var outline=PackedVector2Array([Vector2(-.81,-.29),Vector2(-.68,-.46),Vector2(-.51,-.5),
		Vector2(-.38,-.59),Vector2(-.4,-.44),Vector2(-.21,-.19),Vector2(.35,-.18),
		Vector2(.57,-.09),Vector2(.73,-.21),Vector2(.65,.02),Vector2(.49,.12),
		Vector2(.63,.38),Vector2(.9,.53),Vector2(.86,.61),Vector2(.51,.46),
		Vector2(.28,.18),Vector2(.03,.13),Vector2(-.23,.17),Vector2(-.58,.22),
		Vector2(-.82,.47),Vector2(-.89,.43),Vector2(-.65,.12),Vector2(-.36,.04),
		Vector2(-.54,-.27),Vector2(-.72,-.21)])
	var base=motif[0].size()
	for q in outline:point(q)
	for i in Geometry2D.triangulate_polygon(outline):motif[3].append(base+i)
	for branch in [[-.57,-.46,-.69,-.74],[-.69,-.74,-.62,-.95],[-.68,-.77,-.88,-.87],
		[-.53,-.42,-.19,-.68],[-.19,-.68,.04,-.73],[-.19,-.68,-.1,-.93],
		[-.38,-.55,-.34,-.88],[-.34,-.78,-.46,-.9],
		[-.26,.1,-.4,.36],[-.4,.36,-.71,.56],[.34,.14,.26,.4],[.26,.4,.6,.7]]:
		stroke(Vector2(branch[0],branch[1]),Vector2(branch[2],branch[3]),.044)
	flake(4.28*side,-1.7,.32)
	flake(4.28*side,1.52,.25)

func board(g,parent):
	var walnut=g.surface(g.image_part("walnut"),"c58b72",.25)
	g.timber(parent,5.43,2.92,.36,.46,Vector3.ZERO,walnut,.075)
	var foil=g.mat("ffd580",.42,.23)
	g.rim(parent,foil,.17,.035,.28)
	g.rim(parent,g.mat("942632"),.227,.076,.24)
	g.rim(parent,foil,.317,.018,.17)
	g.timber(parent,5.434,2.924,.088,.46,Vector3(0,-.17,0),g.mat("8e2025"),.009)
	motif=g.mesh_data()
	for side in [-1,1]:
		stag(side)
		for i in range(-9,10):flake(i*.512,side*2.345,.172 if i%2==0 else .094)
	g.geo(parent,g.solid(motif,foil),null)

func decor(g,parent):
	var green=g.mat("143f33")
	var red=g.mat("b41527",.21,.38)
	var lamp=g.mat("fff1ba")
	lamp.emission_enabled=true
	lamp.emission=Color("ffb64f")
	lamp.emission_energy_multiplier=3.1
	var cable=Curve3D.new()
	for i in 33:
		var at=Vector3(-6.+i*.39,.3+.11*cos(i*PI/4.),-3.68)
		cable.add_point(at)
		if i%2==0:
			g.cylinder(parent,.045,.089,at-Vector3.UP*.04,green,"y",8)
			var bulb=at-Vector3.UP*.15
			g.ellipsoid(parent,Vector3(.077,.109,.077),bulb,lamp)
			var glow=g.ao(parent,.59,.59,bulb,.5)
			glow.rotation.x=PI*.5
			glow.material_override.albedo_color=Color(1.,.58,.18,.41)
			glow.material_override.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	var wire=CSGPolygon3D.new()
	var path=Path3D.new()
	path.curve=cable
	parent.add_child(path)
	path.add_child(wire)
	var loop=PackedVector2Array()
	for i in 6:loop.append(Vector2.RIGHT.rotated(TAU*i/6.)*.018)
	wire.polygon=loop
	wire.mode=CSGPolygon3D.MODE_PATH
	wire.path_node=NodePath("..")
	wire.path_interval=.12
	wire.material=green
	var random=RandomNumberGenerator.new()
	random.seed=2412
	for side in [-1,1]:
		var wreath=g.node(parent,Vector3(-4.81 if side<0 else 5.87,-.32,-3.39 if side<0 else 2.42))
		wreath.rotation.y=.27 if side<0 else -1.08
		var pine=g.mesh_data()
		for j in 9:
			var dir=Vector3(cos(j*2.4),.15+.09*sin(j*3.1),sin(j*2.4)*.64)
			var tip=dir*(1.15+.38*random.randf())
			for i in 68:
				var p=tip*i/68.
				var a=i*2.4
				var d=dir*.28+Vector3(-dir.z*cos(a),sin(a),dir.x*cos(a))*.23
				var k=pine[0].size()
				var c=Color("387350").lerp(Color("103728"),random.randf())
				for q in [p,p+dir*.067,p+d]:g.put(pine,q,Vector2(q.x,q.z),c)
				pine[3].append_array(PackedInt32Array([k,k+1,k+2]))
		var foliage=g.mat("ffffff")
		foliage.vertex_color_use_as_albedo=true
		foliage.cull_mode=BaseMaterial3D.CULL_DISABLED
		g.geo(wreath,g.solid(pine,foliage),null)
		for i in 3:
			var p=Vector3(-.52+i*.47,.35,.22 if i!=1 else -.25)
			var r=[.27,.33,.2][i]
			g.ellipsoid(wreath,Vector3.ONE*r,p,g.gold if i==0 else red)
			g.cylinder(wreath,.064,.1,p+Vector3.UP*r,g.gold,"y",10)
		var cone=g.node(wreath,Vector3(.76 if side<0 else -.99,.27,-.16))
		cone.rotation.z=-1.24
		var scales=MultiMesh.new()
		scales.transform_format=MultiMesh.TRANSFORM_3D
		var seed=SphereMesh.new()
		seed.radial_segments=7
		seed.rings=4
		seed.material=g.mat("804125")
		scales.mesh=seed
		scales.instance_count=48
		for i in 48:
			var a=i*TAU/8.+floori(i/8.)*.41
			var h=floori(i/8.)/5.
			var rot=Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,.63)
			scales.set_instance_transform(i,Transform3D(rot.scaled_local(Vector3(.17,.148,.104)),Vector3(sin(a)*(.17-.11*h*h),.56*h-.28,cos(a)*(.17-.11*h*h))))
		var seed_head=MultiMeshInstance3D.new()
		seed_head.multimesh=scales
		cone.add_child(seed_head)
