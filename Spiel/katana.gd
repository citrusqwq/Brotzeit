extends RefCounted

# Screen gestures are tested against the projected loaf, even if a fast
# swipe crosses both edges between two consecutive mouse samples.
const TRAVEL=42.
const FLASH=.32
var anchor=Vector2.ZERO
var stroke=Vector2.ZERO
var center=Vector2.ZERO
var direction=Vector2.RIGHT
var age=FLASH
var altitude=0.
var tilt=0.
var descent=0.
var aerial=false

static func model(g):
	var sword=g.node(g)
	var steel=g.mat("d2ecf6",.22,.25)
	steel.vertex_color_use_as_albedo=true
	steel.cull_mode=BaseMaterial3D.CULL_DISABLED
	var mesh=g.mesh_data()
	# Taper the cutting edge up to the spine, with a bright wavy temper line.
	var profile=[[0.,.002,1.58],[.056,.022,1.42],[.069,.026,.64],[.245,.046,.83],[.27,.048,.34],[.337,.034,.64],[.353,.0,1.21]]
	for side in [-1,1]:
		var start=mesh[0].size()
		for i in 121:
			var t=i/120.
			var tip=pow(1.-t,25.)
			var curve=.46*pow(1.-t,2.)
			for j in profile.size():
				var p=profile[j]
				var wave=.012*sin(85*t) if j==1 or j==2 else 0.
				var y=curve+lerpf(p[0]+wave,.352,tip)
				var v=p[2]*(.87+.28*pow(cos(6*t),8.))
				g.put(mesh,Vector3(side*p[1]*(1.-tip),y,-3.65+5.68*t),Vector2(t,j/6.),Color(v,v,v))
				if i and j:g.join(mesh,start+(i-1)*7+j-1,7,side>0)
	g.geo(sword,g.solid(mesh,steel),null)
	var wrap=g.mat("981d25",.44)
	var black=g.mat("161421",.39,.21)
	var brass=g.mat("e9ab44",.25,.36)
	g.box(sword,Vector3(.13,.39,.27),Vector3(0,.18,1.96),brass)
	g.cylinder(sword,.43,.075,Vector3(0,.18,2.1),brass,"z")
	g.cylinder(sword,.391,.11,Vector3(0,.18,2.1),black,"z")
	for i in 8:
		var a=TAU*i/8.
		g.cylinder(sword,.04,.12,Vector3(.315*cos(a),.18+.315*sin(a),2.1),brass,"z",10)
	g.cylinder(sword,.143,1.86,Vector3(0,.18,3.12),wrap,"z")
	for i in 8:
		for side in [-1,1]:
			var band=g.cylinder(sword,.156,.079,Vector3(0,.18,2.4+.211*i),black,"z",20)
			band.rotation.y=.54*side
	for z in [2.22,4.03]:
		g.cylinder(sword,.171,.144,Vector3(0,.18,z),brass,"z")
		g.cylinder(sword,.175,.064,Vector3(0,.18,z),black,"z")
	return sword

func point(g,f):
	return g.camera.unproject_position(g.group.to_global(Vector3(g.span*f,g.H[g.type_id]*.48,0)))

func press(at):
	anchor=at
	stroke=Vector2.ZERO

func swipe(g,to):
	var delta=to-anchor
	# Count the return stroke from the furthest point of the first swing.
	if delta.dot(stroke)>0.:
		anchor=to
		return
	if delta.length()<TRAVEL:return
	if stroke!=Vector2.ZERO and delta.normalized().dot(stroke)>-.20:return
	var pair=Geometry2D.get_closest_points_between_segments(anchor,to,point(g,.08),point(g,.92))
	var mid=point(g,.5)
	var top=g.camera.unproject_position(g.group.to_global(Vector3(g.span*.5,g.H[g.type_id],-g.W[g.type_id]*.6)))
	if pair[0].distance_to(pair[1])<=mid.distance_to(top)+12.:
		stroke=delta.normalized()
		strike(g,stroke)
	anchor=to

func strike(g,dir):
	center=point(g,.5)
	direction=dir
	age=0.
	altitude=g.group.position.y-g.PIECE_H
	tilt=g.group.rotation.z
	aerial=g.state==g.ENTER and g.phase<.48
	g.ticket.patience=-1
	g.drawer_open=false
	g.sfx.play("slash",1.15 if g.cutn else .94,-3,true)
	g.step_cut()
	if g.state!=g.BAG:return
	descent=.13+sqrt(maxf(0.,altitude)/45.) if aerial else .0
	# Finish in the normal bag state. Keep the sleeve off until touchdown.
	g.phase=-descent
	if not aerial:land(g)

func land(g):
	g.group.position.y=g.PIECE_H
	g.group.rotation.z=0.
	g.shell_shadow.scale.z=1.

func advance(g,dt):
	if g.phase>=0.:
		land(g)
		g.sfx.land(g.type_id,g.board_id)
		if g.reward_sound:g.sfx.play("ding",1.5,-11.,true)
		return
	# Brief hang time on impact, then accelerate into the board.
	var u=clampf((descent+g.phase-.13)/maxf(.001,descent-.13),0.,1.)
	var h=altitude*(1.-u*u)
	g.group.position.y=g.PIECE_H+h
	g.group.rotation.z=tilt*(1.-u)
	g.shell_shadow.scale.z=1./(1.+h*.52)

func pose(g):
	var sword=g.tools[g.KATANA]
	var slashing=age<.19
	sword.visible=g.state!=g.BAG or slashing
	if not sword.visible:return
	var dir=Vector2(-.72,-.69)
	var at=Vector2(1096,513)
	var scale=.58
	if slashing:
		var t=smoothstep(0.,.19,age)
		dir=direction.rotated(lerpf(-.61,.46,t))
		at=center+direction*lerpf(-235.,545.,t)
		scale=.88
	var camera=g.camera
	var z=(camera.global_basis*Vector3(-dir.x,dir.y,0)).normalized()
	var x=camera.global_basis.z.rotated(z,-.35)
	var basis=Basis(x,z.cross(x),z).scaled(Vector3.ONE*scale)
	sword.global_transform=Transform3D(basis,camera.project_position(at,12.))

func draw(ui):
	if age>=FLASH:return
	var t=age/FLASH
	var fade=1.-smoothstep(.1,1.,t)
	var normal=direction.orthogonal()
	var neon=Color("ffbb39") if aerial else Color("49d8fa")
	# Tapered, slightly curved streaks with a white-hot leading edge.
	for j in 3:
		var strip=PackedVector2Array()
		var width=[21.,5.,1.8][j]*fade
		var tint=neon if j!=1 else Color("fffbed")
		tint.a=fade*(.62 if j==0 else .97)
		for side in [1,-1]:
			for i in 25:
				var u=(i/12.-1.)*side
				var offset=34.*u*u-13.+side*maxf(.1,width*(1.-u*u))
				if j==2:offset+=29.+16.*u
				strip.append(center+direction*(u*(310.+64.*t)+75.*t)+normal*offset)
		ui.draw_colored_polygon(strip,tint)
	for i in 14:
		var angle=i*2.4
		var delta=direction*cos(angle)+normal*sin(angle)*.55
		var hit=center+delta*(38.+(120.+(i*67)%160)*t)
		ui.line(hit,hit+delta*(14.+i)*fade,Color(neon,fade),2.)
