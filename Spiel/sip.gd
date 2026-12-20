extends RefCounted
# Hold the near rim to the camera. The glass tips around this point, while
# the beer surface stays horizontal in the room.
const TOWARD=Vector3(-.69,0,.724)
const TIMES=[.70,1.10,1.53]
const SAMPLES=48
var elapsed=0.0
var next_sound=0
var angles=[]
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
	lip=Vector3.UP*(base+height)+TOWARD*rim_radius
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
		var reach=s*disc.y
		if d>=reach:sum+=PI*disc.y*disc.y
		elif d> -reach:
			var x=d/reach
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
	var lift=smoothstep(.0,.64,elapsed)
	var back=smoothstep(lower,lower+.8,elapsed)
	var tilt=angles[0]*smoothstep(.26,.70,elapsed)
	var bob=0.
	for i in count:
		var part=smoothstep(TIMES[i],TIMES[i]+.32,elapsed)
		tilt+=(angles[i+1]-angles[i])*part
		bob+=sin(part*PI)
	var angle=tilt*(1.-smoothstep(lower,lower+.64,elapsed))
	var rotation=Basis(Vector3.UP.cross(TOWARD).normalized(),angle)
	var mouth=lip.lerp(Vector3(-.75,3.94-.065*bob,4.0+1.6*sin(tilt)),lift*(1.-back))
	# Clear the nozzle before lifting the rim.
	mouth.y=lerpf(lip.y,mouth.y,smoothstep(.14,.46,elapsed))+.1*sin(lift*PI)
	cup.transform=Transform3D(rotation,mouth-rotation*lip)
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
		material.set_shader_parameter("head",head*(1.-smoothstep(angles[0],PI*.5,tilt)))
	return false
