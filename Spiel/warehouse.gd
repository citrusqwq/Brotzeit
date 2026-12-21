extends Node3D
# A separate camera at the packing station shares the game's bakery lighting.
var g
var cam
var rack=[]
var belts=[]
var parcels=[]
var load_id=-1
var timer=0.0
var rolls=[]
var conveyor
var kraft
var kraft_dark
var tape
var ink
var blue
var orange
var edge
var indicator
var case_count=-1
var progress_box
var truck
var wheels=[]

func block(parent,x,y,z,w,h,d,m):
	return g.box(parent,Vector3(w,h,d),Vector3(x,y,z),m)

func letters(parent,words,at,scale_px,paint,font):
	var title=Label3D.new()
	title.text=words
	title.position=at
	title.font=font
	title.font_size=64
	title.pixel_size=scale_px/64.0
	title.modulate=Color(paint)
	title.outline_size=0
	title.shaded=false
	title.double_sided=false
	parent.add_child(title)
	return title

func build(owner):
	g=owner
	position=Vector3(88,0,0)
	cam=Camera3D.new()
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=12.0
	cam.position=Vector3(7.25,10.4,25)
	cam.look_at(to_global(Vector3(3.1,3.38,0)))
	cam.current=true
	blue=g.mat("263f54",0.48,0.22)
	ink=g.mat("202734",0.66)
	orange=g.mat("e58837",0.49,0.1)
	edge=g.mat("788891",0.45,0.24)
	var cement=g.surface(g.image_part("slate"),"bac7cb",0.18)
	cement.uv1_scale=Vector3(2.4,2.4,1)
	var wall=g.mat("405366",0.9)
	block(self,0,-0.23,1,55,0.45,42,cement)
	block(self,0,5,-2.8,46,16,0.26,wall)
	for i in range(-14,28):
		block(self,i*0.68,6,-2.59,0.045,14,0.12,blue)
	for h in [0.19,7.56,9.12]:
		block(self,0,h,-2.4,35,0.17,0.24,ink)
	for x in [-6.25,6.1]:
		block(self,x,4,-2.37,0.26,10,0.28,blue)
		block(self,x,1.1,-2.16,0.27,2.2,0.15,orange)
		for j in 4:
			block(self,x,0.32+j*0.51,-2.07,0.35,0.18,0.014,ink).rotation.z=0.32
	for i in 12:
		block(self,-7.0+i*1.52,0.012,2.1,0.78,0.025,0.085,orange)
	block(self,0,0.01,6.64,30,0.02,0.095,orange)
	for x in [-3.1,3.1]:
		block(self,x,7.53,-1.62,5.25,0.12,0.55,ink)
		var led=g.mat("fff1c4")
		led.emission_enabled=true
		led.emission=Color("ffe7bb")
		led.emission_energy_multiplier=2.4
		block(self,x,7.45,-1.58,4.76,0.05,0.35,led)
		var lamp=OmniLight3D.new()
		lamp.position=Vector3(x,7.1,1.94)
		lamp.light_color=Color("ffd69e")
		lamp.light_energy=2.4
		lamp.omni_range=7.6
		add_child(lamp)
	var fiber=Image.create(320,192,false,Image.FORMAT_RGB8)
	var random=RandomNumberGenerator.new()
	random.seed=104
	for y in fiber.get_height():
		for x in fiber.get_width():
			var n=random.randf_range(0.82,1.0)+0.04*cos(0.56*x)
			fiber.set_pixel(x,y,Color(n,n,n))
	kraft=g.surface(fiber,"d9a061",0.27)
	kraft_dark=kraft.duplicate()
	kraft_dark.albedo_color=Color("bd814b")
	tape=g.mat("f3cf96",0.44)
	var plank=g.surface(g.image_part("maple"),"c79670")
	for x in [-5.59,5.59]:
		for z in [-1,0.94]:
			block(self,x,3.52,z,0.16,7.04,0.17,blue)
			block(self,x,0.26,z,0.26,0.52,0.28,orange)
			for j in 23:
				block(self,x,0.6+j*0.28,z+0.091,0.065,0.12,0.014,ink)
		for i in 4:
			block(self,x,1.27+1.6*i,0,0.09,0.09,2.42,edge).rotation.x=0.60 if i%2 else -0.60
	for row in 5:
		var y=0.44+row*1.6
		block(self,0,y,0,11.02,0.12,1.94,plank)
		block(self,0,y-0.09,0.95,11.25,0.22,0.10,orange)
		block(self,0,y-0.16,1.015,11.18,0.037,0.014,g.mat("a55019"))
		for col in 5:
			var x=(col-2)*2.17
			if row==4:continue
			block(self,x,y-0.076,1.022,0.73,0.164,0.014,ink)
			letters(self,"A%02d"%(row*5+col+1),Vector3(x,y-0.064,1.041),0.135,"fff5da",g.ui.mono)
			var carton=g.node(self,Vector3(x,y+0.067,random.randf_range(-0.15,0.1)))
			carton.rotation.y=random.randf_range(-0.045,0.045)
			build_case(carton,kraft if random.randf()>.3 else kraft_dark)
			rack.append(carton)
	conveyor=g.node(self,Vector3(0,0,1.48))
	# A physical loading belt and its guard rails.
	block(conveyor,-1.95,0.73,4.37,12.83,0.30,1.96,ink)
	for side in [-1,1]:
		block(conveyor,-1.95,0.74,4.37+side*1.0,12.91,0.37,0.105,blue)
		block(conveyor,-1.95,0.932,4.37+side*1.0,12.91,0.045,0.12,orange)
		for i in 5:block(conveyor,4.28-i*2.7,0.32,4.37+side*.87,0.2,0.65,0.2,edge)
	for i in 43:
		var roller=g.cylinder(conveyor,0.138,1.91,Vector3(-8.23+i*0.296,0.90,4.37),edge,"z",16)
		rolls.append(roller)
	block(conveyor,4.39,1.64,4.37,1.12,1.15,2.2,blue)
	block(conveyor,4.39,1.03,4.37,1.5,0.18,2.34,orange)
	block(conveyor,4.39,1.65,5.51,0.92,0.72,0.12,ink)
	for j in 4:block(conveyor,4.39,1.47+j*0.12,5.59,0.59,0.044,0.05,edge)
	indicator=g.mat("f6ae45")
	indicator.emission_enabled=true
	g.cylinder(conveyor,0.13,0.28,Vector3(4.44,2.37,4.8),indicator)
	g.cylinder(conveyor,0.16,0.09,Vector3(4.44,2.23,4.8),ink)
	block(conveyor,-0.8,0.74,5.47,3.74,0.31,0.07,ink)
	letters(conveyor,"B R O T Z E I T    /    0 1",Vector3(-0.8,0.75,5.513),0.168,"f5c485",g.ui.mono)
	build_open_case()
	update(0.0)

func stamp(carton,x,y,z):
	block(carton,x,y,z,.77,.39,.018,tape)
	block(carton,x,y-.14,z+.012,.73,.053,.008,orange)
	letters(carton,"Brotzeit",Vector3(x,y+.045,z+.018),.155,"532b1b",g.serif)

func sticker(parent,at,w,h,m):
	var face=QuadMesh.new()
	face.size=Vector2(w,h)
	return g.geo(parent,face,m,at)

func build_case(carton,m):
	g.timber(carton,0.98,0.79,1.22,0.056,Vector3(0,1.22,0),m,0.034)
	block(carton,0,1.224,0,0.24,0.009,1.56,tape)
	block(carton,0,1.041,0.793,0.24,0.35,0.014,tape)
	block(carton,0,0.091,0.793,0.24,0.18,0.014,tape)
	stamp(carton,-.45,.65,.8)
	# Small shipping label with a barcode and two handling marks.
	block(carton,0.53,0.36,0.795,0.57,0.30,0.012,tape)
	for j in 14:
		block(carton,0.30+0.035*j,0.39,0.804,0.011+0.006*(j%3),0.16,0.006,ink)
	for x in [0.54,0.71]:
		block(carton,x,0.92,0.795,0.032,0.19,0.014,ink)
		for s in [-1,1]:block(carton,x+0.028*s,0.986,0.795,0.032,0.094,0.014,ink).rotation.z=0.66*s
	block(carton,0.625,0.79,0.795,0.32,0.026,0.014,ink)

func build_open_case():
	progress_box=g.node(self)
	block(progress_box,0,0.4,0.77,1.94,0.8,0.055,kraft)
	block(progress_box,0,0.4,-0.77,1.94,0.8,0.055,kraft)
	for s in [-1,1]:
		block(progress_box,s*.95,.40,0,.05,.80,1.5,kraft_dark)
		block(progress_box,s*1.00,.96,0,.045,.36,1.47,kraft).rotation.z=-.34*s
	stamp(progress_box,0,.43,.814)
	for j in 5:
		var pack=g.node(progress_box,Vector3(-0.71+j*.36,0.65,0.1*cos(j)))
		g.timber(pack,0.162,0.54,0.48,0.11,Vector3(0,0.47+j%2*.046,0),kraft_dark,0.065)
		sticker(pack,Vector3(0,.29,.545),.30,.21,g.label[(j+1)%4])
		sticker(pack,Vector3(0,0.48+j%2*.046,0),.29,.21,g.label[(j+1)%4]).rotation.x=-PI*.5
		parcels.append(pack)

func load_belt(kind):
	for holder in belts:holder.queue_free()
	belts.clear()
	load_id=kind
	if kind<0:return
	# Build the same sealed loaf in isolation. Never re-shape the player's bread.
	var bakery=preload("res://bakery.gd").new()
	bakery.noise=g.noise
	bakery.skin_img=g.skin_img
	bakery.cache=g.cache
	bakery.slice_meshes=g.slice_meshes
	bakery.bag_meshes=g.bag_meshes
	bakery.bark=g.bark
	bakery.inside=g.inside
	bakery.styles=g.styles
	bakery.gold=g.gold
	bakery.plastic=g.plastic
	bakery.label=g.label
	bakery.prepare_shape(kind)
	var model=g.node(conveyor)
	var root=g.node(model,Vector3(-0.74,0,0))
	root.scale=Vector3.ONE*0.32
	bakery.part(0,bakery.length_mm,root)
	var wrapper=bakery.bag(root,kind)
	wrapper[1].show()
	bakery.make_sticker(wrapper[0],kind,Vector2.ZERO,kind)
	bakery.free()
	belts.append(model)
	for i in 4:
		var copy=model.duplicate()
		conveyor.add_child(copy)
		belts.append(copy)

func build_truck():
	truck=g.node(self,Vector3(0,0,2.95))
	var enamel=g.mat("fff1cf",.33,.16)
	var cab=g.mat("be4827",.34,.26)
	var glass=g.mat("204252",.17,.46)
	g.ao(truck,10.,3.7,Vector3(0,.026,0),.96)
	block(truck,0,.72,0,7.46,.46,2.08,ink)
	g.timber(truck,2.59,1.14,2.86,.13,Vector3(-1.07,3.8,0),enamel,.065)
	block(truck,-1.07,1.26,1.145,5.08,.38,.025,cab)
	block(truck,-1.07,1.53,1.145,5.08,.072,.025,orange)
	letters(truck,"Brotzeit",Vector3(-1.07,2.88,1.165),.88,"92371d",g.serif)
	letters(truck,"B A C K S T U B E",Vector3(-1.07,2.04,1.165),.25,"523420",g.ui.mono)
	g.timber(truck,1.04,1.105,2.31,.2,Vector3(2.69,3.27,0),cab,.12)
	g.timber(truck,1.08,1.14,.18,.19,Vector3(2.69,3.35,0),enamel,.05)
	block(truck,2.77,2.52,1.105,1.41,.99,.028,glass)
	block(truck,3.73,2.52,0,.024,.99,1.91,glass)
	block(truck,2.15,1.81,1.128,.28,.071,.06,ink)
	block(truck,3.59,2.38,1.21,.17,.48,.21,ink)
	block(truck,3.74,1.24,.82,.078,.28,.42,enamel)
	block(truck,3.68,.78,0,.36,.28,2.31,edge)
	for x in [-2.46,2.71]:
		var hub=g.node(truck,Vector3(x,.594,1.025))
		wheels.append(hub)
		g.cylinder(hub,.595,.39,Vector3.ZERO,ink,"z",32)
		g.cylinder(hub,.37,.09,Vector3(0,0,.2),edge,"z",24)
		g.cylinder(hub,.19,.12,Vector3(0,0,.232),blue,"z",16)
		for j in 6:
			var a=j*PI/3
			g.cylinder(hub,.041,.046,Vector3(.279*cos(a),.279*sin(a),.25),ink,"z",8)

func update(dt):
	var s=g.supply
	conveyor.visible=s.level>0
	var info=s.rack_info(g.pending_delivery())
	var filled=mini(20,floori(float(info.count)/info.per))
	if g.menu==g.VICTORY:
		if not truck:build_truck()
		filled=0
		var distance=15.*pow(clampf((g.intro_time-.48)/2.5,0.,1.),2)
		truck.visible=distance<15.
		truck.position.x=distance-.26
		for hub in wheels:hub.rotation.z=-distance/.595
	elif truck:truck.hide()
	if filled!=case_count:
		case_count=filled
		for i in rack.size():rack[i].visible=i<filled
	progress_box.visible=filled<20 and info.count%info.per!=0
	if progress_box.visible:
		progress_box.position=rack[filled].position
		for i in parcels.size():parcels[i].visible=i*info.per<(info.count%info.per)*5
	var job=s.active()
	var kind=-1 if job.is_empty() else job.item
	if kind!=load_id:load_belt(kind)
	indicator.emission=Color("50eda0") if kind>=0 else Color("da7123")
	if kind<0:return
	timer=fposmod(timer+dt*(0.62+0.12*s.level),1.0)
	for i in belts.size():
		var x=-7.55+(timer+i)*2.34
		belts[i].position=Vector3(x,1.05,4.35)
		belts[i].rotation.y=0.11
		belts[i].visible=x<3.96 and job.qty-job.done>=5-i
	for r in rolls:r.rotation.z=-timer*TAU
