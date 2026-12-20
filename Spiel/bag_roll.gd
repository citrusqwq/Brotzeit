extends Node3D
# A roll of folded sleeves, clamped outside the left edge of the board.
const HOME=Vector3(-6.02,-.355,-.10)
const OUTLET=Vector3(-5.83,.56,-.10)
const FEED=.22
var g
var drum
var flap
var arrow
var motor
var indicator
var prime=false

func build(owner):
	g=owner
	position=HOME
	scale.z=.84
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
	flap=g.node(self,OUTLET-HOME)
	var sheet=g.mesh_data()
	for i in 13:
		var t=i/12.
		for j in 17:
			var z=(j-8)*.111
			var y=-.34*smoothstep(.04,1.,t)+.018*sin(z*18.+t)*t
			g.put(sheet,Vector3(t*.92+.012*t*sin(z*24.),y,z),Vector2(t,j/16.))
			if i and j:g.join(sheet,(i-1)*17+j-1,17)
	var thin=g.mat(Color(.85,.93,.95,.43),.22,.19)
	thin.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	thin.cull_mode=BaseMaterial3D.CULL_DISABLED
	g.geo(flap,g.solid(sheet,thin),null).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.box(flap,Vector3(.042,.014,1.79),Vector3(.91,-.318,0),film)
	arrow=g.node(flap,Vector3(.62,-.202,0))
	arrow.rotation.z=-.49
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
	var a=g.camera.unproject_position(drum.global_position+Vector3.BACK*.97)
	var b=g.camera.unproject_position(drum.global_position+Vector3.FORWARD*.97)
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,b))<54 or at.distance_to(grip())<65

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
	var stretch=smoothstep(.0,.24,amount)*(1.-refill)
	flap.rotation.z=.20*stretch
	flap.scale.y=1.-.8*stretch
	flap.scale.x=lerpf((1.+.83*stretch)*(1.-.99*smoothstep(.20,.35,amount)),1.,refill)
	arrow.visible=ready and not g.robot and amount<.17
	if arrow.visible:
		var hot=hit(g.cursor)
		arrow.scale=Vector3.ONE*(1.17 if hot else 1.+.065*sin(g.phase*5.))
		arrow.scale.x/=flap.scale.x
