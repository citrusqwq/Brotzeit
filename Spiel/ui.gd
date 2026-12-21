extends Control
var game
var head
var body
var logo
var small
var hitboxes=[]
const COUNTER_SLIP=Color("fff1d2")
const FREIGHT_SLIP=Color("bde6f8")
const PAPER=Color("fff6df")
const GREEN=Color("1b2939")
const INK=Color("111e2c")
const HONEY=Color("ffb446")
const MUTED=Color("a8bac3")
const LIGHT=Color("efe6d4")
const ORANGE=Color("ff9c40")
const SHADOW=Color("070d1677")
const LOW=Color("344454")
const PANEL=Color("192836")
var trays=[]
var blades=[]
var boards=[]
var mono
var topfade
var botfade
var title_fade
func fade(height,flip):
	var gradient=GradientTexture2D.new()
	gradient.gradient=Gradient.new()
	gradient.gradient.offsets=PackedFloat32Array([0.0,0.34,1.0])
	gradient.gradient.colors=PackedColorArray([Color("081321fa"),Color("081321cd"),Color("08132100")])
	gradient.width=2;gradient.height=height
	gradient.fill_from=Vector2(0,1 if flip else 0)
	gradient.fill_to=Vector2(0,0 if flip else 1)
	return gradient
func _ready():
	title_fade=fade(1440,false)
	title_fade.fill_to=Vector2(1,0)
	title_fade.gradient.offsets=PackedFloat32Array([0.,.24,.58,1.])
	title_fade.gradient.colors=PackedColorArray([Color("081524ff"),Color("081524ed"),Color("08152422"),Color("08152400")])
	topfade=fade(200,false)
	botfade=fade(234,true)
	use_fonts()
	small=game.makefont(["Helvetica Neue","Arial"],true)
	logo=game.serif
	mono=game.makefont(["Menlo","Courier New"],true)
	for i in game.CN.size():trays.append(ImageTexture.create_from_image(game.image_part("tray%d"%i)))
	for i in game.TOOLS.size():blades.append(ImageTexture.create_from_image(game.image_part("tool%d"%i)))
	for i in game.BOARDS.size():boards.append(ImageTexture.create_from_image(game.image_part("board%d"%i)))
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func use_fonts():
	var latin=["Helvetica Neue","Arial","DejaVu Sans"]
	head=game.makefont(latin if game.german else ["Hiragino Sans GB","STHeiti","Arial"],true)
	body=game.makefont(latin) if game.german else game.font

func localize(s):
	return game.localize(s)

func fitted(s,f,sz,limit):
	if limit<=0:return sz
	var w=f.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if w<=limit:return sz
	return maxi(11,floori(sz*limit/w))

func text(s,x,y,sz=18,c=INK,f=null,limit=0):
	if f==null:f=body
	sz=fitted(s,f,sz,limit)
	draw_string(f,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
func middle(s,x,y,sz=18,c=INK,f=null,limit=0):
	if f==null:f=body
	sz=fitted(s,f,sz,limit)
	text(s,x-f.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x/2,y,sz,c,f)
func pill(r,c=GREEN,radius=16,sh=false):
	var b=StyleBoxFlat.new()
	b.set_corner_radius_all(radius)
	b.bg_color=c
	b.corner_detail=10
	if sh:
		b.shadow_size=7
		b.shadow_offset=Vector2(1,4)
		b.shadow_color=SHADOW
	draw_style_box(b,r)
func tap(r,key,arg=0):
	hitboxes.append([r,key,arg])
	return r.has_point(game.cursor)
func line(a,b,c,thick=2):
	draw_line(a,b,c,thick,true)
func ring(p,r,c,w=2):
	draw_arc(p,r,0,TAU,36,c,w,true)

func ear(at,k,color):
	draw_set_transform(at,-0.41,Vector2(k,k))
	line(Vector2(0,-14),Vector2(0,16),color,2.1)
	for i in 3:
		for side in [-1,1]:
			var q=Vector2(0,8-i*7)
			draw_colored_polygon(PackedVector2Array([q,q+Vector2(-6*side,-3),q+Vector2(-9*side,-10),q+Vector2(-3*side,-7)]),color)
	draw_colored_polygon(PackedVector2Array([Vector2(0,-10),Vector2(-3,-16),Vector2(0,-22),Vector2(3,-16)]),color)
	draw_set_transform(Vector2.ZERO,0)

func shop_icon(id,p,c):
	draw_set_transform(p,0)
	match id:
		0:
			draw_set_transform(p,0.64)
			draw_colored_polygon(PackedVector2Array([Vector2(-7,-21),Vector2(4,-16),Vector2(4,5),Vector2(-7,5)]),c)
			for i in 5:line(Vector2(4,-13+4*i),Vector2(6,-14+4*i),c)
			pill(Rect2(-5,7,8,15),c,3)
		1:
			draw_polyline(PackedVector2Array([Vector2(-12,18),Vector2(-16,-1),Vector2(-7,-10),Vector2(8,-10),Vector2(16,-1),Vector2(12,18),Vector2(-12,18)]),c,2.4,true)
			line(Vector2(-6,-11),Vector2(-12,-19),c)
			line(Vector2(6,-11),Vector2(12,-19),c)
			line(Vector2(-8,-14),Vector2(8,-14),c,3)
			ear(p+Vector2(0,5),0.50,c)
		2:
			ring(Vector2(-2,0),14,c,2.4)
			draw_circle(Vector2(-2,0),4,c)
			for i in 8:
				var p1=Vector2.from_angle(PI*i/4)
				line(p1*14+Vector2(-2,0),p1*17+Vector2(-2,0),c,2.5)
			line(Vector2(-18,20),Vector2(18,20),c,2)
		3:
			draw_rect(Rect2(-12,-18,24,20),c,false,2.4,true)
			line(Vector2(-6,-11),Vector2(6,-11),c)
			pill(Rect2(-21,7,42,12),c,6)
			for i in 3:draw_circle(Vector2(-13+13*i,13),3,GREEN)
	draw_set_transform(Vector2.ZERO,0)
func audio_icon(p,c):
	var points=PackedVector2Array()
	for k in [Vector2(-12,-4),Vector2(-7,-4),Vector2(1,-11),Vector2(1,11),Vector2(-7,4),Vector2(-12,4)]:points.append(p+k)
	draw_colored_polygon(points,c)
	if game.sfx.muted:
		line(p+Vector2(5,-4),p+Vector2(13,4),c)
		line(p+Vector2(5,4),p+Vector2(13,-4),c)
	else:
		for i in [8,13]:draw_arc(p,i,-0.75,0.75,16,c,2,true)

func button(r,label,key,arg=0,style=0,sz=18):
	var hot=tap(r,key,arg)
	var bg=[LOW,ORANGE,Color("713734"),Color("28625c"),Color("233442")][style]
	pill(r,bg.lightened(0.13) if hot else bg,9)
	middle(label,r.get_center().x,r.get_center().y+sz*0.35,sz,INK if style==1 else PAPER,head,r.size.x-18)

const BAG_BUTTON=Rect2(44,635,142,64)
const LOOSE_TAG=Rect2(1192,359,200,140)

func tag_at(at):
	if game.auto_label():return -1
	if game.ticket.special():
		return game.ticket.item if LOOSE_TAG.has_point(at) else -1
	return game.dispenser.roll_at(at)

func tearing(g):
	return g.state==g.MOVE and g.ticket.complete()

func subtitle(g,i):
	if not g.german:return localize(g.CN[i])
	return ["Runder Laib","Dinkel","Mit Kernen","Roggen","Eingelegt","Härtegrad HB","Nicht essbar","Schicht für Schicht","Mit Puderzucker"][i]

func receipt(g):
	# A narrow torn strip stays at the outlet while the printed sheet falls.
	if tearing(g):
		for i in 46:
			var x=33+5.52*i
			var h=40.0+(i*7%5)*0.68
			draw_colored_polygon(PackedVector2Array([Vector2(x,32),Vector2(x+2.76,h),Vector2(x+5.52,32)]),FREIGHT_SLIP if g.ticket.wholesale else COUNTER_SLIP)
	if g.ticket.number:receipt_sheet(g)
	draw_set_transform(Vector2.ZERO,0)
	# Opaque housing masks the feed path above the slot during printing.
	draw_rect(Rect2(23,-2,273,21),Color("1c2a39"))
	line(Vector2(27,6),Vector2(291,6),Color("0c151d"),2.0)
	pill(Rect2(19,12,281,26),Color("314152"),6,true)
	pill(Rect2(27,22,265,11),Color("0c151d"),4)
	line(Vector2(32,34),Vector2(289,34),Color("bd894a"),2)
	for x in [32,287]:draw_circle(Vector2(x,18),2.5,Color("daac6b"))

func torn_edge(paper,rip):
	# The torn edge sits just under the metal lip until each fiber releases.
	var edge=PackedVector2Array()
	for i in 93:
		var u=i/92.0
		var fiber=1.6*sin(i*8.15)+0.87*sin(i*51.7)+0.67*cos(i*4.6)
		edge.append(Vector2(1+254*u,9.3+6.6*u+fiber))
	var shape=edge.duplicate()
	shape.append(Vector2(255,20))
	shape.append(Vector2(1,20))
	draw_colored_polygon(shape,paper)
	draw_polyline(edge,Color("fffff1"),1.4,true)
	# A crease tracks the point where the paper is still caught.
	if rip>0 and rip<1:
		var x=1+254*rip
		var y=9.3+6.6*rip
		draw_colored_polygon(PackedVector2Array([Vector2(x,y),Vector2(maxf(2,x-36),y),Vector2(maxf(2,x-19),y+12)]),Color("9d6d3839"))
		line(Vector2(x,y),Vector2(maxf(2,x-19),y+12),Color("fffefa"),1.3)

func receipt_sheet(g):
	var order=g.ticket
	var ink=Color("123653") if order.wholesale else Color("432f22")
	var faint=Color("496b82") if order.wholesale else Color("806a54")
	var ok=Color("167158")
	var fail=Color("b53627")
	var paper=FREIGHT_SLIP if order.wholesale else COUNTER_SLIP
	var accent=Color("145984") if order.wholesale else Color("994521")
	var slide=smoothstep(0,0.44,g.receipt_age)
	var base=Transform2D(-0.026,Vector2(32,24.0-344*(1-slide)))
	var pose=base
	var rip=0.0
	if tearing(g):
		rip=smoothstep(0.025,g.TEAR_END,g.phase)
		var flight=clampf((g.phase-g.TEAR_END)/(g.receipts.LAND-g.TEAR_END),0.0,1.0)
		if flight>=1.0:return
		# Pivot at the advancing tear, then release the whole receipt into a fall.
		var hinge=Vector2(254*rip,9+6.6*rip)
		var angle=-0.026-0.18*rip*rip-0.16*sin(PI*flight)+0.32*flight
		var tug=3.0*smoothstep(0.0,0.047,g.phase)
		var travel=Vector2(66*flight,tug+130*flight+870*flight*flight)
		pose=Transform2D(angle,base*hinge-hinge.rotated(angle)+travel)
		if not order.wholesale and flight>0.:
			var f=smoothstep(0.,1.,flight)
			var center=Vector2(128,160)
			var start=Transform2D(-.206,base*hinge-hinge.rotated(-.206)+Vector2(0,tug))
			var at=(start*center).lerp(g.receipts.target(),f)+Vector2.UP*(96*sin(PI*flight))
			pose=Transform2D(lerpf(-.206,-.065,f)-.13*sin(PI*flight),Vector2.ONE.lerp(Vector2(.38,.17),f),0.,at)
			pose.origin-=pose.basis_xform(center)
	draw_set_transform_matrix(pose)
	if tearing(g):
		pill(Rect2(1,19,254,296),paper,1,true)
		torn_edge(paper,rip)
	else:
		pill(Rect2(1,0,254,315),paper,1,true)
	for j in 23:
		var x=1+j*11.04
		draw_colored_polygon(PackedVector2Array([Vector2(x,314),Vector2(x+5.52,320),Vector2(x+11.04,314)]),paper)
	for i in 15:
		line(Vector2(3,18+i*19),Vector2(253,18+i*19),Color("af6f3010"),0.7)
	if order.wholesale:
		pill(Rect2(12,21,153,33),accent,5)
		var client=localize(g.supply.customer(order.qty))
		middle(client+" · "+localize("%d 袋")%order.qty,88,43,16,Color.WHITE,head,144)
	else:
		text("Brotzeit",14,47,22,ink,logo)
		pill(Rect2(110,24,54,27),accent,5)
		middle(localize("前台"),137,43,15,Color.WHITE,head,49)
	text("#%04d"%order.number,173,46,18,ink,mono)
	for dy in [61,167,229]:
		draw_dashed_line(Vector2(16,dy),Vector2(239,dy),Color(faint,.65),1.4,5.0)
	text(g.DE[order.item],16,94,23 if order.item==2 else 26,ink,logo)
	text(subtitle(g,order.item),17,121,17,ink,head,137)
	if order.patience>0:
		var tint=fail if order.patience<=20 else accent
		clock_icon(Vector2(168,114),8,tint)
		middle(clock_text(order.patience),211,121,18,tint,mono)
	text(localize("切片厚度"),17,152,16,faint,head)
	if order.qty>1:
		text("%d mm"%order.width,92,153,20,accent,mono)
		var part=order.lines[order.row]
		middle(localize("×%d 袋")%part.qty,201,153,16,ink,head,87)
	else:text("%2d mm"%order.width,140,153,25,accent,mono)
	for i in 4:
		var x=41+i*58
		var point=Vector2(x,189)
		var check=order.marks.size()==4 and g.stamped>=g.MARK_AT[i]
		var c=ok if check and order.marks[i] else (fail if check else faint)
		var grow=2.8*(1.0-smoothstep(0.0,0.12,g.stamped-g.MARK_AT[i])) if check else 0.0
		ring(point,10.5+grow,c,2.0 if check else 1.15)
		if check:
			if order.marks[i]:
				line(point+Vector2(-6,0),point+Vector2(-1,5),c,3)
				line(point+Vector2(-1,5),point+Vector2(8,-6),c,3)
			else:
				for side in [-1,1]:line(point+Vector2(-5,5*side),point+Vector2(5,-5*side),c,2.8)
		middle([localize("品种"),localize("厚度"),localize("标签"),localize("落点")][i],x,218,15,c,head,53)
	if order.marks.size()==4 and g.stamped>=g.STAMP_AT:
		var grade=order.marks.count(true)
		var c=ok if grade==4 else fail
		var scale_factor=1.0+0.29*(1.0-smoothstep(g.STAMP_AT,g.STAMP_AT+0.15,g.stamped))
		text("%d / 4"%grade,19,262,18,c,mono)
		text(g.euros(order.net(order.payout*(2 if order.mirrored else 1))),15,290,21,ink,mono,73)
		draw_set_transform_matrix(pose*Transform2D(-0.11,Vector2.ONE*scale_factor,0.0,Vector2(165,268)))
		draw_rect(Rect2(-73,-24,146,48),c,false,3,true)
		draw_rect(Rect2(-68,-19,136,38),c,false,1,true)
		middle(localize(order.caption),0,8,22,c,head,127)
	elif order.qty>1:
		for i in order.lines.size():
			var part=order.lines[i]
			var trio=order.lines.size()==3
			var y=251+i*26 if trio else 261+i*33
			var chosen=order.row==i
			var color=ink if chosen else faint
			if chosen:pill(Rect2(10,y-(17 if trio else 21),234,22 if trio else 29),Color("87c5e8") if order.wholesale else Color("ebcc95"),3)
			text(localize(g.CN[part.item]),16,y,15,color,head,122)
			text("%dmm"%part.width,144,y,14,color,mono)
			var progress="%d/%d"%[part.done,part.qty]
			if part.auto:progress=localize("入线")
			middle(progress,215,y,14,ok if part.auto or part.done==part.qty else color,head,55)
		if order.lines.size()==1:
			middle(localize("本单共 %d 袋")%order.qty,127,295,15,faint,head)
	else:
		var x=21
		for i in 69:
			var width=1+((order.number*5+i*7+i*i*3)%11)%4
			if x+width>235:break
			draw_rect(Rect2(x,247,width,29),ink)
			x+=width+(2 if i%4==0 else 1)
		middle("B O N   %05d   ·   0%d"%[order.number,order.item+1],127,298,13,ink,mono)

func tray_rect(i,count,open_amount=1.0):
	var size=193
	return Rect2(720-count*size*0.5+i*size+4,907-165*open_amount,size-8,143)

func bread_drawer(g):
	if not g.can_choose():return
	var n=g.ticket.bread_count()
	var f=smoothstep(0.0,1.0,g.drawer_amount)
	var y=907-165*f
	var grip=Rect2(629,y-67,182,51)
	var hot=tap(grip,"drawer")
	if f>0.0:
		pill(Rect2(711-n*96.5,y-12,18+n*193,182),Color("101d2bf8"),16,true)
		for i in n:
			var r=tray_rect(i,n,f)
			var hover=f>0.82 and tap(r,"bread",i)
			pill(r,Color("4b4033") if hover else Color("27394a"),10)
			if hover:
				pill(Rect2(r.position.x+20,y+140,r.size.x-40,3),ORANGE,2)
			var p=r.get_center()
			draw_texture_rect(trays[i],Rect2(p.x-81,y-3-(5 if hover else 0),162,92),false)
			middle(g.DE[i],p.x,y+107,18 if i!=2 else 16,HONEY if hover else PAPER,logo)
			middle(subtitle(g,i),p.x,y+130,15,LIGHT)
	pill(grip,HONEY if hot else (ORANGE if g.state==g.ORDER else PANEL),11,true)
	var col=INK if hot or g.state==g.ORDER else PAPER
	middle(localize("选面包") if g.state==g.ORDER else localize("换面包"),704,grip.position.y+33,20,col,head,124)
	var center=Vector2(774,grip.get_center().y)
	var dir=1 if g.drawer_open else -1
	line(center+Vector2(-7,-3*dir),center+Vector2(0,4*dir),col,2.5)
	line(center+Vector2(7,-3*dir),center+Vector2(0,4*dir),col,2.5)


func cross(at,c):
	for i in [1,-1]:line(at+Vector2(-7,i*7),at+Vector2(7,-i*7),c,2.4)

func clock_icon(p,r,tint):
	ring(p,r,tint,r*.225)
	line(p,p+Vector2(0,-.625)*r,tint,r*.225)
	line(p,p+Vector2(.5,.25)*r,tint,r*.225)

func elapsed_text(seconds):
	var total=floori(seconds+.000001)
	return "%02d:%02d:%02d"%[floori(total/3600.0),floori(total/60.0)%60,total%60]

func clock_text(seconds):
	var value=ceili(seconds)
	return "%02d:%02d"%[floori(value/60.0),value%60]

func dispatch(g):
	var t=g.ticket
	var s=g.supply
	if g.state==g.IDLE:
		pill(Rect2(41,52,244,95),INK,10,true)
		text(localize("下一张小票"),58,86,19,PAPER,head)
		text(localize("约  %d 秒")%maxi(1,g.inbox.next_in(s)),58,126,25,HONEY,head)
		return
	if g.state==g.MOVE or g.receipt_age<.44:return
	var y=363
	var packing=g.state==g.BAG and g.inbox.pending.size()>=2
	if t.wholesale and s.level>0:
		button(Rect2(41,y,254,44),localize("生产线  ·  按样袋连做") if s.automatic else localize("工作台  ·  逐袋制作"),"mode",0,3 if s.automatic else 0,17)
		y+=53
	for i in g.inbox.pending.size():
		var other=g.inbox.pending[i]
		var eta=clock_text(other.patience) if other.patience>0 else (localize("已开工") if other.packed() else localize("保留"))
		var paper=FREIGHT_SLIP if other.wholesale else COUNTER_SLIP
		var tint=Color("ae3628") if other.patience>0 and other.patience<20 else INK
		if packing:
			var x=41+i*87
			pill(Rect2(x,y,80,54),paper,7,true)
			middle((localize("供货") if other.wholesale else localize("前台"))+" %d"%other.qty,x+40,y+21,15,INK,head,74)
			middle(eta,x+40,y+43,15,tint,mono,74)
			continue
		var active=g.can_swap()
		var r=Rect2(41,y,254,46)
		var hot=active and tap(r,"swap",i)
		pill(r,paper.darkened(.10 if hot else (0.0 if active else .17)),7,true)
		text(localize("供货") if other.wholesale else localize("前台"),51,y+29,16,INK,head,48)
		text(localize("%d 袋")%other.qty,105,y+29,16,INK,head,58)
		middle(eta,207,y+29,16,tint,head,82)
		if active and i==0:
			pill(Rect2(254,y+10,27,26),INK,5)
			middle("Q",267,y+29,15,PAPER,mono)
		y+=52

func order_counts(s,x,y,width):
	var rows=2 if s.bulk_intro else 1
	for i in rows:
		var baseline=y+6+(i*26-13 if rows==2 else 0)
		text(localize("前台") if i==0 else localize("供货"),x,baseline,16,MUTED,head,51)
		var amount=localize("%d 单")%(s.retail_orders if i==0 else s.batches)
		var size=fitted(amount,head,18,width-54)
		text(amount,x+width-head.get_string_size(amount,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x,baseline,size,HONEY,head)

func header(g):
	draw_texture_rect(topfade,Rect2(0,0,1440,208),false)
	receipt(g)
	dispatch(g)
	if g.group:
		var n=g.pieces.size()
		var done=g.cutn if g.state in [g.CUT,g.ENTER] else n
		middle(localize("%02d   /   %02d   片")%[done,n],720,53,21,PAPER,head)
		for i in n:
			var step=240.0/n
			pill(Rect2(600+i*step,72,step-4,7),HONEY if i<done else Color("ffffff4a"),3)
			if g.progress>0.02 and i>=done and i<done+g.blade_count():pill(Rect2(600+i*step,72,(step-4)*g.progress,7),PAPER,2)
		if g.ticket.needs_choice():
			text(g.DE[g.type_id],323,62,21,PAPER,logo)
	if g.supply.bulk_intro:
		var depot_area=Rect2(858,32,136,55)
		var selected=tap(depot_area,"menu",g.WAREHOUSE)
		pill(depot_area,Color("3b5366") if selected else Color("203447e6"),11)
		crate_icon(Vector2(883,60),HONEY)
		text(localize("仓库"),902,66,19,PAPER,head,50)
		pill(Rect2(956,46,26,27),Color("ffffff19"),5)
		middle("W",969,65,15,PAPER,small)
		if g.supply.ready.size() and g.supply.ready.front().id!=g.loading_id():
			draw_circle(Vector2(991,34),9,INK)
			draw_circle(Vector2(991,34),6,HONEY)
	order_counts(g.supply,1004,59,114)
	if g.notice_age>0:
		pill(Rect2(854,96,330,42),Color("18594efa"),8)
		middle(g.batch_notice,1019,123,17,PAPER,head,312)
	line(Vector2(1127,42),Vector2(1127,79),Color("ffffff56"),1)
	var cash=g.euros(g.money)
	middle(localize("设备金"),1210,44,15,MUTED,head)
	middle(cash,1210,75,27 if cash.length()<9 else 23,HONEY,small)
	if g.gold_time>0:
		var alpha=smoothstep(0.,.32,g.gold_time)
		pill(Rect2(1133,87,154,33),Color(Color("453321"),alpha),12)
		middle(localize("金屑  +")+g.euros(g.gold_gain),1210,110,17,Color(HONEY,alpha),head,142)
	elif g.state==g.SEAL and g.stamped>=g.STAMP_AT:
		var a=1.0-smoothstep(g.seal_time()-.15,g.seal_time(),g.stamped)
		var label=localize("本单  ")+g.euros(g.ticket.net(g.ticket.payout))
		if g.ticket.qty>1:
			label=localize("本袋  ")+g.euros(g.ticket.net(g.ticket.payout))
			if g.ticket.mirrored:label="2 × "+g.euros(g.ticket.net(g.ticket.payout))
			if g.ticket.rejected:label=localize("这袋重做")
			elif g.ticket.complete():label=(localize("待发货  ") if g.ticket.wholesale else localize("整单  "))+g.euros(g.ticket.value)
		middle(label,1210,104,19,Color(PAPER,a),head)
		if g.ticket.mirrored or g.holiday_bonus(g.ticket.item):
			var y=194-14*smoothstep(g.STAMP_AT,.95,g.stamped)
			pill(Rect2(612,y-32,216,48),Color("153646"),24,true)
			middle(localize("魔镜" if g.ticket.mirrored else "圣诞甜点")+"  ×2",720,y,22,HONEY,head,194)
	audio_icon(Vector2(1321,61),HONEY if tap(Rect2(1296,34,52,55),"sound") else PAPER)
	var c=HONEY if tap(Rect2(1354,34,50,54),"menu",1) else PAPER
	for x in [1372,1383]:pill(Rect2(x,50,5,21),c,2)

func motion_track(g):
	# A single, quiet stroke gauge. The slice count is shown in the header.
	var cutting=g.state==g.CUT and not g.auto_cut() and not g.chainsaw() and not g.katana() and (g.carrying or g.progress>0)
	var bagging=g.state==g.BAG and g.bag_ready and not g.robot
	if not cutting and not bagging:return
	var value=g.progress if cutting else g.drawn
	var x=588.0
	var w=264.0
	pill(Rect2(x,819,w,5),Color("ffffff4c"),3)
	if value>0.01:pill(Rect2(x,819,w*value,5),ORANGE,3)
	if cutting:
		var pos=x+10+(g.drag_z+0.5)*(w-20)
		pill(Rect2(pos-10,816,20,11),PAPER,5)
	else:
		for i in 2:
			var end=Vector2(x+w+13+9*i,821)
			line(end-Vector2(5,6),end,HONEY)
			line(end-Vector2(5,-6),end,HONEY)

func footer(g):
	draw_texture_rect(botfade,Rect2(0,696,1440,204),false)
	var toolname=localize("自动切片机  Lv.%d")%g.levels[2] if g.motor else localize(g.TOOLS[g.tool])
	if g.full_rack():toolname=localize("排刀切片机  Lv.4")
	elif g.twin_motor():toolname=localize("双刀切片机  Lv.3")
	text(toolname,48,787,22,PAPER,head,177)
	if g.levels[2] and g.state in [g.ORDER,g.CUT,g.ENTER]:
		button(Rect2(46,702,178,42),localize("换回手切    R") if g.motor else localize("换切片机    R"),"toggle",2,4,17)
	if g.state in [g.ORDER,g.ENTER,g.CUT] and not g.auto_cut():
		if g.state==g.CUT and g.motor:
			button(Rect2(231,750,78,44),localize("启动"),"start",0,1,18)
		if g.auto_width():
			text(localize("自动  ·  %d mm")%g.thickness,48,834,22,HONEY,head)
		else:
			button(Rect2(46,806,52,48),"−","width",-1,0,25)
			middle("%d mm"%g.thickness,161,838,24,PAPER,small)
			button(Rect2(222,806,52,48),"+","width",1,0,25)
	else:text("%d mm"%g.thickness,48,834,22,HONEY,small)
	if g.needs_bag():
		var hot=BAG_BUTTON.has_point(g.cursor)
		pill(BAG_BUTTON,HONEY if hot else ORANGE,12,true)
		shop_icon(1,BAG_BUTTON.position+Vector2(35,32),INK)
		middle(localize("备袋"),BAG_BUTTON.end.x-47,BAG_BUTTON.position.y+40,22,INK,head)
	motion_track(g)
	bread_drawer(g)
	var affordable=g.can_afford_gear() or (g.inbox.cost()>0 and g.money>=g.inbox.cost())
	for i in g.levels.size():
		if g.price(i)>0 and g.price(i)<=g.money:affordable=true
	if g.can_rest():
		var rest=Rect2(1178,713,216,54)
		var hover=tap(rest,"menu",g.PUB)
		pill(rest,Color("34676b") if hover else PANEL,10,true)
		var at=Vector2(1220,740)
		pill(Rect2(at+Vector2(-13,-12),Vector2(23,27)),HONEY,4)
		draw_arc(at+Vector2(10,1),8,-PI*.5,PI*.5,14,HONEY,3,true)
		for j in 3:draw_circle(at+Vector2(-9+j*8,-10),6,PAPER)
		text(localize("休息室"),1250,747,20,PAPER,head)
		middle("H",1358,747,17,MUTED,mono)
	var hot=tap(Rect2(1178,784,216,70),"menu",2)
	pill(Rect2(1178,784,216,70),HONEY if hot else ORANGE,12,true)
	shop_icon(2,Vector2(1221,819),INK)
	text(localize("工坊"),1240 if g.german else 1253,828,24,INK,head,75)
	pill(Rect2(1320,804,56,30),Color("30271830"),6)
	middle("TAB",1348,825,15,INK,small)
	if affordable:
		draw_circle(Vector2(1388,791),9,INK)
		draw_circle(Vector2(1388,791),5,HONEY)

func peel(g):
	var center=g.tag_center()
	if g.auto_label():
		var id=g.ticket.item
		var start=LOOSE_TAG.get_center() if g.ticket.special() else g.dispenser.source(id)
		var t=smoothstep(0.,g.FEED_TIME,g.tag_flight)
		if g.ticket.special() and not g.tag_flight:loose_label(g)
		if g.tag_flight>0.:
			var pos=start.lerp(center,t)-Vector2(0,64*sin(t*PI))
			var size=Vector2(156,109)*lerpf(1. if g.ticket.special() else .4, .82,t)
			draw_texture_rect(g.label[id].albedo_texture,Rect2(pos-size*.5,size),false)
		return
	var dist=g.tag_delta(g.cursor).length()
	var color=HONEY if g.peeling and dist<=1 else Color("fff7deee")
	if g.misdrop>0:color=Color("ff865c").lerp(color,1.0-g.misdrop/1.1)
	draw_circle(center,40,Color("131e3385"))
	for i in 12:
		draw_arc(center,36,i*TAU/12.0,(i+0.69)*TAU/12.0,6,color,3,true)
	ring(center,10,color,2)
	draw_circle(center,3.8,color)
	if g.ticket.special():loose_label(g)
	if g.peeling:dragged_label(g)

func loose_label(g):
	var kind=g.ticket.item
	var r=LOOSE_TAG
	var slide=1.-smoothstep(.03,.42,g.phase)
	var hot=not g.peeling and slide==0 and r.has_point(g.cursor)
	if hot:r.position.x-=7
	if slide>0.:
		draw_set_transform(r.get_center()+Vector2(185*slide,0),0,Vector2.ONE*(1.-slide*.8))
		r.position=-r.size*.5
	pill(r.grow(4),HONEY if hot else Color("101e2df5"),12,true)
	if not g.peeling:
		draw_texture_rect(g.label[kind].albedo_texture,Rect2(r.position+Vector2(22,4),Vector2(156,109)),false)
	middle(localize(g.CN[kind]),r.get_center().x,r.end.y-8,16,INK if hot else PAPER,head)
	if slide>0.:draw_set_transform(Vector2.ZERO,0)

func label_preview_center(origin):
	return Vector2(clampf(origin.x,94,1346),origin.y+105)

func preview_label(g):
	var id=g.dispenser.hovered
	if id<0 or g.ticket.special() or g.peeling:return
	var amount=smoothstep(0.,.12,g.dispenser.hover_time)
	var origin=g.dispenser.source(id)
	var pos=origin.lerp(label_preview_center(origin),amount)
	var size=Vector2(174,122)*lerpf(.28,1.,amount)
	var tex=g.label[id].albedo_texture
	var card=Rect2(pos-size*.5,size)
	var tip=Vector2(origin.x,card.position.y)
	# Keep the preview attached to the roll without covering its neighbours.
	draw_colored_polygon(PackedVector2Array([tip+Vector2(-10,1),tip-Vector2(0,8),tip+Vector2(10,1)]),PAPER)
	draw_texture_rect(tex,Rect2(card.position+Vector2(1,5),size),false,Color("10090599"))
	draw_texture_rect(tex,card,false)
	if amount>.85:
		var name=localize(g.CN[id])
		var width=head.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
		pill(Rect2(pos.x-width*.5-10,card.end.y+5,width+20,28),Color("101b20dc"),12)
		middle(name,pos.x,card.end.y+25,17,PAPER,head)

func dragged_label(g):
	var id=g.picked_tag
	var pos=g.cursor
	var size=Vector2(144,100)
	var alpha=.73
	if not g.ticket.special():
		var roll=g.dispenser
		var amount=roll.unrolled
		var origin=roll.source(id)
		var peek=label_preview_center(origin)
		pos=g.cursor+(peek-roll.pull_from)*(1.-amount)
		size=Vector2(174,122).lerp(size,amount)
		alpha=lerpf(1.,.73,amount)
		# The release paper follows the leading edge, then snaps back.
		if amount<1.:
			var start=origin+Vector2(0,14)
			var end=pos-Vector2(0,size.y*.5)
			if end.y>start.y+1:
				var width=Vector2(16*(1.-amount),0)
				draw_colored_polygon(PackedVector2Array([start-width,start+width,end+width,end-width]),Color("d4b481"))
			curl_label(g.label[id].albedo_texture,pos,size,amount,alpha)
			return
	var sr=Rect2(pos-size*.5,size)
	draw_texture_rect(g.label[id].albedo_texture,sr,false,Color(1,1,1,alpha))
	draw_circle(g.cursor,5,INK)
	draw_circle(g.cursor,3,HONEY)

# Curve the label around the backing strip as the player pulls.
func curl_label(texture,pos,size,amount,alpha):
	var bend=sin(PI*amount)
	var across=Vector2(size.x,0)
	var prev=pos-size*.5+Vector2(11,-12)*bend
	var top=Color(1.,1.,1.,alpha)
	for i in 12:
		var t=(i+1)/12.
		var next=pos+size*Vector2(-.5,t-.5)+Vector2(11,-12)*bend*pow(1.-t,4)
		var light=1.-.24*bend*exp(-absf(t-.25)*9.)
		var bottom=Color(light,light,light,alpha)
		var uv=PackedVector2Array([Vector2(0,i/12.),Vector2(1,i/12.),Vector2(1,t),Vector2(0,t)])
		draw_polygon(PackedVector2Array([prev,prev+across,next+across,next]),
			PackedColorArray([top,top,bottom,bottom]),uv,texture)
		prev=next
		top=bottom

func _draw():
	hitboxes.clear()
	var g=game
	if g.menu==g.HOME:
		title_screen(g)
	elif not g.ticket.number and g.state!=g.IDLE:return
	elif g.menu==g.FINALE and g.supply.status==g.Supply.CREDITS:
		closing_credits(g)
	elif g.menu in [g.PUB,g.FINALE]:
		taproom(g)
	elif g.menu in [g.WAREHOUSE,g.VICTORY]:
		warehouse_panel(g)
	elif g.menu==g.BRIEF:
		brief(g)
	else:
		if g.state in [g.ENTER,g.CUT,g.BAG]:g.slash.draw(self)
		header(g)
		footer(g)
		if g.state==g.LABEL:peel(g)
		if not g.menu:preview_label(g)
		if g.menu:
			hitboxes.clear()
			draw_rect(Rect2(0,0,1440,900),Color("030c18bb"))
			if g.menu in [1,4]:pause_panel(g)
			else:shop(g)
	if not g.medals.pending.is_empty() and not g.notes.size() and g.menu in [0,g.WAREHOUSE,g.PUB]:
		medal_toast(g)
	elif g.notes.size():
		var y=163 if g.menu==g.WAREHOUSE else (809 if g.menu else 144)
		var width=head.get_string_size(g.notes[0],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+52
		var center=462 if g.menu==g.WAREHOUSE else 720
		pill(Rect2(center-width*0.5,y-30,width,46),INK,10,true)
		middle(g.notes[0],center,y,18,HONEY,head)
	var point=g.peeling or g.carrying or (not g.menu and g.needs_bag() and BAG_BUTTON.has_point(g.cursor))
	for b in hitboxes:
		if b[0].has_point(g.cursor):point=true
	if not g.menu and g.state==g.LABEL and tag_at(g.cursor)>=0:point=true
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if point else Input.CURSOR_ARROW)

func title_screen(g):
	draw_texture_rect(title_fade,Rect2(0,0,1440,900),false)
	draw_texture_rect(topfade,Rect2(0,0,1440,162),false,Color(1,1,1,.6))
	draw_texture_rect(botfade,Rect2(0,735,1440,165),false)
	ear(Vector2(111,194),.88,HONEY)
	text("B A C K S T U B E",142,200,19,HONEY,mono)
	text("Brotzeit",91,331,108,PAPER,logo)
	text(localize("杀面包模拟器"),103,386,27,LIGHT,head)
	language_switch(g,1080,52)
	button(Rect2(101,471,360,68),localize("继续游戏") if g.has_save else localize("开始游戏"),"play",0,1,23)
	if g.has_save:button(Rect2(101,555,360,62),localize("新游戏"),"confirm_new",true,0,21)
	button(Rect2(101,639 if g.has_save else 555,360,62),localize("退出游戏"),"quit",0,4,21)
	text("B R O T Z E I T    /    0.11.1",104,843,15,MUTED,mono)
	if g.confirm_new:
		hitboxes.clear()
		draw_rect(Rect2(0,0,1440,900),Color("030c18bb"))
		pill(Rect2(418,287,604,326),PANEL,20,true)
		middle(localize("确认重新开始"),720,368,28,PAPER,head)
		middle(localize("本局进度将重置，已解锁的成就会保留。"),720,429,18,LIGHT,null,552)
		button(Rect2(467,495,240,62),localize("取消"),"confirm_new",false,1,20)
		button(Rect2(733,495,240,62),localize("新游戏"),"fresh",0,2,20)

func language_switch(g,x,y):
	pill(Rect2(x-5,y-5,307,58),INK,13,true)
	button(Rect2(x,y,145,48),"简体中文","language",false,4 if g.german else 1,18)
	button(Rect2(x+152,y,145,48),"Deutsch","language",true,1 if g.german else 4,18)

func pause_panel(g):
	pill(Rect2(459,165,522,570),PANEL,20,true)
	middle("Brotzeit",720,252,52,HONEY,logo)
	if g.menu==4:
		middle(localize("清空这次试玩进度？"),720,344,26,PAPER,head)
		middle(localize("本局进度将重置，已解锁的成就会保留。"),720,395,18,MUTED,null,464)
		button(Rect2(518,477,404,58),localize("取消"),"menu",1,1,21)
		button(Rect2(518,556,404,58),localize("确认重新开始"),"reset",0,2,20)
		return
	middle(localize("暂停中    /    进度自动保存"),720,296,17,MUTED)
	button(Rect2(518,346,404,58),localize("继续锯面包"),"menu",0,1,21)
	button(Rect2(518,421,404,54),localize("切换全屏    F"),"fullscreen")
	button(Rect2(518,492,196,54),localize("总音效   关") if g.sfx.muted else localize("总音效   开"),"sound",0,0 if g.sfx.muted else 3)
	button(Rect2(726,492,196,54),localize("切片奖励音   开") if g.reward_sound else localize("切片奖励音   关"),"reward",0,3 if g.reward_sound else 0,17)
	button(Rect2(518,563,196,54),localize("重新开始"),"menu",4)
	button(Rect2(726,563,196,54),"简体中文" if g.german else "Deutsch","language",not g.german)
	if g.get_tree().current_scene==g:
		button(Rect2(518,634,196,54),localize("主菜单"),"home")
		button(Rect2(726,634,196,54),localize("保存并退出"),"quit")
	else:button(Rect2(518,634,404,54),localize("保存并退出"),"quit")

func interval_text(inbox,windows):
	var seconds=localize("约 %d 秒")
	var current=seconds%inbox.mean_time(windows[inbox.level])
	if inbox.cost()>0:current+=" → "+seconds%inbox.mean_time(windows[inbox.level+1])
	return current

func shop(g):
	pill(Rect2(236,85,968,730),PANEL,20,true)
	var tabs=[2,g.GEAR,3,g.STATS,g.ALBUM]
	for i in tabs.size():
		button(Rect2(275+145*i,120,137,54),[localize("升级工坊"),localize("工具图鉴"),localize("面包图鉴"),localize("经营统计"),localize("成就")][i],"menu",tabs[i],1 if g.menu==tabs[i] else 4,20)
	middle(g.euros(g.money),1056,156,22,HONEY,small,110)
	var hot=tap(Rect2(1115,119,56,56),"menu",0)
	cross(Vector2(1143,147),HONEY if hot else PAPER)
	line(Vector2(275,199),Vector2(1165,199),LOW,1.4)
	if g.menu==g.ALBUM:
		medal_album(g)
		return
	if g.menu==g.STATS:
		statistics(g)
		return
	if g.menu==3:
		food_collection(g)
		return
	if g.menu==g.GEAR:
		gear_collection(g)
		return
	var mode=localize("套袋后自动选标并贴齐")
	var slicer=[localize("一级 · 手动调厚，启动后自动切片"),localize("二级 · 按小票自动调厚，点启动即可"),localize("三级 · 双刀并排，一趟切两片"),localize("四级 · 一次切完整条面包"),localize("面包歼灭装置 3000 · 自动调厚，整条切片")][g.levels[2]]
	var details=[localize("所有手动刀具每级增加 8% 切深"),localize("每级增加 %d%% 设备金")%g.Ticket.PACK_PERCENT,slicer,localize("切完自动备袋并套好"),mode]
	for i in 5:
		var y=198+i*98
		var cost=g.price(i)
		var title=localize("双刀切片机") if i==2 and g.levels[2]==g.TWIN_LEVEL else localize(g.NAMES[i])
		if i==2 and g.levels[2]==g.RACK_LEVEL:title=localize("排刀切片机")
		var at=Vector2(314,y+52)
		pill(Rect2(280,y+19,68,68),INK,14)
		if i<4:shop_icon(i,at,HONEY)
		else:
			draw_rect(Rect2(at-Vector2(20,14),Vector2(40,28)),HONEY,false,2)
			ear(at,0.53,HONEY)
		text(title,373,y+44,22,PAPER,head,212)
		if g.PRICES[i].size()>1:
			for level in g.PRICES[i].size():
				pill(Rect2(598+level*25,y+32,20,7),HONEY if level<g.levels[i] else LOW,3)
			if i<2 and g.levels[i]:text("+%d%%"%(g.levels[i]*[8,g.Ticket.PACK_PERCENT][i]),688,y+43,17,HONEY,mono)
		text(details[i],373,y+77,17,MUTED,null,414)
		if i>=2 and g.levels[i]:
			var active=[false,false,g.motor,g.robot,g.labeling][i]
			button(Rect2(801,y+29,126,49),localize("已开启") if active else localize("已暂停"),"toggle",i,3 if active else 0,17)
		if cost>0:
			button(Rect2(942,y+29,216,49),(localize("升级") if g.levels[i] or i==0 else localize("购买"))+"   "+g.euros(cost),"buy",i,1 if g.money>=cost else 4,17)
		else:middle(localize("已满级") if g.PRICES[i].size()>1 else localize("已安装"),1050,y+60,18,MUTED)
		line(Vector2(280,y+100),Vector2(1160,y+100),LOW,1)
	var inbox=g.inbox
	pill(Rect2(280,707,68,68),INK,14)
	ring(Vector2(314,741),18,HONEY,2.4)
	line(Vector2(314,727),Vector2(314,742),HONEY,2.5)
	line(Vector2(314,742),Vector2(325,747),HONEY,2.5)
	text(localize("街区宣传"),373,735,22,PAPER,head)
	for i in 3:pill(Rect2(512+i*25,723,20,7),HONEY if i<inbox.level else LOW,3)
	var rate=localize("散客间隔  ")+interval_text(inbox,inbox.COUNTER)
	if g.supply.bulk_intro:
		rate+="    ·    "+localize("供货间隔  ")+interval_text(inbox,inbox.FREIGHT)
	text(rate,373,768,17,MUTED,null,553)
	if inbox.cost()>0:
		button(Rect2(942,717,216,49),localize("宣传   ")+g.euros(inbox.cost()),"advertise",0,1 if g.money>=inbox.cost() else 4,17)
	else:middle(localize("已满级"),1050,750,18,MUTED,head)

func order_unit(g,kind,value):
	if kind!=0:return localize("袋")
	return "Auftrag" if g.german and value==1 else localize("单")

var pins=preload("res://badges.gd").new()
var album_id=1

func album_focus():
	var ids=game.medals.earned.keys()
	album_id=ids.back() if ids.size() else 1

func medal_toast(g):
	var a=g.medals
	var id=a.pending.front()
	var title=a.title(id,g.german)
	var width=clampf(head.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+118.,302. if g.german else 218.,472.)
	var y=125-20*(1.-smoothstep(0.,.18,minf(2.3-a.toast,a.toast)))
	var x=720.-width*.5
	pill(Rect2(x,y-34,width,68),Color("0c1928fc"),16,true)
	pins.medal(self,id,Vector2(x+42,y),30,true)
	text(localize("成就解锁"),x+85,y-6,15,HONEY,body,width-101)
	text(title,x+84,y+20,22,PAPER,head,width-101)

func album_text(words,y,font_face,sz,tint,height):
	var flags=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
	var area=font_face.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_CENTER,265,sz,-1,flags)
	while area.y>height and sz>14:
		sz-=1
		area=font_face.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_CENTER,265,sz,-1,flags)
	draw_multiline_string(font_face,Vector2(881,y-area.y*.5+font_face.get_ascent(sz)),words,HORIZONTAL_ALIGNMENT_CENTER,265,sz,-1,tint,flags)

func medal_album(g):
	var a=g.medals
	var lang=int(g.german)
	var total=a.earned.size()
	text(localize("徽章收藏册"),278,249,24,PAPER,head,222)
	pill(Rect2(504,237,538,8),LOW,4)
	if total:pill(Rect2(504,237,538*total/float(a.LAST),8),HONEY,4)
	middle("%d / %d"%[total,a.LAST],1106,249,21,HONEY,mono,110)
	var id=album_id
	for n in a.LAST:
		var r=Rect2(277+(n%6)*96,279+floori(n/6.)*102,86,92)
		if tap(r,"medal",n+1):id=n+1
	for n in a.LAST:
		var k=n+1
		var r=Rect2(277+(n%6)*96,279+floori(n/6.)*102,86,92)
		var has=a.earned.has(k)
		if id==k:pill(r.grow(2),HONEY,14)
		pill(r,Color("2a4253") if id==k else (Color("223749") if has else INK),12)
		pins.medal(self,k,r.get_center()-Vector2(0,7),35,has,a.hidden(k))
		middle("%02d"%k,r.get_center().x,r.end.y-7,13,HONEY if id==k else (PAPER if has else MUTED),mono)
	var has=a.earned.has(id)
	var secret=a.hidden(id)
	var data=a.BOOK[id]
	var tint=HONEY if has else MUTED
	pill(Rect2(862,279,303,500),INK,16)
	text("%02d"%id,885,315,17,tint,mono)
	middle(a.CATEGORIES[a.category(id)][lang],1033,315,17,tint,head,210)
	pins.medal(self,id,Vector2(1014,413),81,has,secret)
	var title=localize("隐藏成就") if secret else a.title(id,g.german)
	if id==a.LAST and not g.german:title="德国面包文化\n非物质文化遗产"
	album_text(title,542,head,24,PAPER,84)
	var desc=data[(5 if secret else 3)+lang]
	if id==a.LAST and has:desc=localize("你现在可以合法地对国外的面包发表意见了。")
	album_text(desc,627,body,18,LIGHT,87)
	line(Vector2(889,692),Vector2(1138,692),LOW,1)
	if has:
		pill(Rect2(912,712,204,46),Color("19473f"),21)
		line(Vector2(939,735),Vector2(945,741),Color("9be6c2"),3)
		line(Vector2(945,741),Vector2(957,728),Color("9be6c2"),3)
		middle(localize("已解锁"),1028,742,18,Color("a6f1c4"),head,125)
	elif secret or data[0]==1:
		middle(localize("尚未解锁"),1014,740,18,MUTED,head)
	else:
		var value=a.count(id)
		var amount=g.euros(value)+" / "+g.euros(data[0]) if id==20 else "%d / %d"%[value,data[0]]
		middle(amount,1014,731,19,PAPER,mono,252)
		pill(Rect2(894,747,239,6),LOW,3)
		if value:pill(Rect2(894,747,239.*value/data[0],6),HONEY,3)

func statistics(g):
	var s=g.supply
	var waiting=s.waiting_bags(g.ticket,g.inbox.pending)
	var made=s.shipped+waiting+s.returned_bags
	var totals=[s.completed_orders(),made,s.shipped]
	for i in 3:
		var x=278+300*i
		pill(Rect2(x,224,286,120),INK,13)
		text([localize("已完成订单"),localize("已制作"),localize("已交付")][i],x+24,259,19,LIGHT,head)
		var value=str(totals[i])
		text(value,x+22,316,45,HONEY,small)
		var w=small.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,45).x
		text(order_unit(g,i,totals[i]),x+34+w,315,18,MUTED,head)
	var groups=[
		[[localize("前台已完成"),s.retail_orders],[localize("供货已交付"),s.batches],[localize("超时取消"),s.cancelled_orders]],
		[[localize("满分"),s.perfect_bags],[localize("已装好，待交付"),waiting],[localize("退回重做"),s.returned_bags]]
	]
	for i in 2:
		var x=278+454*i
		text([localize("订单明细"),localize("装袋明细")][i],x,394,23,PAPER,head)
		for j in 3:
			var row=groups[i][j]
			var y=415+j*58
			line(Vector2(x,y),Vector2(x+430,y),LOW,1.)
			text(row[0],x+2,y+37,19,LIGHT,head)
			var value="%d %s"%[row[1],order_unit(g,i,row[1])]
			var w=head.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
			text(value,x+428-w,y+38,21,HONEY if i==1 and j==0 else PAPER,head)
	var earned=g.medals.earned.has(7)
	pill(Rect2(278,606,588,92),INK,13)
	pins.medal(self,7,Vector2(326,652),32,earned)
	text(localize("面包忍者"),374,644,21,HONEY if earned else MUTED,head,285)
	text(localize("用武士刀在落地前切完一整条"),374,675,17,LIGHT,body,465)
	var count="× %d"%s.air_cuts if earned else localize("尚未解锁")
	middle(count,788,643,19,HONEY if earned else MUTED,head,129)
	pill(Rect2(878,606,286,92),INK,13)
	middle(localize("面包屑共装满 %d 罐")%g.jars.filled,1021,644,18,HONEY,head,266)
	middle(localize("当前这罐")+"  %d%%"%g.jars.fill_percent(),1021,675,17,LIGHT,body,266)
	text(localize("生产线按各品种的样袋评分，逐袋计入统计。"),278,737,17,MUTED,null,880)
	if s.partial_history:
		text(localize("旧存档的满分、退回和取消次数从更新后开始记录。"),278,763,17,MUTED)

func collection_heading(label,y,seen,total):
	text(localize(label),278,y,20,PAPER,head,202)
	text("%d / %d"%[seen,total],1091,y,17,HONEY,mono)

func food_collection(g):
	var seen=0
	for n in g.NEED:
		if g.supply.shipped>=n:seen+=1
	collection_heading("面包",241,seen,g.NEED.size())
	for i in 4:
		var x=276+225*i
		var unlocked=g.supply.shipped>=g.NEED[i]
		pill(Rect2(x,260,213,264),INK,13)
		draw_texture_rect(trays[i],Rect2(x+2,277,209,119),false,Color.WHITE if unlocked else Color("94a3b2"))
		middle(g.DE[i],x+106,420,21,PAPER,logo)
		middle(subtitle(g,i),x+106,452,16,MUTED)
		if unlocked:middle(localize("手动满分  ")+g.euros(g.Ticket.full_price(i,g.levels[1])),x+106,495,17,HONEY,head)
		else:middle(localize("尚未解锁"),x+106,495,17,MUTED)
	collection_heading("意外来料",567,g.found.size()-g.found.count(0),g.found.size())
	for i in g.found.size():
		var x=276+i*180
		var id=i+g.NEED.size()
		pill(Rect2(x,585,168,190),INK,13)
		if g.found[i]:
			draw_texture_rect(trays[id],Rect2(x+3,589,162,92),false)
			middle(localize(g.CN[id]),x+84,698,17,PAPER,head)
			middle(localize("满分 ")+g.euros(g.Ticket.full_price(id,g.levels[1])*(2 if g.holiday_bonus(id) else 1)),x+84,729,15,HONEY,head)
			middle(localize("已装 %d 袋")%g.found[i],x+84,760,15,MUTED)
		else:
			middle("?",x+84,689,48,LOW,logo)
			middle(localize("尚未发现"),x+84,729,16,MUTED)

func gear_order(costs):
	var ids=range(costs.size())
	ids.sort_custom(func(a,b):return costs[a]<costs[b] or (costs[a]==costs[b] and a<b))
	return ids

func gear_card(g,kind,i,column,y,texture,title,first,second):
	var knife=kind==1
	var owned=g.owned_tools[i] if knife else g.owned_boards[i]
	var active=(g.tool==i and not g.motor) if knife else g.board_id==i
	var x=276+225*column
	var cx=x+106
	pill(Rect2(x,y,213,242),Color("203f42") if active else INK,13)
	draw_texture_rect(texture,Rect2(x+12,y+2,189,107),false)
	middle(localize(title),cx,y+127,20,PAPER,head,195)
	middle(first,cx,y+(162 if second.is_empty() else 152),16,MUTED,body,193)
	if not second.is_empty():middle(second,cx,y+174,16,HONEY,head,193)
	var r=Rect2(x+12,y+187,189,43)
	if active:
		pill(r,Color("25564f"),9)
		middle(localize("使用中"),cx,y+215,18,Color("c0f1d0"),head)
	elif owned:
		button(r,localize("换用"),"gear",[kind,i],0,18)
	else:
		var cost=g.GEAR_COST[kind][i]
		button(r,localize("解锁   ")+g.euros(cost),"gear",[kind,i],1 if g.money>=cost else 4,17)

func gear_collection(g):
	collection_heading("刀具",236,g.owned_tools.count(true),blades.size())
	var knives=gear_order(g.GEAR_COST[1])
	for column in knives.size():
		var i=knives[column]
		var first=localize("按住连续切片")
		var second=localize("碎屑 ×3")
		if i==g.KATANA:
			first=localize("自动调厚 · 来回两斩")
			second=localize("空中也能斩")
		elif i!=g.CHAINSAW:
			first=(localize("基础切深   × %.2f")%g.CUT_POWER[i]).replace(".","," if g.german else ".")
			second=""
		gear_card(g,1,i,column,250,blades[i],g.TOOLS[i],first,second)
	collection_heading("砧板",530,g.owned_boards.count(true),boards.size())
	var mats=gear_order(g.GEAR_COST[2])
	for column in mats.size():
		var i=mats[column]
		var first=localize(["浅色枫木","切片掉落黄金屑","同款还差至少 2 袋","年轮蛋糕、圣诞果干面包"][i])
		var second=localize(["","扫出 %d 粒得 %s","50% 概率多装 1 袋","更常出现 · 收入 ×2"][i])
		if i==g.GOLD_BOARD:second=second%[g.FLAKES_PER_CENT,g.euros(1)]
		gear_card(g,2,i,column,544,boards[i],g.BOARDS[i],first,second)

func hit(at):
	var g=game
	if not g.menu and g.needs_bag() and BAG_BUTTON.has_point(at):
		g.prepare_bag()
		return true
	for b in hitboxes:
		if not b[0].has_point(at):continue
		var arg=b[2]
		match b[1]:
			"play":g.play_game()
			"confirm_new":g.confirm_new=arg;hitboxes.clear();queue_redraw()
			"fresh":g.play_game(true)
			"home":g.save();get_tree().reload_current_scene()
			"language":g.set_language(arg,true);hitboxes.clear()
			"menu":g.open_menu(arg)
			"accept":g.accept_letter()
			"expand":g.expand_line()
			"dispatch":g.dispatch_order(arg)
			"mode":g.supply.automatic=not g.supply.automatic;g.save()
			"swap":g.swap_tickets(arg)
			"advertise":g.advertise()
			"pour":g.pub.press()
			"fullscreen":g.flip_size()
			"sound":g.sfx.muted=not g.sfx.muted;g.save()
			"width":g.change_width(arg)
			"drawer":g.drawer_open=not g.drawer_open
			"bread":
				g.choose(arg)
				if g.can_slash():
					g.slash.press(at)
					g.carrying=true
			"start":g.start_motor()
			"medal":album_id=arg
			"gear":g.get_gear(arg[0],arg[1])
			"reward":g.reward_sound=not g.reward_sound;g.save()
			"toggle":g.toggle(arg)
			"buy":g.buy(arg)
			"reset":g.open_menu(0);g.reset_game()
			"quit":g.save();get_tree().quit()
		return true
	if not g.menu and g.state==g.LABEL:
		var id=tag_at(at)
		if id>=0:g.pick_tag(id);return true
	if g.menu:
		if g.menu in [2,3,g.GEAR,g.STATS,g.ALBUM] and not Rect2(236,85,968,730).has_point(at):g.open_menu(0)
		return true
	return false

func crate_icon(at,c):
	draw_set_transform(at,0)
	var points=PackedVector2Array([Vector2(-14,-8),Vector2(0,-15),Vector2(14,-8),Vector2(14,8),Vector2(0,15),Vector2(-14,8),Vector2(-14,-8),Vector2(0,-1),Vector2(14,-8)])
	draw_polyline(points,c,2.1,true)
	line(Vector2(0,-1),Vector2(0,15),c)
	line(Vector2(-7,-11),Vector2(7,-4),c)
	line(Vector2(7,-4),Vector2(7,2),c,3)
	draw_set_transform(Vector2.ZERO,0)

func brief(g):
	var first=not g.supply.started
	var big=g.supply.is_final_order(g.ticket.qty)
	draw_rect(Rect2(0,0,1440,900),Color("071526ad"))
	var shift=24.0*(1.0-smoothstep(0,.35,g.intro_time))
	var y=160+shift
	pill(Rect2(394,y+7,658,561),Color("a47546"),7,true)
	pill(Rect2(390,y,660,561),PAPER,6,true)
	var print_color=Color("4a2d21")
	var red=Color("ad492e")
	text("Brotzeit",436,y+74,46,print_color,logo)
	text("01   /   BACKSTUBE" if first else ("03   /   EILAUFTRAG" if big else "02   /   LIEFERUNG"),778,y+64,17,red,mono)
	for pos in [100,405]:
		draw_dashed_line(Vector2(433,y+pos),Vector2(1007,y+pos),Color("a78b6e"),1.4,6)
	var title=localize("后厨第一天") if first else (localize("一封加急传真") if big else localize("第一笔批量订单"))
	text(title,437,y+168,34,print_color,head)
	var lines=[]
	if first:
		lines=[localize("爸爸烤面包，妈妈在前台收银。"),localize("你负责切。这是你的刀。"),localize("前台的小票来了。第一位客人只要一袋。")]
	elif big:
		lines=[localize("“上次的面包很受欢迎，还是每家十袋。”"),localize("“对了，这次是全部一百家门店。”"),localize("总部附了一页收货地址。还有九页。")]
	else:
		lines=[localize("街角的超市想试卖咱家的面包。"),localize("妈妈已经替你答应了。"),localize("先装五袋，再去仓库叫车发货。")]
	for i in 3:
		text(lines[i],438,y+231+i*53,23,red if i==1 else print_color,head if i==1 else body,563)
	text(localize("第一袋满分，存下 €0.50 设备金") if first else (localize("100 家门店   ×   10 袋   =   1,000 袋") if big else localize("Q 切换小票    ·    W 进仓库")),438,y+454,17,print_color,head,325)
	text("B R O T Z E I T     ·     0 %d"%(1 if first else (3 if big else 2)),438,y+489,14,red,mono)
	button(Rect2(775,y+435,230,71),localize("开工") if first else localize("接下订单"),"accept",0,1,24)

func warehouse_panel(g):
	var s=g.supply
	var pending=g.pending_delivery()
	var info=s.rack_info(pending)
	var job=s.active()
	var gold_color=HONEY
	var green=Color("8fd5af")
	var winning=g.menu==g.VICTORY
	draw_texture_rect(topfade,Rect2(0,0,1440,212),false)
	draw_texture_rect(botfade,Rect2(0,742,1440,158),false)
	text("Brotzeit",53,74,43,PAPER,logo)
	line(Vector2(262,42),Vector2(262,76),Color("ffffff66"),1.5)
	text(localize("发货仓"),289,71,27,PAPER,head)
	text("V E R S A N D     /     A",54,111,15,HONEY,mono)
	pill(Rect2(665,32,217,76),Color("142635e8"),11)
	crate_icon(Vector2(695,70),HONEY)
	order_counts(s,730,70,134)
	if not winning:
		pill(Rect2(42,806,831,60),Color("0e1e2deb"),10)
		text(localize("A 区"),65,844,19,HONEY,head)
		text(localize("每箱 %d 袋")%info.per,150,844,18,PAPER,head)
		text(localize("%d / 20 箱已装满")%floori(float(info.count)/info.per),318,844,18,PAPER,head)
		var partial=info.count%info.per
		middle(localize("箱内    %d / %d")%[partial,info.per] if info.count<info.goal else localize("本区已装满"),735,844,17,green if partial else MUTED,head)
	var x=979
	pill(Rect2(938,34,463,832),PANEL,20,true)
	if winning:
		victory(g,x)
		return
	text(localize(info.title) if s.ready.is_empty() else localize("待发货"),x,106,28,PAPER,head)
	if tap(Rect2(1317,65,58,58),"menu",0):gold_color=ORANGE
	else:gold_color=PAPER
	cross(Vector2(1346,94),gold_color)
	if s.ready.is_empty():
		text(localize("100 家门店   ·   每店 10 袋") if info.title=="总部专单" else localize("仓内存货   ·   仅供货订单"),x,152,16,MUTED)
		text("%d"%info.count,x,217,48,HONEY,small)
		var offset=small.get_string_size(str(info.count),HORIZONTAL_ALIGNMENT_LEFT,-1,48).x
		text(localize("/  %d 袋")%info.goal,x+offset+15,215,22,PAPER,head)
		pill(Rect2(x,242,380,10),LOW,5)
		if info.count>0:pill(Rect2(x,242,380*info.count/float(info.goal),10),HONEY,5)
	else:
		for i in s.ready.size():
			var batch=s.ready[i]
			var y=126+i*52
			text("#%04d"%batch.id,x,y+28,17,PAPER,mono)
			text(localize("%d 袋")%batch.qty,x+73,y+28,16,LIGHT,head,68)
			text(g.euros(batch.value),x+148,y+28,17,HONEY,small,96)
			if batch.id==g.loading_id():middle(localize("装箱中"),x+315,y+28,17,MUTED)
			else:button(Rect2(x+250,y,130,42),localize("叫车发货"),"dispatch",batch.id,1,18)
	line(Vector2(x,288),Vector2(x+380,288),LOW,1)
	var active=not job.is_empty()
	text(localize("自动生产线  Lv.%d")%s.level if s.level else localize("手工装箱"),x,338,23,PAPER,head)
	middle(localize("生产中") if active else (localize("待机") if s.level else localize("工作台")),1318,337,18,green if active else MUTED,head)
	pill(Rect2(x,362,380,164),INK,11)
	if active:
		text("#%04d    %s    %d mm"%[job.id,localize(g.CN[job.item]),job.width],x+17,402,17,PAPER,head,343)
		text(localize("%d / %d 袋")%[job.done,job.qty],x+17,449,23,green,head,245)
		var time_left=ceili((job.qty-job.done-s.credit)/s.rate())
		text(localize("约 %d 秒")%time_left,x+269,447,17,MUTED)
		text(localize("设备金  ")+g.euros(job.value),x+17,496,17,MUTED,null,230)
		text(localize("排队  %d 批")%maxi(0,s.jobs.size()-1),x+258,496,17,MUTED)
	elif pending:
		text(localize(s.customer(pending.qty))+"   #%04d"%pending.number,x+17,400,19,PAPER,head,347)
		text(localize("%d / %d 袋")%[pending.packed(),pending.qty],x+17,445,23,HONEY,head)
		text(localize("每款各做一袋，剩余交给生产线") if s.use_line(pending) else localize("逐袋装箱，备齐后叫车发货"),x+17,490,18,MUTED,null,347)
	elif s.ready.size():
		var count=0
		for batch in s.ready:count+=batch.qty
		middle(localize("已备齐   %d 单   ·   %d 袋")%[s.ready.size(),count],1169,435,22,green,head)
		middle(localize("叫车发货后结算设备金"),1169,476,17,MUTED)
	elif not s.last.is_empty():
		middle(localize("已交付   #%04d   ·   %d 袋")%[s.last.id,s.last.qty],1169,438,21,PAPER,head)
		middle(localize("设备金   ")+g.euros(s.last.value),1169,478,16,MUTED)
	if not s.batches:
		text(localize("首单交齐后，可以购买生产线。"),x,576,18,MUTED)
		middle(localize("购置生产线   ")+g.euros(s.price()),1169,634,19,MUTED,head)
	else:
		var action=localize("产能翻倍") if s.level else localize("购置生产线")
		text(localize("%d 条并联   ·   每分钟 %d 袋")%[s.rate(),s.rate()*60] if s.level else localize("每款各做一袋，其余自动生产"),x,576,18,PAPER,head)
		if s.price()>0:
			button(Rect2(x,600,380,55),action+"     "+g.euros(s.price()),"expand",0,1 if g.money>=s.price() else 0)
		else:middle(localize("产线已满级"),1169,634,18,green,head)
	line(Vector2(x,685),Vector2(x+380,685),LOW,1)
	text(localize("可用设备金"),x,730,18,MUTED)
	text(g.euros(g.money),1191,731,22,HONEY,small)
	button(Rect2(x,760,380,68),localize("继续接散单") if s.status==s.RUNNING else localize("返回工作台    W"),"menu",0,1,21)

func victory(g,x):
	var job=g.supply.contract
	text("L I E F E R S C H E I N",x,102,18,HONEY,mono)
	text(localize("千袋专单已签收"),x,167,34,PAPER,head,380)
	pill(Rect2(x,213,380,386),PAPER,6,true)
	middle("Brotzeit",1169,277,36,INK,logo)
	draw_dashed_line(Vector2(x+18,303),Vector2(x+362,303),Color("927e65"),1.5,5)
	middle(localize(g.CN[job.item])+"    %d mm"%job.width,1169,350,21,INK,head)
	middle(localize("1,000  /  1,000 袋"),1169,405,28,INK,head)
	middle(localize("设备金    ")+g.euros(job.value),1169,454,23,INK,head)
	draw_set_transform(Vector2(1169,526),-.072)
	draw_rect(Rect2(-113,-34,226,68),Color("187059"),false,3)
	draw_rect(Rect2(-107,-28,214,56),Color("187059"),false,1)
	middle(localize("全 数 交 付"),0,9,25,Color("187059"),head,145)
	draw_set_transform(Vector2.ZERO,0)
	text(localize("从一把面包刀，到整仓的面包。"),x,675,21,PAPER,head)
	text(localize("这下总该下班了吧。"),x,713,20,HONEY,head,380)
	button(Rect2(x,760,380,68),localize("收好回单，去接一杯"),"accept",0,1,21)

func taproom(g):
	var pub=g.pub
	draw_texture_rect(topfade,Rect2(0,0,1440,208),false)
	draw_texture_rect(botfade,Rect2(0,753,1440,147),false,Color(1,1,1,1.-pub.sip.reach))
	text("Brotzeit",54,87,46,PAPER,logo)
	var closing=g.menu==g.FINALE
	text("F E I E R A B E N D    /    0,0 %" if closing else "P A U S E N R A U M    /    0,0 %",56,124,15,HONEY,mono)
	pill(Rect2(45,180,368,407),Color("0f202af4"),18,true)
	text(localize("无酒精小麦啤酒"),76,239,29,PAPER,head,302)
	text(localize("让泡沫顶刚好碰到金线。"),76,281,18,MUTED)
	line(Vector2(76,306),Vector2(380,306),LOW,1)
	var drinking=pub.stage==pub.DRINKING
	var done=pub.stage==pub.SCORED or drinking
	text("%d"%pub.score if done else "–",75,387,61,HONEY,small)
	text("/ 100",195,380,21,MUTED,small)
	text(localize("最佳  %d")%g.pub_best,276,380,18,PAPER,head,107)
	var message=localize("松手后泡沫还会再涨一点。")
	if drinking:message=localize("咕嘟") + localize("，咕嘟").repeat(maxi(0,pub.sip.next_sound-1)) + "……"
	elif done:message=localize(pub.verdict)
	elif pub.stage==pub.FLOWING:message=localize("稳住，泡沫要上来了……")
	elif pub.stage==pub.SETTLING:message=localize("等泡沫站稳。")
	text(message,76,451,20,PAPER,head,303)
	line(Vector2(76,486),Vector2(380,486),LOW,1)
	if closing:
		text(localize("这杯敬你。"),76,549,22,HONEY,head,302)
	else:
		text(localize("累计喝完"),76,549,20,MUTED,head)
		text(localize("%d 杯")%g.pub_drinks,255,549,26,HONEY,head)
	if not drinking:
		var marker=pub.cam.unproject_position(pub.to_global(Vector3(0,pub.BASE+pub.HEIGHT*pub.MARK,.63)))
		line(Vector2(513,marker.y),Vector2(615,marker.y),HONEY,2)
		draw_colored_polygon(PackedVector2Array([Vector2(615,marker.y-6),Vector2(625,marker.y),Vector2(615,marker.y+6)]),HONEY)
		text("0,5 L",514,marker.y-12,16,PAPER,mono)
		var action=localize("举杯喝掉") if done else localize("按住接酒")
		if pub.stage==pub.FLOWING:action=localize("松手停下")
		if pub.stage==pub.SETTLING:action=localize("等一下…")
		tap(Rect2(555,0,330,814),"pour")
		button(Rect2(560,814,320,62),action+localize("    空格"),"pour",0,1,22)
	if closing:return
	pill(Rect2(1030,48,360,195),PANEL,15,true)
	text(localize("后厨"),1056,93,22,PAPER,head,188)
	text(localize("排队  %d 单")%g.inbox.pending.size(),1256,93,17,HONEY,head)
	var current=localize("下张小票约 %d 秒")%maxi(1,g.inbox.next_in(g.supply))
	if g.state==g.ORDER:
		current=(localize("供货") if g.ticket.wholesale else localize("前台"))+localize("  #%04d  ·  %d 袋")%[g.ticket.number,g.ticket.qty]
		if g.ticket.patience>0:current+="    "+clock_text(g.ticket.patience)
	if g.state==g.CUT and g.auto_cut():current=localize("切片机正在工作   %d / %d")%[g.cutn,g.pieces.size()]
	if g.state==g.BAG:current=localize("正在套袋")
	if g.state==g.LABEL:current=localize("正在自动贴标") if g.auto_label() else localize("切好了，等你回去贴标签。")
	if g.state in [g.SEAL,g.MOVE]:current=localize("正在交单")
	text(current,1056,146,18,PAPER,head,311)
	var job=g.supply.active()
	var progress=localize("生产线待机") if g.supply.level else localize("后厨休息室   ·   员工专用")
	if not job.is_empty():progress=localize("生产中    %d / %d 袋")%[job.done,job.qty]
	if g.notice_age>0:progress=g.batch_notice
	text(progress,1056,204,16,MUTED,head,311)
	button(Rect2(1100,814,290,62),localize("回工作台    H"),"menu",0,0,21)

func closing_credits(g):
	var t=smoothstep(.04,.65,g.intro_time)
	draw_rect(Rect2(0,0,1440,900),Color(.02,.05,.09,.76*t))
	if t<=0.:return
	draw_set_transform(Vector2(0,32*(1.-t)),0)
	text("F E I E R A B E N D",95,124,19,HONEY,mono)
	text("Brotzeit",88,226,88,PAPER,logo)
	text(localize("终于喝上了第一杯啤酒。" if g.pub_drinks==1 else "忙了一天，终于喝上了。"),96,289,26,LIGHT,head,548)
	line(Vector2(96,344),Vector2(530,344),Color("ffffff55"),1)
	var credits=[["烤面包","爸爸"],["收银兼接大单","妈妈"],["杀面包","你"],["游戏制作","citrusqwq & Codex"],["游戏引擎","Godot Engine"]]
	for i in credits.size():
		var y=399+i*52
		text(localize(credits[i][0]),97,y,19,MUTED,body,230)
		text(localize(credits[i][1]),342,y,21,PAPER,head,246)
	text(localize("谢谢你来我们家上班。"),96,694,23,HONEY,head,584)
	button(Rect2(96,748,426,68),localize("继续营业  ·  无尽模式"),"accept",0,1,22)
	draw_set_transform(Vector2.ZERO,0)
	closing_receipt(g,790,48-40*(1.-t))

func closing_receipt(g,x,y):
	var s=g.supply
	var ink=Color("4c3223")
	var red=Color("a34126")
	var rule=Color("b49b7f")
	pill(Rect2(x,y,560,794),COUNTER_SLIP,4,true)
	for j in 35:
		var px=x+j*16
		draw_colored_polygon(PackedVector2Array([Vector2(px,y+792),Vector2(px+8,y+802),Vector2(px+16,y+792)]),COUNTER_SLIP)
	middle("Brotzeit",x+280,y+58,42,ink,logo)
	middle(localize("下班小票"),x+280,y+92,20,red,head)
	for h in [114,250,336,522,654]:
		draw_dashed_line(Vector2(x+36,y+h),Vector2(x+524,y+h),rule,1.5,6)
	line(Vector2(x+280,y+135),Vector2(x+280,y+229),rule,1)
	var orders=localize("前台 %d 单  ·  供货 %d 单")%[s.retail_orders,s.batches]
	var perfect=localize("满分 %d 袋")%s.perfect_bags
	if s.partial_history:perfect+=" *"
	var totals=[["完成订单",s.completed_orders(),orders],["已交付袋数",s.shipped,perfect]]
	for i in 2:
		var cx=x+156+248*i
		middle(localize(totals[i][0]),cx,y+149,19,ink,head)
		middle(str(totals[i][1]),cx,y+196,43,red,small,220)
		middle(totals[i][2],cx,y+227,17,ink,body,225)

	clock_icon(Vector2(x+55,y+293),13,red)
	var missing=s.partial_time and s.play_seconds==0.
	var timed_from_update=s.partial_time and not missing
	var title=localize("通关用时")+(" *" if timed_from_update else "")
	text(title,x+82,y+301,22,ink,head,210)
	var duration=localize("未记录") if missing else elapsed_text(s.play_seconds)
	var font=head if missing else mono
	var size=fitted(duration,font,21 if missing else 33,216)
	text(duration,x+520-font.get_string_size(duration,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x,y+302,size,red,font)

	var count=0
	for n in g.found:count+=n
	var rows=[["切出的面包片",s.record.slices,s.record.partial],
		["切过的奇怪东西",count,false],
		["累计设备金收入",g.euros(s.record.income),s.record.partial]]
	for i in rows.size():
		var h=y+383+i*54
		var label=localize(rows[i][0])+(" *" if rows[i][2] else "")
		text(label,x+40,h,20,ink,body,286)
		var value=str(rows[i][1])
		var sz=fitted(value,small,22,182)
		text(value,x+520-small.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x,h,sz,ink,small)

	crumb_report(g.jars,x+40,y+538,ink,red)
	draw_set_transform(Vector2(x+280,y+711),-.068)
	draw_rect(Rect2(-117,-35,234,70),red,false,3)
	draw_rect(Rect2(-111,-29,222,58),red,false,1)
	middle(localize("准 予 下 班"),0,9,25,red,head,202)
	draw_set_transform(Vector2.ZERO,0)
	if s.record.partial or s.partial_history or timed_from_update:
		middle(localize("* 从本次更新开始记录"),x+280,y+778,16,ink,body,460)

func crumb_report(jars,x,y,ink,red):
	# A printed version of the red-lidded jar on the workbench.
	pill(Rect2(x+12,y+11,48,20),ink,4)
	pill(Rect2(x+15,y+14,42,20),COUNTER_SLIP,3)
	pill(Rect2(x+3,y+22,66,73),ink,12)
	pill(Rect2(x+6,y+25,60,67),COUNTER_SLIP,9)
	pill(Rect2(x+9,y+33,54,56),Color("e9ac52"),7)
	for i in 27:
		draw_circle(Vector2(x+14+(19*i)%45,y+38+(13*i)%47),1.6,Color("be752c"))
	pill(Rect2(x+7,y+6,58,14),red,4)
	line(Vector2(x+10,y+10),Vector2(x+62,y+10),Color("f7c77f"))
	draw_circle(Vector2(x+36,y+60),19,COUNTER_SLIP,true,-1,true)
	ear(Vector2(x+37,y+62),.82,ink)
	# Count all sealed jars, including those no longer on the shelf.
	text(localize("面包屑共装满 %d 罐")%jars.filled,x+96,y+34,25,ink,head,382)
	text(localize("当前这罐"),x+96,y+69,18,ink,body)
	var percent="%d%%"%jars.fill_percent()
	text(percent,x+480-small.get_string_size(percent,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x,y+69,20,red,small)
	var progress=float(jars.loose.size())/jars.CAPACITY
	for i in 10:
		var r=Rect2(x+96+i*39,y+81,33,8)
		pill(r,Color("e4d3b2"),2)
		r.size.x*=clampf(progress*10-i,0.,1.)
		if r.size.x>0:pill(r,red,2)
