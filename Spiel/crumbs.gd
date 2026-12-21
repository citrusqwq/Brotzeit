extends MultiMeshInstance3D
# Once landed, crumbs share one draw and no longer take physics steps.
# Each board cell stores a colour and up to 15 units of crumb in a byte.
const WIDTH=120
const HEIGHT=64
const CELLS=WIDTH*HEIGHT
const STEP=.09
const OFFSET=Vector2(WIDTH,HEIGHT)*.5
const REACH=Vector2i(10,5)
var mass=PackedByteArray()
# Pile size is capped for drawing. Keep the actual number of gold flakes
# separately so compressing a pile or mixing colours cannot change its value.
var gold_counts={}
# Keep exact counts for merged chips even after their visible size saturates.
var extras={}
var chips_on_board=0
var slots=PackedInt32Array()
var occupied=PackedInt32Array()
var palette
var game

func build(owner):
	game=owner
	palette=game.matter
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material=game.mat("ffffff")
	material.vertex_color_use_as_albedo=true
	var chip=PrismMesh.new()
	chip.left_to_right=.36
	chip.material=material
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.mesh=chip
	multimesh.instance_count=CELLS
	mass.resize(CELLS)
	slots.resize(CELLS)
	clear()

func count():
	return occupied.size()

func clear():
	mass.fill(0)
	gold_counts.clear()
	extras.clear()
	chips_on_board=0
	occupied.clear()
	multimesh.visible_instance_count=0

func restore(data,saved_gold={},saved_extras={}):
	clear()
	if not data is PackedByteArray or data.size()!=CELLS:return
	for i in CELLS:
		if (data[i]&15)>0 and (data[i]>>4)<palette.size():
			var flakes=saved_gold.get(i,0) if data[i]>>4==game.GOLD_FLAKE else 0
			var chips=maxi(flakes,1+saved_extras.get(i,0))
			chips_on_board+=chips
			deposit(i,data[i],flakes,chips)

func cell(p):
	return Vector2i((p/STEP+OFFSET).floor())

func settle(pos,r,tint):
	var p=cell(Vector2(pos.x,pos.z)).clamp(Vector2i.ZERO,Vector2i(WIDTH-1,HEIGHT-1))
	var i=p.y*WIDTH+p.x
	if (mass[i]&15)==15:
		# A full pile spills into a lower neighbouring cell.
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var q=p+d
			if q.x<0 or q.x>=WIDTH or q.y<0 or q.y>=HEIGHT:continue
			var neighbour=q.y*WIDTH+q.x
			if (mass[neighbour]&15)<(mass[i]&15):i=neighbour
	chips_on_board+=1
	deposit(i,(tint<<4)|clampi(roundi(r*120),1,5),1 if tint==game.GOLD_FLAKE else 0)

func deposit(i,amount,flakes,chips=1):
	var weight=amount&15
	if chips>1 or mass[i]:extras[i]=extras.get(i,0)+chips-(0 if mass[i] else 1)
	if mass[i]:
		var old=mass[i]&15
		if old==15 and not flakes:return
		if old>=weight:amount=mass[i]
		weight=mini(15,weight+old)
	else:
		slots[i]=count()
		occupied.append(i)
		multimesh.visible_instance_count=count()
	if flakes:gold_counts[i]=gold_counts.get(i,0)+flakes
	if gold_counts.has(i):amount=game.GOLD_FLAKE<<4
	mass[i]=(amount&240)|weight
	draw_chip(i)

func draw_chip(i):
	# A stable offset and rotation break up the grid, also after loading.
	var h=hash(i)
	var x=(i%WIDTH+.5-OFFSET.x)*STEP+((h&255)-128)*.00024
	var z=(floori(float(i)/WIDTH)+.5-OFFSET.y)*STEP+(((h>>8)&255)-128)*.00024
	var r=(.007+.007*(mass[i]&15)**.8)*(.84+(h&31)*.009)
	var tint=mass[i]>>4
	var color=palette[tint].albedo_color
	if tint==game.GOLD_FLAKE:
		r*=1.45
		color=[Color(2.,1.26,.04),Color(1.7,.58,.008),Color(2.,1.75,.29)][h%3]
	var rot=Basis(Vector3.UP,(h>>16)*.013)*Basis(Vector3.RIGHT,(h&7)*.12)
	var shape=rot.scaled_local(Vector3(1.6,1.,1.05)*r)
	multimesh.set_instance_transform(slots[i],Transform3D(shape,Vector3(x,r*.6,z)))
	multimesh.set_instance_color(slots[i],color)

func remove(i):
	# Keep the visible instance range dense when the brush moves a chip.
	var slot=slots[i]
	var last=occupied[count()-1]
	occupied.resize(count()-1)
	mass[i]=0
	extras.erase(i)
	if last!=i:
		occupied[slot]=last
		slots[last]=slot
		draw_chip(last)
	multimesh.visible_instance_count=count()

func sweep(a,b):
	if not count():return
	var start=cell(a)
	var delta=cell(b)-start
	var steps=maxi(abs(delta.x),abs(delta.y))
	var collected=0
	var previous=start
	for j in range(1,steps+1):
		var next=start+Vector2i((Vector2(delta)*j/steps).round())
		collected+=push(previous,next-previous)
		previous=next
	if collected:game.collect_gold(collected)

func push(center,d):
	var collected=0
	# Visit the leading edge first so a crumb moves only once per step.
	var lo=(center-REACH).max(Vector2i.ZERO)
	var hi=(center+REACH).min(Vector2i(WIDTH-1,HEIGHT-1))
	for y in range(lo.y,hi.y+1):
		var z=lo.y+hi.y-y if d.y>0 else y
		for x in range(lo.x,hi.x+1):
			var u=lo.x+hi.x-x if d.x>0 else x
			var i=z*WIDTH+u
			if not mass[i]:continue
			var p=Vector2i(u,z)
			if (Vector2(p-center)*STEP/Vector2(.87,.41)).length_squared()>1.:continue
			var target=p+d
			var amount=mass[i]
			var flakes=gold_counts.get(i,0)
			var chips=1+extras.get(i,0)
			if flakes:gold_counts.erase(i)
			remove(i)
			if target.x>=0 and target.x<WIDTH and target.y>=0 and target.y<HEIGHT:
				deposit(target.y*WIDTH+target.x,amount,flakes,chips)
				continue
			game.jars.sweep(amount>>4,chips,chips_on_board)
			chips_on_board-=chips
			collected+=flakes
			if game.shavings.size()<32:
				var pos=(Vector2(p)+Vector2(.5,.5)-OFFSET)*STEP
				var v=Vector3(d.x,0,d.y).normalized()*1.28+Vector3.UP*.5
				game.flying_crumb(Vector3(pos.x,.02,pos.y),.023,amount>>4,Vector3.ZERO,v,true)
	return collected
