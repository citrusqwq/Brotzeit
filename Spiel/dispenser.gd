extends Node3D
# A shared spindle holds the unlocked stock and a temporary reel for odd jobs.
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
var driven=false
var feeding=-1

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
	for id in g.CN.size():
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
		g.geo(roll,g.solid(strip,g.label[id]),null)
	sync()

func sync():
	driven=g.levels[4]>0
	stand.visible=not driven
	machine.visible=driven
	status.emission_enabled=g.labeling
	status.albedo_color=Color("71f9be" if g.labeling else "304549")
	var ids=[]
	for i in g.NEED.size():
		if g.supply.shipped>=g.NEED[i]:ids.append(i)
	if g.ticket.item>=4:ids.append(g.ticket.item)
	if stock==ids:return
	stock=ids
	var pitch=minf(.755,3.03/stock.size())
	for i in reels.size():
		var slot=stock.find(i)
		reels[i].visible=slot>=0
		reels[i].position.x=pitch*(slot-(stock.size()-1)*.5)
		reels[i].scale.x=pitch

func advance(dt):
	for id in reels.size():
		if feeds[id]<=0.:continue
		feeds[id]=maxf(0.,feeds[id]-dt)
		reels[id].rotation.x=-TURN*smoothstep(0.,.29,feeds[id])

	if feeding>=0:
		status.emission_energy_multiplier=1.+sin(PI*feeds[feeding]/.29)*3.
		if feeds[feeding]<=0.:feeding=-1

func take(id):
	feeds[id]=.29
	feeding=id

func source(id):
	return g.camera.unproject_position(to_global(reels[id].position+Vector3(0,.17,.43)))

func roll_at(point):
	var result=-1
	var closest=1.
	for id in stock:
		var dist=((point-source(id))/Vector2(27,36)).length_squared()
		if dist<closest:
			closest=dist
			result=id
	return result if result in g.ticket.labels else -1
