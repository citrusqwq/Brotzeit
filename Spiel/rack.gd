extends Node3D
# A pair of guide posts lifts the entire reciprocating knife frame.
const CUT_TIME=1.1
const SETTLE=.4
const CONTACT=.74
var bridge
var blades=[]
var clamps=[]
var legs=[]
var lamp
var paint
var piston
var alloy
var brake
var previous_count=-1

func build(g):
	paint=g.mat("a21e16",.28,.25)
	piston=g.mat("d2d7d4",.23,.56)
	alloy=g.mat("e9deba",.33,.23)
	brake=g.mat("21282d",.53,.32)
	var cx=.48
	g.timber(self,3.54,.252,.14,.12,Vector3(cx,.14,-2.61),brake,.034)
	bridge=g.node(self)
	for x in [cx-3.1,cx+3.1]:
		g.timber(self,.355,.28,.24,.14,Vector3(x,.26,-2.61),paint,.042)
		g.cylinder(self,.146,.66,Vector3(x,.53,-2.61),brake)
		legs.append(g.cylinder(self,.104,1.,Vector3(x,.7,-2.61),piston))
		g.cylinder(self,.17,.061,Vector3(x,.85,-2.61),g.gold)
		g.cylinder(bridge,.195,.43,Vector3(x,.21,-2.61),paint)
		g.cylinder(bridge,.14,.055,Vector3(x,.456,-2.61),piston)
	g.timber(bridge,3.025,.29,.43,.115,Vector3(cx,.45,-2.61),paint,.045)
	g.box(bridge,Vector3(5.96,.07,.63),Vector3(cx,.312,-2.61),alloy)
	for i in 12:
		g.box(bridge,Vector3(.055,.014,.28),Vector3(cx-2.67+.1*i,.45,-2.61),brake)
	for z in [-2.4,2.50]:
		g.cylinder(bridge,.054,5.16,Vector3(cx,.196,z),piston,"x")
		for side in [-1,1]:
			var x=cx+side*2.57
			if z<0:g.box(bridge,Vector3(.127,.14,4.99),Vector3(x,.288,.066),brake)
			g.cylinder(bridge,.121,.156,Vector3(x,.204,z),paint,"x",18)
			g.cylinder(bridge,.067,.185,Vector3(x,.204,z),g.gold,"x",12)
	# Maximum 180 mm loaf at 8 mm pitch, leaving the natural heel.
	var blank=g.tools[0].get_child(0).mesh
	for i in floori((g.DEFAULT_MM-5.)/8.):
		var blade=g.geo(bridge,blank,null)
		blade.scale=Vector3(.56,.39,1.02)
		blades.append(blade)
		clamps.append(g.box(bridge,Vector3(.104,.164,.26),Vector3(0,.145,2.50),alloy))
	g.timber(bridge,.52,.163,.226,.069,Vector3(cx+2.42,.372,2.52),paint,.023)
	g.box(bridge,Vector3(.392,.027,.33),Vector3(cx+2.16,.27,2.52),alloy)
	lamp=g.mat("68e2a2",.25)
	lamp.emission_enabled=true
	lamp.emission=Color("4bffb4")
	g.cylinder(bridge,.074,.073,Vector3(cx+2.77,.398,2.52),lamp,"y",18)
	hide()

func pose(g):
	var count=g.blade_count()
	var progress=g.progress
	var depth=smoothstep(.04,CONTACT,progress)-smoothstep(CONTACT,1.,progress)
	var top=g.H[g.type_id]+.19
	bridge.position.y=lerpf(top,.035,depth)
	for leg in legs:
		leg.scale.y=bridge.position.y
		leg.position.y=bridge.position.y*.5+.12
	var slide=.12*sin(progress*TAU*12.)*sin(PI*progress)
	lamp.emission_energy_multiplier=1.9 if g.machine_running else .28
	if previous_count!=count:
		for i in blades.size():
			blades[i].visible=i<count
			clamps[i].visible=i<count
		previous_count=count
	for i in count:
		var x=g.blade_x(i)
		blades[i].position=Vector3(x,0,slide if i%2 else -slide)
		clamps[i].position.x=x
