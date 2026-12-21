extends RefCounted
# Small enamel pins. Draw on a 100-unit die for both the album and the larger detail view.
const CREAM=Color("fff1cd")
const INK=Color("192439")
const AMBER=Color("ffc052")
const RUST=Color("c96032")
const RED=Color("f24a47")
const SKY=Color("92ddef")
const TEAL=Color("37bcb3")
const GOLD=Color("ffe07c")
const SILVER=Color("e0edfb")
const BROWN=Color("7d3927")
const LEAF=Color("6ec475")
const GLAZE=["613337","663f26","15595d","314762","63383e","3c4273","183949","26326a","3e4148","37536c","365973","613747","2e5151","654128","3a4850","1b554d","27486a","2d585b","644033","4e3a32","3a4752","145759","4b3967","21364f","5c3c4c","305269","294661","2b5665","483665","542963"]
var ui
var muted=false

func col(c):
	if not muted:return c
	return Color("172433").lerp(Color("acc0ce"),clampf(c.get_luminance()*.87,0.,1.))

func dot(x,y,r,c):
	ui.draw_circle(Vector2(x,y),r,col(c),true,-1,true)
func ring(x,y,r,w,c):
	ui.ring(Vector2(x,y),r,col(c),w)
func l(x,y,x2,y2,w,c):
	ui.line(Vector2(x,y),Vector2(x2,y2),col(c),w)
func box(x,y,w,h,c,r=2):
	ui.pill(Rect2(x,y,w,h),col(c),r)
func poly(a,c):
	var points=PackedVector2Array()
	for i in range(0,a.size(),2):points.append(Vector2(a[i],a[i+1]))
	ui.draw_colored_polygon(points,col(c))
func label(s,x,y,sz,c):
	ui.middle(s,x,y,sz,col(c),ui.small)
func star(x,y,r,c):
	var pts=PackedVector2Array()
	for j in 10:pts.append(Vector2(x,y)+Vector2.from_angle(-PI*.5+j*PI/5.)*(r if j%2==0 else r*.48))
	ui.draw_colored_polygon(pts,col(c))
func bread(x,y,k=1.):
	box(x-22*k,y-11*k,44*k,25*k,BROWN,10*k)
	box(x-22*k,y-14*k,44*k,23*k,AMBER,10*k)
	for i in [-1,0,1]:
		var a=x+i*10*k
		l(a+2*k,y-12*k,a-3*k,y-4*k,3.8*k,RUST)
func ninja(x,y):
	bread(x,y,1.08)
	poly([x+16,y,x+33,y-8,x+30,y,x+21,y+2,x+31,y+6,x+25,y+12],RED)
	box(x-23,y-4,46,13,RED,4)
	for side in [-1,1]:l(x+5*side,y+4,x+14*side,y+1,3.5,CREAM)
func saw():
	poly([-30,9,10,-21,23,-7,-24,20],SILVER)
	for i in 6:
		var x=-24+i*7
		var y=19-i*4
		poly([x,y-2,x+6,y-6,x+6,y+3],SILVER)
	box(4,-23,25,20,RED,5)
	box(11,-18,12,8,INK,2)
func motor(x,y,k):
	box(x-30*k,y-7*k,37*k,14*k,SILVER,6*k)
	l(x-25*k,y,x+4*k,y,3*k,INK)
	box(x+3*k,y-19*k,21*k,15*k,INK,5*k)
	box(x+7*k,y-15*k,13*k,7*k,SKY,2*k)
	box(x-4*k,y-10*k,33*k,24*k,RUST,4*k)
	box(x-4*k,y-10*k,33*k,19*k,AMBER,4*k)
	for i in 3:l(x+(5+6*i)*k,y-6*k,x+(3+6*i)*k,y+4*k,2.7*k,BROWN)
func mug(x,y,k):
	box(x+5*k,y-9*k,19*k,24*k,CREAM,6*k)
	box(x+7*k,y-4*k,12*k,14*k,INK,2*k)
	box(x-16*k,y-14*k,32*k,38*k,CREAM,4*k)
	box(x-13*k,y-11*k,26*k,30*k,AMBER,2*k)
	for i in [-1,0,1]:l(x+i*7*k,y-5*k,x+i*7*k,y+16*k,3*k,RUST)
	for i in [-1,0,1]:dot(x+i*10*k,y-13*k-4*k*(1-absi(i)),8*k,CREAM)
func medal(canvas,id,p,r,earned,secret=false):
	ui=canvas
	muted=not earned
	ui.draw_set_transform(p,0.,Vector2.ONE*(r/50.))
	var rim=Color("eda06a")
	if id in [2,3,7,9,10,14,15,16,19,21,23,24,25,26,27]:rim=SILVER
	if id in [4,5,6,8,11,12,17,20,22,28,29,30]:rim=GOLD
	dot(0,2,49,INK)
	dot(0,0,47,rim)
	dot(0,0,43,INK)
	dot(0,0,40,Color(GLAZE[id-1]))
	ui.draw_arc(Vector2.ZERO,45.,3.6,5.1,21,col(CREAM),2.6,true)
	if secret:
		label("?",0,17,49,SILVER)
		ring(0,0,33,1.8,SKY)
	else:motif(id)
	ui.draw_set_transform(Vector2.ZERO,0)
	ui=null

func motif(id):
	match id:
		1: # First apron
			ring(0,-16,10,4,CREAM)
			poly([-13,-16,13,-16,14,-4,23,23,-23,23,-14,-4],CREAM)
			dot(-5,3,6,RED)
			dot(5,3,6,RED)
			poly([-11,4,11,4,0,16],RED)
		2:
			for i in [-1,0,1]:bread(14*i,-13+5*absi(i),.67)
			box(-25,-4,50,27,CREAM,4)
			label("100",0,16,21,BROWN)
		3:
			box(-30,-14,38,30,CREAM)
			box(9,-6,16,22,TEAL)
			box(12,-2,10,8,SKY)
			bread(-11,1,.65)
			for x in [-18,17]:
				dot(x,16,7,INK)
				dot(x,16,3,SILVER)
		4:
			box(-22,-26,10,34,RED)
			box(-22,-22,10,5,CREAM)
			poly([-27,-5,-9,-15,-9,-5,9,-15,9,-5,26,-15,26,21,-27,21],AMBER)
			for i in 4:box(-21+i*12,4,7,10,INK,1)
			dot(-9,-27,4,SILVER)
			dot(1,-29,6,SILVER)
		5:
			dot(0,0,28,CREAM)
			ring(0,0,28,4,AMBER)
			l(0,-20,0,0,4,INK)
			l(0,0,15,7,4,INK)
			dot(0,0,4,RED)
			box(-26,9,52,17,RED,4)
			label("1000",0,23,16,CREAM)
		6:
			for x in [-13,13]:ring(x,0,13,7,SKY)
			star(0,-22,8,GOLD)
			star(0,22,6,GOLD)
		7:ninja(0,0)
		8:
			for j in 3:
				l(-34,-10+j*10,-11,-10+j*10,3,SKY)
			ninja(4,1)
			star(-12,-22,8,GOLD)
			star(14,-21,5,CREAM)
		9:
			motor(0,-4,1.08)
			label("20",0,28,16,CREAM)
		10:
			ring(0,0,27,4,SKY)
			l(0,-29,0,29,3,CREAM)
			for i in [-1,1]:bread(i*15,1,.56)
			star(14,-21,7,GOLD)
		11:
			for i in 11:
				var p=Vector2.from_angle(i*TAU/11.)
				l(p.x*19,p.y*19,p.x*29,p.y*29,6,SKY)
			ring(0,0,20,6,SKY)
			box(-11,-9,21,22,AMBER,6)
			for i in 4:box(-12+6*i,-14+absi(i-1)*2,5,11,CREAM)
			l(-13,9,0,-1,6,CREAM)
		12:
			box(-13,-23,26,14,AMBER,4)
			box(-8,-19,16,9,INK)
			box(-27,-13,54,34,RED,5)
			box(-27,-1,54,5,BROWN)
			for x in [-15,10]:box(x,-3,6,10,GOLD)
			star(0,11,7,CREAM)
		13:
			poly([-13,0,0,-19,13,0,10,19,-10,19],GOLD)
			for x in [-17,17]:dot(x,3,10,AMBER)
			box(-25,7,50,13,AMBER,6)
			for x in [-12,11]:dot(x,8,3,INK)
			label("?",0,-5,27,CREAM)
		14:
			for j in 3:box(-20,1+j*6,39,9,AMBER if j%2 else RUST,4)
			dot(-6,2,17,BROWN)
			for j in [14,10,6]:ring(-6,2,j,2,GOLD)
			saw()
		15:
			l(-22,19,16,-24,10,AMBER)
			l(12,-19,19,-27,10,RED)
			poly([-26,14,-17,21,-29,27],CREAM)
			motor(3,5,.9)
		16:
			for j in 3:
				var y=-23+j*9
				var w=12+j*5
				poly([-w,y+17,0,y,w,y+17],LEAF)
			bread(1,15,.92)
			box(-19,2,40,7,CREAM,3)
			star(0,-22,9,GOLD)
		17:
			box(-23,-19,33,39,CREAM,4)
			box(-15,-24,17,10,AMBER)
			for i in 3:l(-17,-8+i*8,3,-8+i*8,2,TEAL)
			l(15,9,26,23,8,AMBER)
			dot(8,3,15,SKY)
			ring(8,3,15,4,INK)
			label("!",8,11,22,RED)
		18:
			box(-19,-18,38,43,SKY,8)
			box(-15,-9,30,30,AMBER,4)
			for j in 10:dot(-11+j*7%23,-6+j*11%24,1.9,BROWN)
			box(-18,-24,36,9,RED,3)
			l(-11,-12,-11,6,3,CREAM)
		19:
			dot(0,0,28,CREAM)
			ring(0,0,23,2,SKY)
			poly([-20,1,-17,-11,-1,-18,16,-11,20,3,14,15,-9,18,-17,12],RUST)
			for j in 13:dot(-13+j*11%27,-10+j*7%22,2.1,AMBER)
			for x in [9,15]:dot(x,-12,6,LEAF)
			dot(-10,9,8,GOLD)
			ring(-10,9,7,2,CREAM)
		20:
			poly([-30,-10,0,-28,30,-10],GOLD)
			for x in [-20,-7,7,20]:box(x-3,-7,6,24,AMBER)
			box(-29,18,58,6,GOLD)
			dot(0,3,15,BROWN)
			label("€",0,12,24,CREAM)
		21:
			box(-25,-16,29,36,TEAL,4)
			box(-28,-20,35,6,CREAM)
			for x in [-17,-6]:l(x,-8,x,14,3,INK)
			l(22,-23,10,13,6,AMBER)
			poly([7,3,21,8,20,24,-3,19],GOLD)
			l(5,5,21,10,5,RED)
		22:
			box(-28,-18,56,36,CREAM,3)
			box(-24,-14,48,13,INK,1)
			label("DIN",0,-3,12,CREAM)
			label("0815",0,14,18,INK)
			for x in [-19,-10,0,10,19]:l(x,18,x,24,2,AMBER)
		23:
			for i in range(-1,2):
				for j in range(-1,2):
					box(i*16-7,j*16-7,14,14,GOLD if not i and not j else SILVER,3)
			l(-4,0,-1,4,2,INK)
			l(-1,4,5,-4,2,INK)
		24:
			l(-12,10,-21,26,4,SILVER)
			l(12,10,21,26,4,SILVER)
			box(-20,-24,40,42,RED,8)
			box(-16,-15,32,14,INK,4)
			for x in [-12,12]:dot(x,9,4,CREAM)
			dot(18,-13,12,CREAM)
			l(18,-13,18,-21,2.5,INK)
			l(18,-13,24,-10,2.5,INK)
		25:
			box(-27,-13,49,34,BROWN,6)
			box(-24,-19,40,24,CREAM)
			box(-27,-10,52,32,RUST,5)
			box(5,-1,23,12,AMBER,4)
			dot(11,5,3,INK)
			label("0",-10,13,20,CREAM)
			star(15,-22,8,GOLD)
		26:
			bread(-13,9,.68)
			bread(13,9,.68)
			l(-16,-13,18,-13,4,SKY)
			poly([10,-21,23,-13,10,-5],SKY)
			l(-18,24,14,24,3,CREAM)
			poly([-10,18,-22,24,-10,30],CREAM)
		27:
			mug(-3,4,1.)
			dot(11,-24,7,CREAM)
			dot(22,-15,4,SKY)
			star(-18,-17,9,GOLD)
		28:
			for i in range(-2,3):poly([i*12-5,-19,i*12+5,-19,i*12,-8],SKY if i%2 else CREAM)
			mug(-16,9,.73)
			mug(10,9,.73)
		29:
			for x in [-20,-6,8,22]:dot(x,16,6,SILVER)
			box(-29,9,58,6,TEAL)
			mug(-2,-6,.82)
			label("z",17,-16,16,CREAM)
			label("Z",26,-23,12,GOLD)
		30:
			for s in [-1,1]:
				for i in 7:
					var a=i*.34-.8
					var x=cos(a)*30*s
					var y=sin(a)*30
					l(x,y,x-s*5,y-7,4,GOLD)
			poly([-20,-21,-9,-14,0,-27,9,-14,20,-21,14,-5,-14,-5],GOLD)
			bread(0,9,.94)
			star(0,25,8,CREAM)
