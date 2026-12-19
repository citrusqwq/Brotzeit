extends Node2D
var round_seal=false
var title
var stripe
var book
var plain
func _draw():
	var paper=Color("fff2d6")
	var ink=Color("442515")
	if round_seal:
		draw_set_transform(Vector2(288,202),0,Vector2(1.33,1.0))
		draw_circle(Vector2.ZERO,200,paper)
		draw_arc(Vector2.ZERO,191,0,TAU,128,ink,5,true)
		draw_arc(Vector2.ZERO,182,0,TAU,128,stripe,2,true)
		draw_set_transform(Vector2.ZERO,0)
		draw_string(plain,Vector2(0,100),"F E I N   G E S Ä G T",HORIZONTAL_ALIGNMENT_CENTER,576,23,stripe)
		draw_string(book,Vector2(0,208),"Brotzeit",HORIZONTAL_ALIGNMENT_CENTER,576,91,ink)
		draw_rect(Rect2(32,235,512,66),stripe)
		draw_string(plain,Vector2(0,283),"BAUERNBROT",HORIZONTAL_ALIGNMENT_CENTER,576,42,paper)
		for x in [125,451]:draw_circle(Vector2(x,139),6,stripe)
		draw_string(plain,Vector2(0,346),"H A N D W E R K",HORIZONTAL_ALIGNMENT_CENTER,576,20,ink)
		return
	draw_rect(Rect2(0,0,576,404),paper)
	draw_rect(Rect2(11,11,554,382),ink,false,3,true)
	draw_rect(Rect2(18,18,540,368),stripe,false,2,true)
	for x in [57,519]:
		draw_circle(Vector2(x,55),11,stripe)
		draw_arc(Vector2(x,55),16,0,TAU,32,ink,2,true)
	draw_string(plain,Vector2(0,65),"F E I N   G E S Ä G T",HORIZONTAL_ALIGNMENT_CENTER,576,28,stripe)
	draw_string(book,Vector2(0,186),"Brotzeit",HORIZONTAL_ALIGNMENT_CENTER,576,110,ink)
	draw_rect(Rect2(0,223,576,88),stripe)
	draw_string(plain,Vector2(0,283),title.to_upper(),HORIZONTAL_ALIGNMENT_CENTER,576,44 if title.length()<13 else 38,Color.WHITE)
	draw_string(plain,Vector2(0,360),"S C H N I T T W E R K",HORIZONTAL_ALIGNMENT_CENTER,576,23,ink)
	for x in [54,413]:
		draw_line(Vector2(x,352),Vector2(x+108,352),stripe,3)
