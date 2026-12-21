extends Node3D
# A small preserving jar and a short FIFO shelf. Stored colours are palette
# indices, not particles. Only the most recent three full jars need textures.
const LOAF=120
const CAPACITY=10*LOAF
# Divide each loaf's volume over its actual chips, independent of blade count.
var unswept=0.
const SLOTS=3
const STAND=Vector3(5.75,.321,-4.61)
const TRANSFER=.86
var g
var filled=0
var loose=PackedByteArray()
var shelf=[]
var jars=[]
var dirty=false
var timer=0.
var changed=false
var glass
var meal
var pour
var shower=0.

func lathe(profile,uneven=false):
	var data=g.mesh_data()
	for j in profile.size():
		var p=profile[j]
		for i in 41:
			var a=TAU*i/40.
			var ridge=.023*sin(5*a+.6)+.012*sin(8*a) if p.y>1. and uneven else 0.
			g.put(data,Vector3(p.x*sin(a),p.y+ridge,p.x*cos(a)),Vector2(i/40.,p.y/1.6))
			if i and j:g.join(data,(j-1)*41+i-1,41,true)
	return g.solid(data,null)

func slot(i):
	return STAND+Vector3(1.32+(i-1)*1.13,0,.026)

func build(owner):
	g=owner
	glass=lathe([Vector2(.01,.032),Vector2(.55,.032),Vector2(.62,.085),Vector2(.64,.17),Vector2(.64,1.22),Vector2(.61,1.29),Vector2(.505,1.38),Vector2(.505,1.49),Vector2(.55,1.5),Vector2(.55,1.56),Vector2(.49,1.59),Vector2(.458,1.56),Vector2(.46,1.43)])
	meal=lathe([Vector2(.56,0),Vector2(.59,.06),Vector2(.59,1.065),Vector2(.38,1.118),Vector2(.001,1.16)],true)
	var transparent=ShaderMaterial.new()
	transparent.shader=preload("res://jar.gdshader")
	var enamel=g.mat("a13920",.31,.2)
	var brass=g.mat("f3bb64",.29,.44)
	for i in SLOTS+1:
		var root=g.node(self,STAND if not i else slot(i))
		var shadow=g.ao(root,2.48,2.35,Vector3.UP*.006,1.)
		var bottle=g.geo(root,glass,transparent.duplicate())
		bottle.material_override.set_shader_parameter("sealed",i>0)
		bottle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m=ShaderMaterial.new()
		m.shader=preload("res://meal.gdshader")
		var pic=Image.create(CAPACITY,1,false,Image.FORMAT_RGBA8)
		var tex=ImageTexture.create_from_image(pic)
		m.set_shader_parameter("flecks",tex)
		var food=g.geo(root,meal,m,Vector3.UP*.10)
		var cap=g.node(root,Vector3.UP*1.52)
		g.cylinder(cap,.571,.135,Vector3.ZERO,enamel)
		g.cylinder(cap,.577,.026,Vector3.UP*.048,brass)
		g.cylinder(cap,.453,.012,Vector3.UP*.071,brass)
		g.cylinder(cap,.422,.014,Vector3.UP*.078,enamel)
		jars.append({"root":root,"cap":cap,"food":food,"pic":pic,"tex":tex,"shadow":shadow,"glass":bottle.material_override})
	# A brief trickle at the mouth, with fixed rendering cost even for a big sweep.
	var stream=MultiMeshInstance3D.new()
	add_child(stream)
	pour=MultiMesh.new()
	pour.transform_format=MultiMesh.TRANSFORM_3D
	pour.use_colors=true
	var chip=PrismMesh.new()
	chip.material=g.mat("ffffff")
	chip.material.vertex_color_use_as_albedo=true
	pour.mesh=chip
	pour.instance_count=18
	stream.multimesh=pour
	restore({})

func fill_percent():
	return floori(100.0*loose.size()/CAPACITY)

func snapshot():
	return {"unswept":unswept,"filled":filled,"loose":loose,"shelf":shelf}

func restore(data):
	unswept=data.get("unswept",g.crumbs.chips_on_board*LOAF/250.)
	filled=data.get("filled",0)
	loose=data.get("loose",PackedByteArray())
	shelf=data.get("shelf",[])
	timer=0.
	shower=0.
	changed=false
	dirty=false
	pour.visible_instance_count=0
	var jar=jars[0]
	jar.glass.set_shader_parameter("sealed",false)
	jar.root.position=STAND
	jar.root.scale=Vector3.ONE
	jar.shadow.show()
	jar.cap.hide()
	paint(jar,loose)
	refresh_shelf()

func paint(jar,colors):
	jar.food.visible=not colors.is_empty()
	if colors.is_empty():return
	for i in colors.size():
		var c=g.matter[colors[i]].albedo_color
		jar.pic.set_pixel(i,0,c)
	jar.pic.fill_rect(Rect2i(colors.size()-1,0,CAPACITY-colors.size()+1,1),jar.pic.get_pixel(colors.size()-1,0))
	jar.tex.update(jar.pic)
	jar.food.material_override.set_shader_parameter("fill",float(colors.size())/CAPACITY)

func refresh_shelf():
	for i in SLOTS:
		var jar=jars[i+1]
		jar.root.position=slot(i+1)
		jar.root.visible=i<shelf.size()
		jar.root.scale=Vector3.ONE*.77
		if jar.root.visible:paint(jar,shelf[i])

func sweep(tint,chips,on_board):
	var before=roundi(unswept)
	unswept*=float(on_board-chips)/on_board
	collect(tint,before-roundi(unswept))

func collect(tint,n):
	while n>0:
		var add=mini(n,CAPACITY-loose.size())
		var batch=PackedByteArray()
		batch.resize(add)
		batch.fill(tint)
		loose.append_array(batch)
		n-=add
		dirty=true
		shower=.36
		if loose.size()==CAPACITY:
			filled+=1
			g.medals.track(18,filled)
			g.medals.track(19,filled)
			shelf.push_front(loose)
			if shelf.size()>SLOTS:shelf.pop_back()
			loose=PackedByteArray()
			changed=true

func advance(dt):
	var jar=jars[0]
	if not timer and dirty:
		dirty=false
		if changed:
			changed=false
			paint(jar,shelf.front())
			timer=TRANSFER
			jar.cap.show()
		else:paint(jar,loose)
	if timer>0.:
		var last=timer
		timer=maxf(0.,timer-dt)
		var t=TRANSFER-timer
		jar.cap.position.y=1.52+.37*(1.-smoothstep(.02,.21,t))
		if last>TRANSFER-.21 and timer<=TRANSFER-.21:
			jar.glass.set_shader_parameter("sealed",true)
			g.sfx.play("clip",.79,-13,true)
		var f=smoothstep(.29,.72,t)
		jar.shadow.visible=f==0.
		jar.root.position=STAND.lerp(slot(1),f)+Vector3.UP*.38*sin(f*PI)
		jar.root.scale=Vector3.ONE*lerpf(1.,.77,f)
		for i in SLOTS:
			jars[i+1].root.position=slot(i+1).lerp(slot(i+2),f)
			if i==SLOTS-1:jars[i+1].root.scale=Vector3.ONE*.77*(1.-f*.999)
		if timer==0.:
			jar.glass.set_shader_parameter("sealed",false)
			refresh_shelf()
			jar.root.position=STAND
			jar.root.scale=Vector3.ONE
			jar.shadow.show()
			jar.cap.hide()
			paint(jar,loose)
	if shower>0.:
		shower=maxf(0.,shower-dt)
		var colors=shelf.front() if (timer>0. or loose.is_empty()) else loose
		pour.visible_instance_count=0 if shower==0. or timer>0. else pour.instance_count
		for i in pour.visible_instance_count:
			var t=1.-shower/.36+i*.035
			var p=STAND+Vector3(.32*sin(17*i),2.04-1.6*t*t,.31*cos(41*i))
			pour.set_instance_transform(i,Transform3D(Basis(Vector3.RIGHT,t*9.).scaled(Vector3(.056,.05,.043)),p))
			pour.set_instance_color(i,g.matter[colors[i%colors.size()]].albedo_color)
