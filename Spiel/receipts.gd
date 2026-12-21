extends Node3D
# A spike on the sill. Only the latest bundle needs individual ticket colours.
const LIMIT=20
const KEEP=4*LIMIT
const STEP=.032
const LAND=.70
const ROOT=Vector3(-.69,.325,-4.57)
var g
var paper
var slips
var bundles=[]
var history=PackedByteArray()
var total=0
var pending=false
var landing=0.
var pile
var binding=0.
var packs=[]

func build(owner):
	g=owner
	position=ROOT
	g.ao(self,2.,1.95,Vector3.UP*.004,.77)
	g.cylinder(self,.565,.084,Vector3.UP*.047,g.mat("3d1c10"))
	g.cylinder(self,.54,.037,Vector3.UP*.105,g.gold)
	g.cylinder(self,.508,.049,Vector3.UP*.147,g.surface(g.image_part("walnut"),"99562f"))
	g.cylinder(self,.145,.055,Vector3.UP*.192,g.gold)
	g.cylinder(self,.03,1.31,Vector3.UP*.85,g.inox,"y",12)
	var pin=CylinderMesh.new()
	pin.bottom_radius=.031
	pin.top_radius=.001
	pin.height=.17
	g.geo(self,pin,g.inox,Vector3.UP*1.59)
	paper=sheet()
	pile=g.node(self,Vector3.UP*.225)
	slips=stack(pile)
	var string=g.mat("a55024")
	for i in 3:
		var b=g.node(self,Vector3(1.33,.012+i*.36,0))
		b.rotation.y=-.3+.21*sin(i*7.)
		b.scale=Vector3(.92,.56,.92)
		var pack=stack(b)
		pack.visible_instance_count=LIMIT
		packs.append(pack)
		g.box(b,Vector3(.067,.68,1.405),Vector3(-.21,.32,0),string)
		g.box(b,Vector3(1.13,.685,.055),Vector3(0,.32,.13),string)
		bundles.append(b)
	restore([],0,0)

func sheet():
	# Share the fine print and perforations across all tickets.
	var pic=Image.create(128,160,false,Image.FORMAT_RGBA8)
	pic.fill(Color.WHITE)
	var ink=Color("694d39")
	pic.fill_rect(Rect2i(9,10,49,9),ink)
	pic.fill_rect(Rect2i(81,9,37,11),Color("b5542d"))
	for j in 6:
		pic.fill_rect(Rect2i(10,32+j*12,32+j*13%42,3),ink)
		pic.fill_rect(Rect2i(94,32+j*12,22,3),ink)
	for j in 17:
		pic.fill_rect(Rect2i(9+j*6,110,4,2),ink)
		pic.fill_rect(Rect2i(12+j*6,123,1+j%4,19),ink)
	var m=g.surface(pic,"ffffff")
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	var data=g.mesh_data()
	for j in 9:
		for i in 7:
			var u=i/6.
			var v=j/8.
			var curl=.043*pow(u,5)*pow(v,5)+.028*pow(1.-u,5)*pow(1.-v,4)
			g.put(data,Vector3((u-.5)*1.1,curl,(v-.5)*1.38),Vector2(u,v))
			if i and j:g.join(data,(j-1)*7+i-1,7)
	return g.solid(data,m)

func stack(parent):
	var view=MultiMeshInstance3D.new()
	parent.add_child(view)
	view.multimesh=MultiMesh.new()
	var batch=view.multimesh
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=paper
	batch.instance_count=LIMIT
	return batch

func place(batch,i,offset,blue):
	var angle=offset+.18*sin(i*8.14)-.06*cos(i*2.7)
	batch.set_instance_transform(i,Transform3D(Basis(Vector3.UP,angle),Vector3.UP*(STEP*i)))
	var tint=Color("69c7ef") if blue else Color("ffedcb")
	batch.set_instance_color(i,tint.darkened(.13 if i%2 else .025))

func restore(data,count,blue):
	total=count
	history=PackedByteArray(data)
	var size=mini(total,KEEP)
	if history.size()!=size:
		# Older saves recorded totals but not the exact delivery sequence.
		history.resize(size)
		for i in size:history[i]=int(i>=size-blue)
	pending=false
	landing=0.
	binding=0.
	refresh()

func refresh():
	pile.transform=Transform3D(Basis.IDENTITY,Vector3.UP*.225)
	var visible_count=LIMIT if binding>0. else total%LIMIT
	slips.visible_instance_count=visible_count
	for i in visible_count:
		place(slips,i,-.47,history[history.size()-visible_count+i]!=0)
	var complete=mini(3,floori((total-visible_count)/float(LIMIT)))
	for i in bundles.size():
		bundles[i].visible=i<complete
		if i<complete:
			var start=history.size()-visible_count-(complete-i)*LIMIT
			for j in LIMIT:place(packs[i],j,0,history[start+j]!=0)

func file(blue):
	total+=1
	history.append(int(blue))
	if history.size()>KEEP:history=history.slice(1)
	pending=true

func target():
	return g.camera.unproject_position(ROOT+Vector3.UP*(.225+STEP*((total-1)%LIMIT)))

func advance(dt):
	if pending and (g.state not in [g.SEAL,g.MOVE] or (g.state==g.MOVE and g.phase>=LAND)):
		binding=.99 if total%LIMIT==0 else 0.
		refresh()
		pending=false
		landing=.16
		g.sfx.play("clip",1.14,-10,true)
	if landing>0.:
		landing=maxf(0.,landing-dt)
		pile.position.y=.225+.067*sin(PI*landing/.16)
	if binding>0.:
		binding=maxf(0.,binding-dt)
		var t=.99-binding
		if t>.30:
			var dst=bundles[mini(2,floori(total/float(LIMIT))-1)]
			var f=smoothstep(.50,.94,t)
			pile.position=(Vector3.UP*.225).lerp(dst.position,f)
			pile.position.y+=1.51*smoothstep(.30,.53,t)*(1.-smoothstep(.76,.99,t))
			pile.scale=Vector3.ONE.lerp(dst.scale,f)
			pile.rotation.y=(dst.rotation.y+.47)*f
		if binding==0.:refresh()
