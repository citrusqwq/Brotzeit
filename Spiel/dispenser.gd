extends Node3D
# Only bread is stocked here. Odd jobs arrive with one loose label.
const RADIUS=.47
const TURN=TAU/5
const AXLE=Vector3(0,.70,-.09)
var g
var stand
var machine
var status
var stock=[]
var reels=[]
var feeds=[]
var paper=[]
var driven=false
var feeding=-1
var hovered=-1
var hover_time=0.
var pull_from=Vector2.ZERO
var unrolled=0.

func build(owner):
	g=owner
	position=Vector3(9.26,-.357,-2.36)
	rotation.y=-.37
	stand=g.node(self)
	machine=g.node(self)
	var oak=g.surface(g.image_part("maple"),"c48552",.35)
	var walnut=g.surface(g.image_part("walnut"),"c38966",.22)
	var enamel=g.mat("225051",.32,.16)
	var cream=g.mat("f3e4bf",.32,.12)
	var kraft=g.mat("e9cf9f",.75)
	var brass=g.mat("c98840",.32,.63)
	g.ao(self,5.55,2.4,Vector3(0,.004,.03),.93)
	g.timber(stand,1.72,.69,.16,.11,Vector3(0,.165,0),oak,.034)
	g.timber(stand,1.69,.035,.15,.02,Vector3(0,.26,.61),walnut,.011)
	g.box(stand,Vector3(3.24,.025,.014),Vector3(0,.208,.65),brass)
	g.timber(machine,1.79,.73,.207,.115,Vector3(0,.21,0),enamel)
	g.timber(machine,1.75,.71,.055,.09,Vector3(0,.227,0),cream,.016)
	g.box(machine,Vector3(2.94,.09,.028),Vector3(0,.115,.73),g.dark)
	g.box(machine,Vector3(2.94,.018,.08),Vector3(0,.075,.746),g.inox)
	status=g.mat("71f9be")
	status.emission=Color("69ffd4")
	g.cylinder(machine,.055,.027,Vector3(1.59,.123,.74),status,"z")
	for x in [-1,1]:
		var at=Vector3(x*1.6,.89,-.09)
		g.timber(stand,.078,.52,.78,.073,at,walnut,.035)
		g.timber(machine,.125,.6,.89,.1,at+Vector3.UP*.15,cream,.043)
		g.cylinder(self,.134,.109,AXLE+Vector3.RIGHT*x*1.73,brass,"x")
		g.cylinder(self,.058,.118,AXLE+Vector3.RIGHT*x*1.74,g.gold,"x")
		g.cylinder(machine,.083,.045,Vector3(x*1.6,.76,.53),enamel,"z")
	g.cylinder(self,.077,3.55,AXLE,brass,"x")
	g.cylinder(stand,.036,3.21,Vector3(0,.303,.544),g.gold,"x")
	g.cylinder(machine,.056,3.24,Vector3(0,.414,.59),g.inox,"x")
	for id in g.NEED.size():
		var roll=g.node(self,AXLE)
		reels.append(roll)
		feeds.append(0.)
		# Cream paper edge, coloured liner and a narrow cardboard hub.
		g.cylinder(roll,RADIUS,.94,Vector3.ZERO,kraft,"x",60)
		g.cylinder(roll,RADIUS+.003,.90,Vector3.ZERO,g.styles[id],"x",60)
		g.cylinder(roll,.15,.955,Vector3.ZERO,walnut,"x")
		g.cylinder(roll,.115,.96,Vector3.ZERO,brass,"x")
		var strip=g.mesh_data()
		for n in 5:
			var start=strip[0].size()
			for j in 17:
				var v=j/16.
				var a=n*TURN+.53+(.5-v)*1.01
				for u in 2:
					g.put(strip,Vector3((u-.5)*.84,sin(a)*.477,cos(a)*.477),Vector2(u,v))
				if j:g.join(strip,start+(j-1)*2,2)
		var printed=g.label[id].duplicate()
		printed.emission_enabled=true
		printed.emission_texture=printed.albedo_texture
		printed.emission=Color("ffd8a4")
		printed.emission_energy_multiplier=0.
		paper.append(printed)
		g.geo(roll,g.solid(strip,printed),null)
	sync()

func sync():
	if hovered>=0:
		paper[hovered].emission_energy_multiplier=0.
		hovered=-1
		hover_time=0.
	driven=g.levels[4]>0
	stand.visible=not driven
	machine.visible=driven
	status.emission_enabled=g.labeling
	status.albedo_color=Color("71f9be" if g.labeling else "304549")
	var ids=[]
	for i in g.NEED.size():
		if g.supply.shipped>=g.NEED[i]:ids.append(i)
	if stock==ids:return
	stock=ids
	var pitch=.755
	for i in reels.size():
		var slot=stock.find(i)
		reels[i].visible=slot>=0
		reels[i].position.x=pitch*(slot-(stock.size()-1)*.5)
		reels[i].scale.x=pitch

func advance(dt):
	var id_under_mouse=-1
	if not g.menu and not g.auto_label() and not g.peeling and not g.carrying and not g.brush.held:
		id_under_mouse=roll_at(g.cursor)
	if id_under_mouse<0:hover_time=0.
	hovered=id_under_mouse
	if hovered>=0:hover_time=minf(.12,hover_time+dt)
	if g.peeling and not g.ticket.special():
		unrolled=maxf(unrolled,smoothstep(0.,76.,g.cursor.distance_to(pull_from)))
	for id in stock:
		paper[id].emission_energy_multiplier=.43*smoothstep(0.,.1,hover_time) if id==hovered else 0.
		if feeds[id]<=0.:continue
		# The roll only feeds a short tab until the player pulls away.
		var stop=.22*(1.-unrolled) if g.peeling and id==g.picked_tag else 0.
		feeds[id]=maxf(stop,feeds[id]-dt)
		reels[id].rotation.x=-TURN*smoothstep(0.,.29,feeds[id])

	if feeding>=0:
		status.emission_energy_multiplier=1.+sin(PI*feeds[feeding]/.29)*3.
		if feeds[feeding]<=0.:feeding=-1

func take(id):
	pull_from=g.cursor
	unrolled=0.
	hovered=-1
	hover_time=0.
	feeds[id]=.29
	feeding=id

func source(id):
	return g.camera.unproject_position(to_global(reels[id].position+Vector3(0,.17,.43)))

func roll_at(point):
	if g.ticket.special():return -1
	# Intersect the camera ray with the shared paper cylinder. Its axial
	# coordinate picks the visible roll, including near the curved edges.
	var origin=to_local(g.camera.project_ray_origin(point))-AXLE
	var ray=global_basis.inverse()*g.camera.project_ray_normal(point)
	var yz=Vector2(origin.y,origin.z)
	var step=Vector2(ray.y,ray.z)
	var a=step.length_squared()
	if a<.00001:return -1
	var b=yz.dot(step)
	var discriminant=b*b-a*(yz.length_squared()-pow(RADIUS+.018,2))
	if discriminant<0.:return -1
	var x=origin.x-ray.x*(b+sqrt(discriminant))/a
	for id in stock:
		if absf(x-reels[id].position.x)<=reels[id].scale.x*.5:return id
	return -1
