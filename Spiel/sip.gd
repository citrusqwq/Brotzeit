extends RefCounted
# The near edge of the glass stays at the player's lower lip during a sip.
const MOUTH_DISTANCE=4.4
const MOUTH_Y=1.02
const TIMES=[.70,1.10,1.53]
const SAMPLES=48
var elapsed=0.0
var next_sound=0
var angles=[]
var camera
var glass
var reach=0.
var rest_view
var pitch_axis
var lip
var rim_radius
var base
var height
var discs=[]
var initial_volume
var head
var drink
var material

func build(g,cup,room):
	var profile=room.PROFILE
	base=room.BASE
	height=room.HEIGHT
	rim_radius=profile[-1].y
	glass=room.glass
	camera=room.cam
	camera.attributes=CameraAttributesPractical.new()
	camera.attributes.dof_blur_far_distance=8.5
	camera.attributes.dof_blur_far_transition=5.
	camera.attributes.dof_blur_far_enabled=true
	camera.attributes.dof_blur_amount=0.
	rest_view=camera.transform
	pitch_axis=rest_view.basis.x
	var toward=rest_view.basis.z.slide(Vector3.UP).normalized()
	lip=Vector3.UP*(base+height)+toward*rim_radius
	var mesh=g.mesh_data()
	for j in profile.size():
		var p=profile[j]
		for i in 65:
			var a=TAU*i/64.0
			g.put(mesh,Vector3(cos(a)*p.y,base+p.x*height,sin(a)*p.y),Vector2(i/64.0,p.x))
			if i and j:g.join(mesh,(j-1)*65+i-1,65)
	# A plane large enough to cut through the entire tilted glass. The
	# fragment shader trims this down to the actual edge of the foam.
	var start=mesh[0].size()
	for i in 4:
		g.put(mesh,Vector3((i%2)*8-4,0,(i>>1)*8-4),Vector2(2+i%2,i>>1))
	g.join(mesh,start,2)
	material=ShaderMaterial.new()
	material.shader=preload("res://beer.gdshader")
	material.set_shader_parameter("profile",PackedVector2Array(profile))
	material.set_shader_parameter("base",base)
	material.set_shader_parameter("height",height)
	drink=g.geo(cup,g.solid(mesh,material),null)
	drink.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drink.hide()
	for i in SAMPLES:
		var t=(i+.5)/SAMPLES
		discs.append(Vector2(base+t*height,room.radius(t)))

# Integrate the submerged circular segments, omitting a constant disc thickness.
func volume(angle,level):
	var c=cos(angle)
	var s=sin(angle)
	var sum=0.
	for disc in discs:
		var d=level-c*disc.x
		var span=s*disc.y
		if d>=span:sum+=PI*disc.y*disc.y
		elif d> -span:
			var x=d/span
			sum+=(acos(-x)+x*sqrt(maxf(0,1.-x*x)))*disc.y*disc.y
	return sum

func brim(angle):
	return lip.y*cos(angle)-rim_radius*sin(angle)

func tip_for(amount):
	var low=0.
	var high=PI*.5
	for i in 13:
		var a=(low+high)*.5
		if volume(a,brim(a))>amount:low=a
		else:high=a
	return high

func start(liquid,foam,at):
	elapsed=at
	initial_volume=volume(0.,base+height*minf(1,liquid+foam))
	head=height*foam
	var count=clampi(ceili(liquid*3.1),1,3)
	angles.clear()
	for i in count:
		angles.append(tip_for(initial_volume*(1.-float(i)/count)))
	angles.append(1.64)
	next_sound=0
	while next_sound<count and TIMES[next_sound]<=elapsed:next_sound+=1

func reset(cup):
	reach=0.
	camera.attributes.dof_blur_amount=0.
	glass.set_shader_parameter("close_up",reach)
	camera.transform=rest_view
	cup.transform=Transform3D.IDENTITY
	drink.hide()

func advance(cup,sfx,dt):
	elapsed+=dt
	var count=angles.size()-1
	var lower=TIMES[count-1]+.44
	if elapsed>=lower+.80:return true
	if next_sound<count and elapsed>=TIMES[next_sound]:
		sfx.play("gulp%d"%next_sound,1.0,-5,true)
		next_sound+=1
	var lift=smoothstep(.0,.68,elapsed)
	var back=smoothstep(lower,lower+.8,elapsed)
	var tilt=angles[0]*smoothstep(.25,.70,elapsed)
	var bob=0.
	for i in count:
		var part=smoothstep(TIMES[i],TIMES[i]+.32,elapsed)
		tilt+=(angles[i+1]-angles[i])*part
		bob+=sin(part*PI)
	var angle=tilt*(1.-smoothstep(lower,lower+.64,elapsed))
	var rotation=Basis(pitch_axis,angle)
	reach=lift*(1.-back)
	camera.attributes.dof_blur_amount=.125*smoothstep(.35,.95,reach)
	glass.set_shader_parameter("close_up",reach)
	# Look up a little as the bottom lifts. Keep the point of contact
	# fixed in eye space so the glass never drifts sideways between gulps.
	var pitch=reach*(.012+.072*smoothstep(.45,1.64,angle)+.007*bob)
	camera.transform=rest_view*Transform3D(Basis(Vector3.RIGHT,pitch),Vector3.ZERO)
	var half_frame=MOUTH_DISTANCE*tan(deg_to_rad(camera.fov)*.5)
	var mouth=camera.transform*Vector3(0,-MOUTH_Y*half_frame,-MOUTH_DISTANCE)
	var travel=reach*(1.+.62*(1.-reach))
	var contact=lip.lerp(mouth,travel)
	contact.y+=.62*sin(travel*PI)
	cup.transform=Transform3D(rotation,contact-rotation*lip)
	drink.visible=tilt<PI*.5
	if drink.visible:
		var level=brim(tilt)
		if tilt<angles[0]:
			# Before the first sip we conserve the poured volume.
			var bottom=-1.
			for i in 12:
				var mid=(bottom+level)*.5
				if volume(tilt,mid)<initial_volume:bottom=mid
				else:level=mid
		material.set_shader_parameter("up",rotation.inverse()*Vector3.UP)
		material.set_shader_parameter("level",level)
		material.set_shader_parameter("tilt",tilt)
		material.set_shader_parameter("head",head*(1.-smoothstep(angles[0],PI*.5,tilt)))
	return false
