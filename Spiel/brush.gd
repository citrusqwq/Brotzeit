extends Node3D
# A bench brush. The origin is at the centre of the bristle tips.
const HOME=Vector3(6.98,-.356,-.66)
const YAW=-.57
const BOARD=Vector2(5.42,2.88)
var g
var held=false
var returning=0.
var start
var bristles
var contact
var shadow
var stroke=0.
var cooldown=0.
var hover=0.

func build(owner):
	g=owner
	position=HOME
	rotation.y=YAW
	var beech=g.surface(g.image_part("maple"),"e6ad71",.22)
	var walnut=g.surface(g.image_part("walnut"),"c5885c",.15)
	var edge=g.mat("724021",.5)
	var brass=g.mat("d8a34d",.31,.53)
	shadow=g.ao(g,2.74,1.29,HOME+Vector3.UP*.004,.9)
	shadow.rotation.y=YAW
	contact=g.ao(g,2.8,1.25,Vector3.ZERO,.74)
	contact.hide()
	g.timber(self,.76,.26,.226,.166,Vector3(0,.63,0),beech,.042)
	g.timber(self,.733,.238,.05,.132,Vector3(0,.437,0),edge,.014)
	for x in [-.5,.5]:
		g.cylinder(self,.044,.014,Vector3(x,.632,0),brass,"y",18)
	# Steam-bent handle, brass collar and a hanging eye.
	var grip=g.node(self,Vector3(.58,.524,0))
	grip.rotation.z=.062
	g.timber(grip,.866,.145,.16,.14,Vector3(.796,.08,0),walnut,.036)
	g.timber(grip,.104,.158,.176,.052,Vector3(.27,.088,0),brass,.019)
	g.cylinder(grip,.077,.012,Vector3(1.48,.083,0),brass)
	g.cylinder(grip,.048,.015,Vector3(1.48,.085,0),g.mat("382315"))
	build_bristles()

func build_bristles():
	# One instanced draw for all the tufts, with a darker root and splayed tips.
	var strands=MultiMesh.new()
	strands.transform_format=MultiMesh.TRANSFORM_3D
	strands.use_colors=true
	var fiber=CylinderMesh.new()
	fiber.height=1.
	fiber.top_radius=.025
	fiber.bottom_radius=.031
	fiber.radial_segments=5
	fiber.rings=0
	var m=g.mat("fff5d9",.85)
	m.vertex_color_use_as_albedo=true
	var shades=[Color("8a5329"),Color("c08244"),Color("d9a968"),Color("ffe5b6")]
	fiber.material=m
	strands.mesh=fiber
	strands.instance_count=28*8
	var rand=RandomNumberGenerator.new()
	rand.seed=326
	for i in strands.instance_count:
		var x=(i%28-13.5)*.046+rand.randf_range(-.008,.008)
		var z=(floori(i/28.)-3.5)*.048
		var root=Vector3(x,.412,z)
		var tip=Vector3(x*1.17+rand.randf_range(-.037,.037),rand.randf_range(.001,.036),z*1.42)
		var axis=root-tip
		var rot=Basis(Quaternion(Vector3.UP,axis.normalized()))
		rot.y*=axis.length()
		strands.set_instance_transform(i,Transform3D(rot,(tip+root)*.5))
		strands.set_instance_color(i,shades[rand.randi_range(0,3)])
	bristles=MultiMeshInstance3D.new()
	bristles.multimesh=strands
	add_child(bristles)

func at_point(p):
	var a=g.camera.unproject_position(to_global(Vector3(-.6,.32,0)))
	var b=g.camera.unproject_position(to_global(Vector3(.69,.46,0)))
	var c=g.camera.unproject_position(to_global(Vector3(2.14,.61,0)))
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))<29 or p.distance_to(Geometry2D.get_closest_point_to_segment(p,b,c))<18

func available():
	return not g.menu and g.state in [g.IDLE,g.ORDER]

func press(at):
	if returning>0 or not at_point(at):return false
	if not available():
		g.nudge("砧板空出来就能扫了")
		return true
	held=true
	stroke=0.
	cooldown=0.
	return true

func drag(at):
	if not held:return
	# Intersect the actual cutting plane, even while the cursor is over the rim.
	var ray=g.camera.project_ray_normal(at)
	var pos=g.camera.project_ray_origin(at)
	var target=pos-ray*(pos.y/ray.y)
	var a=Vector2(position.x,position.z)
	var b=Vector2(clampf(target.x,-6.,6.),clampf(target.z,-3.48,3.48))
	var length=a.distance_to(b)
	if length<.008:return
	# Small steps keep a fast mouse stroke from skipping crumbs.
	var steps=ceili(length/.19)
	var delta=(b-a)/steps
	for i in steps:
		a+=delta
		if absf(a.x)<6. and absf(a.y)<3.42:
			push_crumbs(a,delta)
			stroke+=delta.length()
	if stroke>.22 and cooldown<=0:
		g.sfx.play("sweep",clampf(.91+stroke*.10,.94,1.18),-12)
		stroke=0.
		cooldown=.135
	shadow.hide()
	position=Vector3(b.x,.012,b.y)
	rotation.y=lerpf(rotation.y,.035+.18*delta.normalized().y,.28)
	bristles.rotation.z=delta.normalized().x*.12
	contact.position=Vector3(b.x,.005,b.y)
	contact.visible=absf(b.x)<5.22 and absf(b.y)<2.78

func push_crumbs(center,step):
	for chip in g.shavings:
		if not chip.sleep:continue
		var node=chip.node
		var offset=Vector2(node.position.x,node.position.z)-center
		if (offset/Vector2(.87,.41)).length_squared()>1.:continue
		var d=step+step.orthogonal()*(chip.r-.02)*4.
		node.position+=Vector3(d.x,0,d.y)
		node.rotation.x+=d.y*5
		node.rotation.z-=d.x*5
		if absf(node.position.x)>BOARD.x or absf(node.position.z)>BOARD.y:
			chip.sleep=false
			chip.falling=true
			chip.v=Vector3(step.x,.0,step.y).normalized()*1.28+Vector3.UP*.5

func release():
	if not held:return
	held=false
	contact.hide()
	bristles.rotation.z=0.
	if shadow.visible:
		reset()
		return
	start=transform
	returning=.32

func reset():
	shadow.show()
	held=false
	returning=0.
	contact.hide()
	hover=0.
	bristles.rotation.z=0.
	position=HOME
	rotation=Vector3(0,YAW,0)

func advance(dt):
	cooldown-=dt
	if held:
		if not available():release()
		else:
			bristles.rotation.z=move_toward(bristles.rotation.z,0.,dt*1.55)
			return
	if returning>0.:
		returning=maxf(0.,returning-dt)
		var t=smoothstep(.0,.32,.32-returning)
		transform=start.interpolate_with(Transform3D(Basis(Vector3.UP,YAW),HOME),t)
		position.y+=sin(t*PI)*.93
		shadow.visible=t>.92
		if returning==0:reset()
		return
	hover=move_toward(hover,1. if available() and at_point(g.cursor) else 0.,dt*9.)
	position=HOME+Vector3.UP*.078*hover
	rotation.z=.03*hover
