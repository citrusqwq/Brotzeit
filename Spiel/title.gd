extends RefCounted

# The still life is rendered offline by tools/title_scene.py. Keep type and
# controls at the native UI resolution, independent of the 3D render scale.
var texture:ImageTexture
const CREAM=Color("fff2d6")
const INK=Color("14201f")
const GOLD=Color("ffbf54")
const SEAL=Color("ff6443")
const CENTER=266

func _init(g):
	texture=ImageTexture.create_from_image(g.image_part("title_scene"))

func draw(ui,g):
	ui.draw_texture_rect(texture,Rect2(0,0,1440,900),false)
	# Shade only the menu side of the counter, like the HUD on the workbench.
	var shade=Color("08152491")
	var clear=Color("08152400")
	ui.draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(650,0),Vector2(790,900),Vector2(0,900)]),
		PackedColorArray([shade,clear,clear,shade]))
	ui.draw_texture_rect(ui.topfade,Rect2(0,0,1440,210),false,Color(1,1,1,.42))
	ui.draw_texture_rect(ui.botfade,Rect2(0,685,1440,215),false,Color(1,1,1,.52))
	for side in [-1,1]:
		ui.line(Vector2(CENTER+side*35,179),Vector2(CENTER+side*142,179),Color("eac79588"),1.5)
	ui.ear(Vector2(CENTER,181),1.2,GOLD)
	ui.middle("Brotzeit",CENTER,304,114,CREAM,ui.logo,440)
	ui.draw_set_transform(Vector2(CENTER,365),-.065)
	var width=304 if g.german else 242
	var rect=Rect2(-width*.5,-28,width,56)
	ui.draw_rect(rect,SEAL,false,3,true)
	ui.draw_rect(rect.grow(-5),SEAL,false,1,true)
	ui.middle(ui.localize("杀面包模拟器"),0,10,26,SEAL,ui.head,width-24)
	ui.draw_set_transform(Vector2.ZERO,0)
	audio_controls(ui,g)
	languages(ui,g)
	var play=Rect2(CENTER-166,486,332,76)
	var hover=ui.tap(play,"play")
	if hover:play.position.y-=3
	ui.pill(play,CREAM if hover else GOLD,5,true)
	var y=play.get_center().y
	var end=play.end.x-68
	for edge in [play.position.y,play.end.y]:
		ui.draw_circle(Vector2(end,edge),6,INK,true,-1,true)
	ui.draw_dashed_line(Vector2(end,y-31),Vector2(end,y+31),Color("17202288"),1.5,4.)
	ui.middle(ui.localize("继续游戏" if g.has_save else "开始游戏"),CENTER-34,y+10,26,INK,ui.head,240)
	ui.line(Vector2(end+22,y),Vector2(end+46,y),INK,3)
	for side in [-1,1]:ui.line(Vector2(end+35,y+side*11),Vector2(end+46,y),INK,3)
	if g.has_save:option(ui,624,"新游戏","confirm_new")
	option(ui,690 if g.has_save else 624,"退出游戏","quit")
	ui.middle("v 0.12.0",CENTER,843,15,Color("d4d8cbb5"),ui.mono)

func option(ui,y,label,key):
	var hover=ui.tap(Rect2(CENTER-166,y-40,332,60),key,true)
	ui.middle(ui.localize(label),CENTER,y,22,GOLD if hover else CREAM,ui.head)
	if hover:ui.line(Vector2(CENTER-18,y+12),Vector2(CENTER+18,y+12),GOLD,2)

func audio_controls(ui,g):
	ui.pill(Rect2(976,51,108,50),Color("101c1de3"),7)
	ui.line(Vector2(1030,63),Vector2(1030,89),Color("fff2d638"),1)
	ui.audio_icon(Vector2(1002,76),GOLD if ui.tap(Rect2(976,51,54,50),"sound") else CREAM)
	var ink=GOLD if ui.tap(Rect2(1030,51,54,50),"music") else CREAM
	if not g.music.enabled:ink=ink.darkened(.31)
	for p in [Vector2(1049,84),Vector2(1062,81)]:
		ui.draw_circle(p,4.3,ink,true,-1,true)
		ui.line(p+Vector2(3,0),p+Vector2(3,-17),ink,2.6)
	ui.line(Vector2(1051,67),Vector2(1066,64),ink,4)
	if not g.music.enabled:ui.line(Vector2(1043,63),Vector2(1070,89),SEAL,3)

func languages(ui,g):
	ui.pill(Rect2(1096,51,273,50),Color("101c1de3"),7)
	for de in [false,true]:
		var rect=Rect2(1100+134*int(de),55,131,42)
		var hover=ui.tap(rect,"language",de)
		if de==g.german:ui.pill(rect,CREAM,4)
		var color=INK if de==g.german else (GOLD if hover else CREAM)
		ui.middle("Deutsch" if de else "简体中文",rect.get_center().x,83,18,color,ui.head)
