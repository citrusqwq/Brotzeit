extends RefCounted

var teeth
var starter
var cord
var travel=0.
const LINKS=66
const BAR=5.1
const RADIUS=.246
const LOOP=2.*(BAR+PI*RADIUS)

func build(g):
	g.tools.append(preload("res://katana.gd").model(g))
	build_chainsaw(g)

func build_chainsaw(g):
	var saw=g.node(g)
	g.tools.append(saw)
	var orange=g.mat("e9530e",.31,.1)
	var rubber=g.mat("22282c",.62)
	var steel=g.mat("879499",.26,.39)
	var ivory=g.mat("eee5ce",.39)
	# The rounded guide and its travelling teeth follow the same capsule.
	var center=Vector3(0,.31,0)
	for layer in [0,1]:
		var radius=RADIUS-.038*layer
		var width=.09+.02*layer
		var matl=rubber if layer==0 else ivory
		g.box(saw,Vector3(width,2*radius,BAR),center,matl)
		g.cylinder(saw,radius,width,center+Vector3.BACK*(-BAR*.5),matl,"x")
	for z in [-2.56,-2.36,1.96,2.16]:g.cylinder(saw,.036,.122,center+Vector3.BACK*z,steel,"x",12)
	for i in 3:
		var stripe=g.box(saw,Vector3(.117,.29,.12),center+Vector3.BACK*(-1.92+i*.22),orange)
		stripe.rotation.x=.45
	teeth=MultiMesh.new()
	teeth.transform_format=MultiMesh.TRANSFORM_3D
	var link=BoxMesh.new()
	link.size=Vector3(.129,.106,.112)
	link.material=steel
	teeth.mesh=link
	teeth.instance_count=LINKS
	var chain=MultiMeshInstance3D.new()
	chain.multimesh=teeth
	saw.add_child(chain)
	# Rounded enamel housing, cooling slots, bumper and pull starter.
	var body=g.node(saw,Vector3(0,.62,2.94))
	body.rotation.z=PI*.5
	g.timber(body,.57,.60,.82,.16,Vector3(0,.41,0),orange,.055)
	g.timber(body,.41,.42,.85,.11,Vector3(-.06,.425,.04),rubber,.035)
	g.timber(body,.36,.37,.87,.10,Vector3(-.06,.435,.04),orange,.025)
	for j in 5:
		g.box(saw,Vector3(.88,.036,.32),Vector3(0,.45+.074*j,3.11),rubber)
	for r in [.264,.217,.151]:
		g.cylinder(saw,r,.08,Vector3(-.51+r*.2,.57,2.79),rubber if r!=.217 else steel,"x",30)
	g.cylinder(saw,.058,.12,Vector3(-.5,.57,2.79),orange,"x",16)
	g.cylinder(saw,.137,.084,Vector3(.19,1.21,3.13),rubber)
	g.box(saw,Vector3(.93,.12,.233),Vector3(0,.144,2.38),rubber)
	for side in [-1,1]:
		g.cylinder(saw,.065,.75,Vector3(side*.48,1.04,2.56),rubber)
	g.cylinder(saw,.081,1.09,Vector3(0,1.4,2.56),rubber,"x")
	g.bar(saw,.87,3.46,.92,4.12,.166,rubber)
	g.bar(saw,.92,4.12,.23,4.26,.177,rubber)
	g.bar(saw,.23,4.26,.22,3.44,.162,orange)
	g.box(saw,Vector3(.135,.112,.22),Vector3(0,.77,3.71),orange)
	starter=g.node(saw)
	g.cylinder(starter,.062,.36,Vector3(0,0,0),rubber,"z",16)
	cord=g.cylinder(saw,.016,1.,Vector3.ZERO,ivory,"y",10)
	spin(0.,0.,true)

func spin(dt,pull,init=false):
	var rise=.15+.49*pull
	starter.position=Vector3(-.25,1.19+rise,2.91)
	cord.position=Vector3(-.25,1.19+rise*.5,2.91)
	cord.scale.y=rise
	if dt==0. and not init:return
	travel=fposmod(travel+dt*3.8,LOOP)
	for i in LINKS:
		var s=fposmod(travel+i*LOOP/LINKS,LOOP)
		var upper=s>=LOOP*.5
		if upper:s-=LOOP*.5
		var angle=maxf(0.,(s-BAR)/RADIUS)
		var z=minf(s,BAR)-BAR*.5+RADIUS*sin(angle)
		var p=Vector3(0,-RADIUS*cos(angle),z)
		if upper:p=-p
		teeth.set_instance_transform(i,Transform3D(Basis(Vector3.RIGHT,-angle),p+Vector3.UP*.31))
