extends Node3D
# A roll of folded sleeves, clamped outside the left edge of the board.
const HOME=Vector3(-6.33,-.355,-.03)
const SIZE=Vector3(.67,.67,.69)
const GUIDE=Vector3(.19,.915,0)
const OUTLET=HOME+GUIDE*SIZE
const FEED=.22
var g
var drum
var flap
var hem
var arrow
var motor
var indicator
var prime=false

func build(owner):
	g=owner
	position=HOME
	scale=SIZE
	var walnut=g.surface(g.image_part("walnut"),"c58861",.23)
	var enamel=g.mat("225051",.32,.16)
	var brass=g.mat("c98840",.32,.63)
	var film=g.mat("e2e8de",.24,.11)
	var edge=g.mat("b9c9c7",.38,.13)
	g.ao(self,2.1,3.55,Vector3(0,.004,0),.9)
	g.timber(self,.553,1.22,.15,.105,Vector3(0,.16,0),walnut,.035)
	drum=g.node(self,Vector3(0,.534,0))
	g.cylinder(drum,.364,1.94,Vector3.ZERO,film,"z",40)
	for side in [-1,1]:
		var z=side*1.065
		g.cylinder(drum,.371,.038,Vector3(0,0,.94*side),edge,"z",40)
		g.cylinder(drum,.217,.103,Vector3(0,0,.97*side),brass,"z")
		g.timber(self,.421,.069,.654,.064,Vector3(0,.793,z),walnut,.027)
		g.cylinder(self,.146,.069,Vector3(0,.535,z*1.084),brass,"z")
		g.cylinder(self,.081,.078,Vector3(0,.535,z*1.091),g.dark,"z")
	for i in 5:
		var tick=g.node(drum)
		tick.rotation.z=i*TAU/5
		g.box(tick,Vector3(.013,.008,1.85),Vector3(0,.364,0),edge)
	g.cylinder(self,.06,2.09,Vector3(.434,.841,0),g.inox,"z",16)
	motor=g.node(self)
	g.timber(motor,.504,.18,.79,.075,Vector3(0,.81,1.118),enamel,.034)
	indicator=g.mat("74ffca")
	indicator.emission=Color("69ffd4")
	g.cylinder(motor,.049,.015,Vector3(.285,.55,1.303),indicator,"z",16)
	for i in 4:g.box(motor,Vector3(.039,.19,.012),Vector3(-.31+i*.092,.54,1.30),g.dark)
	# The folded end stays attached to the guide until the perforation separates.
	flap=g.node(self,GUIDE)
	# Roll over the guide, hang down beside the plinth and curl onto the table.
	var path=[Vector2(0,0),Vector2(.23,0),Vector2(.288,-.013),Vector2(.328,-.059),
		Vector2(.347,-.126),Vector2(.39,-.45),Vector2(.427,-.74),Vector2(.457,-.82),
		Vector2(.50,-.865),Vector2(.56,-.887),Vector2(.70,-.893),Vector2(.89,-.893)]
	var sheet=g.mesh_data()
	for i in path.size():
		var t=float(i)/(path.size()-1)
		for j in 17:
			var z=(j-8)*.111
			var wave=.012*sin(z*18.+t)*sin(PI*t)
			g.put(sheet,Vector3(path[i].x+wave,path[i].y+wave*.5,z),Vector2(t,j/16.))
			if i and j:g.join(sheet,(i-1)*17+j-1,17)
	var thin=g.mat(Color(.85,.93,.95,.43),.22,.19)
	thin.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	thin.cull_mode=BaseMaterial3D.CULL_DISABLED
	g.geo(flap,g.solid(sheet,thin),null).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hem=g.box(flap,Vector3(.042,.014,1.79),Vector3(path[-1].x,path[-1].y,0),film)
	arrow=g.node(self,Vector3(.152,.965,0))
	g.timber(arrow,.238,.354,.025,.076,Vector3.ZERO,enamel,.008)
	for x in [-.10,.066]:
		for side in [-1,1]:
			var bar=g.box(arrow,Vector3(.055,.014,.254),Vector3(x,.01,side*.091),g.gold)
			bar.rotation.y=-side*.59
	sync()

func grip():
	return g.camera.unproject_position(arrow.global_position)

func hit(at):
	if g.menu or g.state!=g.BAG or g.robot:return false
	return near_strip(at,drum,.97,54) or near_strip(at,hem,.89,32) or at.distance_to(grip())<48

func near_strip(at,part,half_width,radius):
	var a=g.camera.unproject_position(part.to_global(Vector3.BACK*half_width))
	var b=g.camera.unproject_position(part.to_global(Vector3.FORWARD*half_width))
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,b))<radius

func sync():
	motor.visible=g.levels[3]>0
	indicator.emission_enabled=g.robot
	var ready=g.state==g.BAG
	var amount=g.drawn if ready else 0.
	var slide=smoothstep(.0,.32,amount)
	drum.rotation.z=-TAU*slide
	# Feed the next tab before the current bag closes, without a pop at LABEL.
	var refill=smoothstep(.56,.88,amount)
	flap.visible=amount<.35 or refill>0.
	var stretch=smoothstep(.0,.13,amount)*(1.-refill)
	flap.rotation.z=.12*stretch
	flap.scale.y=1.-.94*stretch
	# Lift the hem clear of the board before pulling it to the right.
	var reach=smoothstep(.065,.18,amount)
	flap.scale.x=lerpf((1.+1.68*reach)*(1.-.99*smoothstep(.20,.35,amount)),1.,refill)
	arrow.visible=ready and not g.robot and amount<.17
	if arrow.visible:
		var hot=hit(g.cursor)
		arrow.scale=Vector3.ONE*(1.17 if hot else 1.+.065*sin(g.phase*5.))
