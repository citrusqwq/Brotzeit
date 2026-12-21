extends Node3D
# A separate little counter, with its own camera and no economic rewards.
enum { EMPTY, FLOWING, SETTLING, SCORED, DRINKING }
const BASE=.21
const HEIGHT=3.10
const MARK=.90
const PROFILE=[Vector2(0,.40),Vector2(.08,.38),Vector2(.29,.384),
	Vector2(.42,.43),Vector2(.66,.59),Vector2(.79,.635),Vector2(.94,.625),Vector2(1,.60)]
var g
var cam
var lever
var stream
var pour_sound
var cup
var glass
var sip=preload("res://sip.gd").new()
var bands=[]
var fizz=[]
var froth
var cap
var stage=EMPTY
var liquid=0.0
var foam=0.0
var valve=0.0
var clock=0.0
var delay=0.0
var speed=.34
var score=0
var verdict=""

func radius(height):
	for i in range(1,PROFILE.size()):
		var end=PROFILE[i]
		var start=PROFILE[i-1]
		if height<=end.x:return lerpf(start.y,end.y,inverse_lerp(start.x,end.x,height))
	return PROFILE[-1].y

func ring_at(y,r,tube,material):
	var mesh=TorusMesh.new()
	mesh.inner_radius=r-tube
	mesh.outer_radius=r+tube
	mesh.rings=64
	mesh.ring_segments=10
	g.geo(cup,mesh,material,Vector3(0,y,0))

func build(owner):
	g=owner
	position=Vector3(-84,0,0)
	cam=Camera3D.new()
	add_child(cam)
	cam.fov=25.15
	cam.position=Vector3(.1,4.51,15)
	cam.look_at(to_global(Vector3(0,2.65,0)))
	var wood=g.surface(g.image_part("maple"),"ac6940",.44)
	var navy=g.mat("102e33",.55)
	var black=g.mat("151f26",.36)
	var metal=g.mat("b97c37",.29,.52)
	var biscuit=g.mat("ffe7bb",.29)
	var gold=g.mat("f9ba57",.25,.4)
	var tile=[g.mat("275152",.30),g.mat("25494b",.34),g.mat("285153",.38)]
	g.timber(self,8,4,.27,.12,Vector3(0,0,1.12),wood)
	g.box(self,Vector3(16,9,.2),Vector3(0,4,-2.62),navy)
	for i in range(-5,6):
		for j in 9:
			g.timber(self,.75,.35,.095,.044,Vector3(i*1.52+(j%2)*.76,.36+j*.72,-2.41),tile[absi(i+5*j)%3],.019).rotation.x=PI*.5
	g.box(self,Vector3(15,.23,.27),Vector3(0,.12,-2.33),wood)
	g.box(self,Vector3(15,.026,.29),Vector3(0,.25,-2.33),gold)
	g.ao(self,3.8,3.8,Vector3(0,.006,0),.96)
	g.cylinder(self,.94,.062,Vector3(0,.038,0),navy)
	g.cylinder(self,.922,.018,Vector3(0,.074,0),gold)
	g.cylinder(self,.87,.02,Vector3(0,.088,0),navy)
	# Ceramic handle, brass draft tower, nozzle and adjustable flow.
	var x=1.77
	var z=-1.05
	g.cylinder(self,.48,4.24,Vector3(x,2.14,z),metal)
	for y in [.12,.4,3.7,4.48]:
		g.cylinder(self,.55,.09,Vector3(x,y,z),gold)
	g.cylinder(self,.62,.18,Vector3(x,.1,z),black)
	g.cylinder(self,.493,2.55,Vector3(x,2.03,z),navy)
	g.cylinder(self,.55,.46,Vector3(x,4.2,z),metal)
	g.ellipsoid(self,Vector3(.54,.18,.54),Vector3(x,4.52,z),gold)
	g.cylinder(self,.19,1.84,Vector3(.9,4.17,z),metal,"x")
	for at in [.34,1.13]:g.cylinder(self,.23,.10,Vector3(at,4.17,z),gold,"x")
	g.cylinder(self,.21,1.14,Vector3(0,4.17,-.55),metal,"z")
	g.cylinder(self,.24,.53,Vector3(0,4.11,0),gold)
	g.cylinder(self,.13,.30,Vector3(0,3.76,0),metal)
	g.cylinder(self,.146,.048,Vector3(0,3.615,0),black)
	lever=g.node(self,Vector3(0,4.32,0))
	g.cylinder(lever,.06,.36,Vector3(0,.13,0),metal)
	g.cylinder(lever,.125,.64,Vector3(0,.58,0),biscuit)
	for y in [.29,.88]:g.cylinder(lever,.14,.046,Vector3(0,y,0),gold)
	g.ellipsoid(lever,Vector3(.128,.09,.128),Vector3(0,.9,0),biscuit)
	g.cylinder(self,.421,.14,Vector3(x,2.36,z+.5),gold,"z")
	g.cylinder(self,.39,.04,Vector3(x,2.36,z+.58),biscuit,"z")
	var badge=Label3D.new()
	add_child(badge)
	badge.position=Vector3(x,2.36,z+.608)
	badge.text="0,0%"
	badge.font=g.serif
	badge.font_size=64
	badge.pixel_size=.0039
	badge.outline_size=0
	badge.modulate=Color("633319")
	var lamp=OmniLight3D.new()
	lamp.light_color=Color("ffdb9a")
	lamp.light_energy=3.2
	lamp.omni_range=6
	lamp.position=Vector3(-2,3.7,2)
	add_child(lamp)
	cup=g.node(self)
	build_glass(gold)
	sip.build(g,cup,self)
	build_sound()
	update(0)

func build_sound():
	# A short filtered rush for the valve, with a soft attack.
	var tone=AudioStreamWAV.new()
	tone.mix_rate=22050
	tone.format=AudioStreamWAV.FORMAT_16_BITS
	var buffer=PackedByteArray()
	var frames=roundi(tone.mix_rate*3.5)
	buffer.resize(frames*2)
	var source=RandomNumberGenerator.new()
	source.seed=5302
	var low=0.0
	var high=0.0
	var swell=0.0
	for i in frames:
		var raw=source.randf_range(-1,1)
		low=lerpf(low,raw,.043)
		high=lerpf(high,raw,.32)
		swell=lerpf(swell,source.randf_range(-1,1),.004)
		var gain=minf(1.0,i/940.0)*clampf(.78+swell*4,.48,1.05)
		buffer.encode_s16(2*i,clampi(int((high+1.6*low)*gain*8500),-32000,32000))
	tone.data=buffer
	pour_sound=AudioStreamPlayer.new()
	pour_sound.stream=tone
	pour_sound.volume_db=-17
	add_child(pour_sound)

func build_glass(gold):
	glass=ShaderMaterial.new()
	glass.shader=Shader.new()
	glass.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float close_up;
instance uniform bool foot=false;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	float rim=pow(clamp(1.0-abs(dot(NORMAL,VIEW)),0.,1.),2.2+close_up*1.6);
	float window=0.42*(1.0-smoothstep(0.005,0.055,abs(NORMAL.x+0.74)))
		+0.36*(1.0-smoothstep(0.003,0.028,abs(NORMAL.x-0.64)));
	ALBEDO=vec3(0.9,0.98,1.0);
	ALPHA=0.043+rim*(.74-.34*close_up)+window*(1.-.44*close_up);
	if(foot && close_up>0.){
		float d=length(pos.xz);
		float ring=1.-smoothstep(.0,.022,abs(d-.345));
		float shine=smoothstep(.19,.42,d)*(.6+pos.x);
		ALBEDO=mix(ALBEDO,vec3(.39,.55,.57)+shine+ring*.32,close_up);
		ALPHA+=close_up*(.16+.17*ring+.10*shine);
	}
}
"""
	var amber=ShaderMaterial.new()
	amber.shader=Shader.new()
	amber.shader.code="""
shader_type spatial;
render_mode unshaded;
void fragment() {
	float edge=abs(dot(NORMAL,VIEW));
	float h=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).y;
	vec3 beer=mix(vec3(.64,.103,.001),vec3(1.55,.59,.006),pow(1.-edge, .75));
	ALBEDO=beer*(1.2-.28*sin(h*1.65)) + vec3(.08,.011,.0);
}
"""
	var cream=g.mat("fff1c8",.86)
	var sparkle=g.mat("ffdb7b",.31)
	var mesh=g.mesh_data()
	for j in PROFILE.size():
		var p=PROFILE[j]
		for i in 65:
			var a=TAU*i/64.0
			g.put(mesh,Vector3(cos(a)*(p.y+.024),BASE+p.x*HEIGHT,sin(a)*(p.y+.024)),Vector2(i/64.0,p.x))
			if i and j:g.join(mesh,(j-1)*65+i-1,65)
		if j>0:
			var b=g.cylinder(cup,.4,1,Vector3.ZERO,amber,"y",64)
			b.mesh.bottom_radius=PROFILE[j-1].y
			b.mesh.cap_top=false
			b.mesh.cap_bottom=false
			bands.append(b)
	var wall=g.geo(cup,g.solid(mesh,glass),null)
	wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var foot=g.cylinder(cup,.456,.12,Vector3(0,.16,0),glass)
	foot.set_instance_shader_parameter("foot",true)
	ring_at(.138,.438,.03,glass)
	ring_at(BASE+HEIGHT,.622,.018,glass)
	for dh in [-.012,.012]:
		ring_at(BASE+HEIGHT*(MARK+dh),radius(MARK+dh)+.029,.009,gold)
	stream=g.cylinder(self,.072,1,Vector3.ZERO,amber)
	cap=g.cylinder(cup,1,1,Vector3.ZERO,cream,"y",64)
	froth=g.node(cup)
	var random=RandomNumberGenerator.new()
	random.seed=2961
	for i in 57:
		var r=random.randf_range(.044,.094)
		var a=i*2.4
		var d=sqrt(i/57.0)*.89
		g.ellipsoid(froth,Vector3(r,r*.58,r),Vector3(cos(a)*d,.001,sin(a)*d),cream)
	for i in 48:
		var r=random.randf_range(.007,.018)
		fizz.append(g.ellipsoid(cup,Vector3.ONE*r,Vector3.ZERO,sparkle))

func snapshot():
	if stage==EMPTY:return {}
	return {"liquid":liquid,"foam":foam,"score":score,"verdict":verdict,
		"scored":stage in [SCORED,DRINKING],"sip":sip.elapsed if stage==DRINKING else -1.0}

func restore_serving(data):
	pour_sound.stop()
	sip.reset(cup)
	valve=0
	liquid=data.get("liquid",0.0)
	foam=data.get("foam",0.0)
	score=data.get("score",0)
	verdict=data.get("verdict","")
	stage=EMPTY
	if liquid>0:
		stage=SCORED if data.scored else SETTLING
		delay=.52
		if data.sip>=0:start_drink(data.sip)
	update(0)

func start_drink(elapsed=0.0):
	stage=DRINKING
	valve=0
	stream.hide()
	for band in bands:band.hide()
	cap.hide()
	froth.hide()
	for bubble in fizz:bubble.hide()
	sip.start(liquid,foam,elapsed)
	sip.advance(cup,g.sfx,0)

func press():
	if stage==SCORED:
		start_drink()
		return
	if stage!=EMPTY:return
	stage=FLOWING
	liquid=0
	foam=0
	valve=0
	speed=g.rng.randf_range(.303,.381)
	g.sfx.play("clip",.79,-13)
	if not g.sfx.muted:pour_sound.play()

func release():
	if stage!=FLOWING:return
	pour_sound.stop()
	stage=SETTLING
	delay=.52

func finish():
	pour_sound.stop()
	if liquid<.012:
		liquid=0
		foam=0
		stage=EMPTY
		return
	stage=SCORED
	var fill=liquid+foam
	score=maxi(0,100-roundi(absf(fill-MARK)*320))
	if fill>1.0:
		score=0
		verdict="顺手把吧台也洗了。"
	elif score>=93:verdict="泡沫精确到毫米！"
	elif fill>MARK:verdict="泡沫有自己的想法。"
	elif score>60:verdict="再来一小口就好。"
	else:verdict="这杯按试饮装算。"
	g.sfx.play("ding" if score>=93 else "clip",1.14,-10)
	g.pub_best=maxi(score,g.pub_best)
	g.medals.track(27,g.pub_best)
	g.save()

func update(dt):
	clock+=dt
	valve=move_toward(valve,1.0 if stage==FLOWING else 0.0,dt*6.2)
	lever.rotation.z=valve*.70
	if stage==DRINKING:
		if not sip.advance(cup,g.sfx,dt):return
		sip.reset(cup)
		stage=EMPTY
		liquid=0
		foam=0
		g.sfx.play("coaster",1.0,-9,true)
		g.drink_finished()
	if stage in [FLOWING,SETTLING]:
		liquid+=dt*valve*speed
		var target=minf(.12,liquid*.16)
		foam=move_toward(foam,target,dt*.12)
		if liquid+foam>=1.02:finish()
		elif stage==SETTLING:
			delay-=dt
			if delay<=0:finish()
	var top=minf(liquid+foam,1.02)
	for j in bands.size():
		var a=PROFILE[j]
		var b=PROFILE[j+1]
		var end=minf(b.x,liquid)
		var band=bands[j]
		band.visible=end>a.x
		if not band.visible:continue
		band.position.y=BASE+HEIGHT*(a.x+end)*.5
		band.scale.y=HEIGHT*(end-a.x)
		if band.mesh.top_radius!=radius(end):band.mesh.top_radius=radius(end)
	stream.visible=valve>.02 and stage!=SCORED
	var surface=BASE+top*HEIGHT
	stream.position.y=(3.6+surface)*.5
	stream.scale=Vector3(valve,3.60-surface,valve)
	cap.visible=liquid>.001
	froth.visible=cap.visible
	cap.position.y=surface-foam*HEIGHT*.5
	cap.scale.y=maxf(.0001,foam*HEIGHT)
	cap.mesh.top_radius=radius(top)
	cap.mesh.bottom_radius=radius(liquid)
	froth.position.y=surface
	froth.scale=Vector3(radius(top),minf(.65,foam*14),radius(top))
	for i in fizz.size():
		var at=fposmod(i*.347+clock*(.12+i%4*.03),1)
		fizz[i].visible=at<liquid
		if at<liquid:
			var offset=radius(at)*1.004
			fizz[i].position=Vector3(cos(i*3.1+at*.31)*offset,BASE+HEIGHT*at,absf(sin(i*3.1+at*.31))*offset)
