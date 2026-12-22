extends Node3D
# All cut coordinates are millimetres. Keep the loaf and the board at one physical scale.
const BAUM=7
const STOLLEN=8
const BRICK=9
const WURST=10
const SOAP=11
const DEFAULT_MM=180
const SPONGE_MM=108
const U=4.56/DEFAULT_MM
var length_mm=DEFAULT_MM
var span=DEFAULT_MM*U
var start_x=-1.80
const CN = ["农家圆面包","斯佩耳特小麦面包","葵花籽面包","黑麦面包","一根黄瓜","巨型铅笔","洗碗海绵","年轮蛋糕","圣诞果干面包","红砖","笑脸香肠","肥皂"]
const DE = ["Bauernbrot","Dinkelbrot","Sonnenkernbrot","Roggenbrot","Gewürzgurke","Bleistift","Spülschwamm","Baumkuchen","Christstollen","Lochziegel","Gesichtswurst","Seife"]
const ACCENT = ["a35025","206959","c07610","772f3a","659036","db6927","268899","763d22","a32536","ac4326","bc3653","128474"]
const W = [2.215,1.34,1.31,1.67,0.70,0.725,1.055,1.205,1.425,1.41,1.045,1.01]
const H = [1.525,2.36,2.17,1.81,1.40,1.26,1.06,2.41,1.69,1.6,2.09,1.09]
const KATANA=2
const CHAINSAW=3
var specialty=preload("res://special_tools.gd").new()
var tools=[]
const N = 112
const PIECE_H = 0.047
var camera:Camera3D
var dark
var gold
var inox
var boards=[]
const GOLD_BOARD=1
const MIRROR=2
const CHRISTMAS=3
const SUGAR=11
var garland
const GOLD_FLAKE=10
const BOARDS=["枫木原板","黄金砧板","魔镜砧板","圣诞砧板"]
var bark=[]
var inside=[]
var skin_img=[]
var bakery_atlas=Image.new()
var crumb_atlas=Image.new()
var label=[]
var press
var wheel
var guard
var slide_arm
var twin_wheel
var twin_guard
var twin_trim
var knife
var outlines=[]
var noise:FastNoiseLite
const SEED_COLORS=[Color("be9769"),Color("d5c399"),Color("a37c58"),Color("917251"),Color("ceb48b")]
var seeds=[]
var styles=[]
var plastic
var matter=[]
var shadow_mat
var font
var serif
var type_id=0
var rng=RandomNumberGenerator.new()
var machine_base
var cache={}
# Shared, immutable mesh resources only. Each order owns its own scene nodes.
const SLICE_LIMIT=96
var slice_meshes={}
var bag_meshes={}
var seed_offsets=PackedInt32Array()
var seed_model:SphereMesh

# The desktop distribution includes a Chinese fallback for systems
# without installed CJK fonts. Source builds can use local fonts.
const CJK_PATH="res://fonts/NotoSansSC.ttf"
var cjk_fallback:FontFile

func makefont(names,bold=false,italic=false):
	var f=SystemFont.new()
	f.font_names=PackedStringArray(names)
	f.font_weight=700 if bold else 500
	f.font_italic=italic
	f.allow_system_fallback=true
	if cjk_fallback==null and FileAccess.file_exists(CJK_PATH):
		cjk_fallback=FontFile.new()
		cjk_fallback.data=FileAccess.get_file_as_bytes(CJK_PATH)
	if cjk_fallback!=null:f.fallbacks=[cjk_fallback]
	return f

func node(p,where=Vector3.ZERO):
	var n=Node3D.new()
	p.add_child(n)
	n.position=where
	return n

func mat(hex,rough=0.77,metal=0.0):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(hex) if hex is String else hex
	m.roughness=rough
	m.metallic=metal
	return m

func geo(p,g,m,where=Vector3.ZERO):
	var o=MeshInstance3D.new()
	o.mesh=g
	if m!=null:o.material_override=m
	p.add_child(o)
	o.position=where
	return o

func box(p,sz,where,m):
	var g=BoxMesh.new()
	g.size=sz
	return geo(p,g,m,where)

func cylinder(p,r,h,where,m,axis='y',sides=48):
	var g=CylinderMesh.new()
	g.top_radius=r
	g.bottom_radius=r
	g.height=h
	g.radial_segments=sides
	var o=geo(p,g,m,where)
	if axis=='z':o.rotation.x=PI*0.5
	if axis=='x':o.rotation.z=PI*0.5
	return o

func ellipsoid(p,sz,where,m):
	var g=SphereMesh.new()
	g.radial_segments=12
	g.rings=6
	g.height=2
	g.radius=1
	var o=geo(p,g,m,where)
	o.scale=sz
	return o

func bakery_surface(id):
	var half=bakery_atlas.get_width()>>1
	var sheet=bakery_atlas if id<4 else crumb_atlas
	id=id%4
	var region=sheet.get_region(Rect2i(half*(id%2)+6,half*(id>>1)+6,half-12,half-12))
	region.convert(Image.FORMAT_RGBA8)
	return region

func image_part(file):
	var pic=Image.new()
	pic.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://art/"+file+".webp"))
	pic.convert(Image.FORMAT_RGBA8)
	return pic

func surface(pic,hex,relief=0.0):
	var m=mat(hex)
	pic.generate_mipmaps()
	m.albedo_texture=ImageTexture.create_from_image(pic)
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if relief>0:
		var bump=pic.duplicate()
		bump.clear_mipmaps()
		bump.bump_map_to_normal_map(relief)
		bump.generate_mipmaps()
		m.normal_enabled=true
		m.normal_texture=ImageTexture.create_from_image(bump)
	return m

func mesh_data():
	return [PackedVector3Array(),PackedVector2Array(),PackedColorArray(),PackedInt32Array()]
func put(a,v,uv=Vector2.ZERO,c=Color.WHITE):
	a[0].append(v)
	a[1].append(uv)
	a[2].append(c)
func join(a,k,s,rev=false):
	var b=k+1
	var c=k+s
	var d=c+1
	if rev:a[3].append_array(PackedInt32Array([k,c,b,b,c,d]))
	else:a[3].append_array(PackedInt32Array([k,b,c,b,d,c]))
func solid(a,m,flip=false):
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=a[0]
	data[Mesh.ARRAY_TEX_UV]=a[1]
	data[Mesh.ARRAY_COLOR]=a[2]
	data[Mesh.ARRAY_INDEX]=a[3]
	var st=SurfaceTool.new()
	st.create_from_arrays(data,Mesh.PRIMITIVE_TRIANGLES)
	st.generate_normals(flip)
	st.generate_tangents()
	st.set_material(m)
	return st.commit()

func rectloop(w,d,r,seg=9):
	var path=PackedVector2Array()
	for i in 4:
		var a=Vector2(1 if i==0 or i==3 else -1,1 if i<2 else -1)
		for j in seg+1:
			var t=PI*0.5*(i+j/float(seg))
			path.append(a*Vector2(w-r,d-r)+Vector2(cos(t),sin(t))*r)
	path.append(path[0])
	return path

func timber(p,w,d,h,r,pos,material,bevel=0.05):
	var a=mesh_data()
	var rows=[[bevel,-h],[0,-h+bevel],[0,-bevel],[bevel*0.28,-bevel*0.32],[bevel,0],[bevel*1.1,0]]
	var s=0
	for j in rows.size():
		var b=rows[j][0]
		var y=rows[j][1]
		var loop=rectloop(w-b,d-b,maxf(0.01,r-b))
		s=loop.size()
		for i in s:
			var q=loop[i]
			put(a,Vector3(q.x,y,q.y),Vector2(q.x/(w*2)+0.5,q.y/(d*2)+0.5+y*0.22))
			if j and i:join(a,(j-1)*s+i-1,s)
	for i in range(1,s-2):a[3].append_array(PackedInt32Array([5*s,5*s+i,5*s+i+1]))
	return geo(p,solid(a,material),null,pos)

func ao(p,w,d,at,alpha=0.6):
	var g=PlaneMesh.new()
	g.size=Vector2(w,d)
	var m=shadow_mat.duplicate()
	m.albedo_color=Color(0.13,0.047,0.018,alpha)
	var n=geo(p,g,m,at)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func daylight():
	camera=Camera3D.new()
	add_child(camera)
	camera.position=Vector3(-8.27,8.86,12.39)
	# Frame the board's projected outline, including the near corner and bevel.
	camera.look_at(Vector3(-0.22,0.17,0))
	# Make room for the archive and jars above the board.
	camera.position+=camera.basis.y*.295
	camera.fov=30.6
	camera.near=0.25
	camera.far=60
	camera.current=true
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("2a251f")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff1dc")
	env.ambient_light_energy=0.42
	env.ssao_enabled=true
	env.ssao_radius=0.55
	env.ssao_intensity=2.2
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_white=4.2
	env.tonemap_exposure=0.87
	var we=WorldEnvironment.new()
	add_child(we)
	we.environment=env
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.position=Vector3(-5,9,-3)
	sun.look_at(Vector3.ZERO)
	sun.light_energy=1.17
	sun.light_angular_distance=4.8
	sun.light_color=Color("ffe7cc")
	sun.shadow_enabled=true
	sun.shadow_bias=0.046
	sun.shadow_normal_bias=0.52
	sun.shadow_blur=3.0
	sun.directional_shadow_max_distance=32
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	var rim=DirectionalLight3D.new()
	add_child(rim)
	rim.position=Vector3(3,5,6)
	rim.look_at(Vector3.ZERO)
	rim.light_color=Color("e3eeff")
	rim.light_energy=0.28

func baked_material(top,k):
	var side=surface(bakery_surface(7 if k in [0,3] else 6),"ffffff",1.3)
	var shade=Shader.new()
	shade.code="""
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D upper : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D lower : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D upper_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D lower_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
instance uniform vec2 cut_limits = vec2(-5.0,5.0);
varying float axial;
void vertex(){axial=VERTEX.x;}
void fragment() {
	float f = smoothstep(.07,.93,COLOR.a);
	vec3 high=texture(upper,UV).rgb;
	vec3 low=texture(lower,UV).rgb;
	vec3 crust=mix(low,high,f);
	float luminance=dot(crust,vec3(.27,.60,.13));
	float edge_dist=min(axial-cut_limits.x,cut_limits.y-axial);
	float rim=1.-smoothstep(.0,.017,edge_dist);
	float line=1.-smoothstep(.006,.037,edge_dist);
	ALBEDO=mix(crust,vec3(luminance),.14)*tint*COLOR.rgb*(1.-.52*line-.26*rim);
	NORMAL_MAP=mix(texture(lower_n,UV).rgb,texture(upper_n,UV).rgb,f);
	NORMAL_MAP_DEPTH=.95;
	ROUGHNESS=.88;
	SPECULAR=.26;
}
"""
	var m=ShaderMaterial.new()
	m.shader=shade
	m.set_shader_parameter("tint",top.albedo_color)
	m.set_shader_parameter("upper",top.albedo_texture)
	m.set_shader_parameter("lower",side.albedo_texture)
	m.set_shader_parameter("upper_n",top.normal_texture)
	m.set_shader_parameter("lower_n",side.normal_texture)
	return m

func rim(parent,material,inset,width,radius):
	var groove=mesh_data()
	var path=rectloop(5.43-inset,2.92-inset,radius)
	var path2=rectloop(5.43-inset-width,2.92-inset-width,radius-width)
	for i in path.size():
		for q in [path[i],path2[i]]:put(groove,Vector3(q.x,0.004,q.y),q)
		if i:join(groove,(i-1)*2,2)
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	geo(parent,solid(groove,material),null)

func create_mirror(parent):
	# A bevelled glass inlay with window highlights, no second camera or reflection pass.
	var glass=ShaderMaterial.new()
	glass.shader=Shader.new()
	glass.shader.code="""
shader_type spatial;
float glint(vec2 p) {
	vec2 d=abs(p);
	return 1.-smoothstep(.96,1.,sqrt(d.x*1.35)+sqrt(d.y));
}
void fragment() {
	vec2 p=(UV-.5)*vec2(10.24,5.22);
	float x=p.x+.63*p.y;
	float shine=(1.-smoothstep(0.,.35,abs(x+3.45)))*.22;
	shine+=(1.-smoothstep(.065,.10,abs(x+2.94)))*.26;
	shine+=(1.-smoothstep(.1,1.5,abs(x-2.7)))*.28;
	vec3 tint=mix(vec3(.047,.16,.22),vec3(.39,.66,.72),.5+.46*sin(x*1.18+p.y*.19));
	vec2 q=abs(p)-vec2(4.59,2.1);
	float stars=glint(q*3.1)+glint((q+vec2(.36,.14))*7.)+glint((q+vec2(.21,.41))*9.);
	ALBEDO=mix(tint+shine,vec3(1.,.79,.35),stars);
	EMISSION=vec3(.98,.85,.39)*stars*.68;
	ROUGHNESS=.21;
	METALLIC=.28;
}
"""
	timber(parent,5.43,2.92,.34,.56,Vector3(0,-.02,0),mat("153646",.25,.36),.065)
	timber(parent,5.12,2.61,.07,.29,Vector3.ZERO,glass,.042)
	rim(parent,gold,.12,.028,.44)
	rim(parent,gold,.26,.061,.32)
	timber(parent,5.434,2.924,.044,.56,Vector3(0,-.23,0),gold,.009)

func create_gold_board(parent):
	# A brushed brass surface with a stamped diamond border and wheat ears.
	var face=ShaderMaterial.new()
	face.shader=Shader.new()
	face.shader.code="""
shader_type spatial;
float wheat(vec2 p) {
	float stem=1.-smoothstep(.012,.024,abs(p.x));
	stem*=1.-smoothstep(.29,.31,abs(p.y));
	vec2 q=vec2(abs(p.x)-.093,mod(p.y+.06,.135)-.0675);
	float leaf=length(vec2(q.x*8.,(q.y-.72*q.x)*22.));
	float grains=(1.-smoothstep(.82,1.,leaf))*step(-.23,p.y)*step(p.y,.31);
	return max(stem,grains);
}
void fragment() {
	vec2 p=(UV-.5)*vec2(10.86,5.84);
	float v=p.x+.47*p.y;
	float shine=.5+.5*cos(v*1.35+.8);
	float grain=fract(sin(dot(floor(p*vec2(2.,95.)),vec2(17.1,83.8)))*426.7);
	vec3 brass=mix(vec3(.48,.176,.025),vec3(.98,.56,.11),.18+.59*shine+.12*grain);
	vec2 q=vec2(abs(p.x)-4.42,p.y);
	float d=length(q);
	float edge=abs(d-.43);
	float badge=(1.-smoothstep(.41,.44,d));
	float mark=max(1.-smoothstep(.018,.031,edge),wheat(q)*badge);
	vec2 strip=vec2(abs(mod(p.x+.14,.28)-.14),abs(abs(p.y)-2.55));
	float diamond=(1.-smoothstep(.087,.105,strip.x+strip.y))*step(abs(p.x),4.63);
	brass*=1.-.52*badge;
	ALBEDO=mix(brass,vec3(1.,.76,.29),max(mark,diamond));
	ROUGHNESS=.35;
	METALLIC=.37;
}
"""
	timber(parent,5.43,2.92,.36,.46,Vector3.ZERO,face,.085)
	rim(parent,mat("773f0d",.36,.3),.2,.038,.29)
	rim(parent,mat("ffdd87",.27,.42),.52,.032,.24)
	timber(parent,5.435,2.925,.098,.46,Vector3(0,-.218,0),mat("65391d",.4,.4),.012)

func create_boards(wood):
	# A common contact plane keeps slices, shadows and the motor aligned.
	for i in BOARDS.size():
		var parent=node(self)
		boards.append(parent)
		if i==GOLD_BOARD:
			create_gold_board(parent)
			continue
		if i==MIRROR:
			create_mirror(parent)
			continue
		if i==CHRISTMAS:
			var holiday=preload("res://christmas.gd").new()
			holiday.board(self,parent)
			garland=node(self)
			holiday.decor(self,garland)
			continue
		timber(parent,5.43,2.92,.36,.37,Vector3.ZERO,wood,.075)
		rim(parent,mat("713c1f"),.28,.036,.32)
		for k in 2:
			box(parent,Vector3(.065,.19,.02),Vector3(-4.2+.15*k,-.18,2.92),mat("d4a36a"))
	select_board(0)

func select_board(id):
	garland.visible=id==CHRISTMAS
	for i in boards.size():boards[i].visible=i==id

func create_space():
	rng.randomize()
	noise=FastNoiseLite.new()
	noise.frequency=1.0
	noise.seed=85421
	noise.fractal_octaves=3
	font=makefont(["Hiragino Sans GB","STHeiti","Arial"])
	serif=makefont(["Georgia","Times New Roman"],true,true)
	daylight()
	shadow_mat=mat("ffffff")
	shadow_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var im=Image.create(128,128,false,Image.FORMAT_RGBA8)
	for i in 128:
		for j in 128:
			var r=Vector2(i-64,j-64).length()/64.0
			im.set_pixel(i,j,Color(1,1,1,pow(1.0-smoothstep(0.16,1.0,r),1.65)))
	shadow_mat.albedo_texture=ImageTexture.create_from_image(im)
	dark=mat("172c40",0.36,0.17)
	gold=mat("daa452",0.33,0.34)
	inox=mat("d3dcdb",0.29,0.34)
	var wood=surface(image_part("maple"),"fffbeb",0.62)
	var table=surface(image_part("slate"),"ffffff",0.24)
	table.uv1_scale=Vector3(3.0,2.5,1.0)
	box(self,Vector3(60,0.5,42),Vector3(0,-0.61,0),table)
	ao(self,17,10,Vector3(0.25,-0.354,0.10),0.94)
	create_boards(wood)
	# Back rail for finished packs.
	var back=surface(image_part("maple"),"51423a",0.65)
	back.uv1_scale=Vector3(2,1.1,1)
	timber(self,13,2.25,0.49,0.13,Vector3(0,0.18,-6.14),back)
	box(self,Vector3(25.5,0.13,0.065),Vector3(0,0.05,-3.89),dark)
	box(self,Vector3(25.5,0.022,0.012),Vector3(0,0.14,-3.849),gold)
	crumb_atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/krume.png"))
	bakery_atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/backstube.png"))
	for i in CN.size():
		var pic=bakery_surface([0,1,6,7][i]) if i<4 else image_part(["skin","plain","sponge","kuvertuere","zucker","ton","darm","seife"][i-4])
		var col=surface(pic,["d6d8d1","f9ffff","c9c1b6","afaba2"][i] if i<4 else "ffffff",[1.10,1.25,1.1,1.17,1.1,0.0,2.1,.42,1.5,1.25,.25,.48][i])
		col.vertex_color_use_as_albedo=true
		if i in [4,5]:col.roughness=0.36
		if i==BAUM:col.roughness=.399
		if i==WURST:col.roughness=.33
		if i==SOAP:col.roughness=.29
		skin_img.append(pic)
		bark.append(baked_material(col,i) if i<4 else col)
		var crumb=col
		if i!=BRICK:
			var heart=bakery_surface([4,5,3,4][i]) if i<4 else image_part(["gurke","graphite","sponge","ringe","stollen","","gesicht","minze"][i-4])
			crumb=surface(heart,["e9e5e3","fffef6","e5e1de","c6bdb0"][i] if i<4 else "ffffff",.19 if i in [4,5,WURST,SOAP] else .9)
			crumb.vertex_color_use_as_albedo=true
			if i==SOAP:crumb.roughness=.45
		inside.append(crumb)
		styles.append(mat(ACCENT[i]))
		label.append(make_label(i))
	for c in ["a26532","673217","db9c52","e7bc78","ffe0a2","7aab27","ffb526","ffe053","542a1b","fcf5e6"]:matter.append(mat(c))
	var flake=mat("ffcf0a",.24,.15)
	flake.emission_enabled=true
	flake.emission=Color("fba913")
	flake.emission_energy_multiplier=.72
	matter.append(flake)
	matter.append(mat("fffcf5"))
	# Slots 10 and 11 belong to gold and icing in existing saves.
	for c in ["bd522c","f69489","8ae0c6"]:matter.append(mat(c))
	create_knife()
	tools.append(knife)
	create_hand_saw()
	specialty.build(self)
	create_motor()
	make_plastic()

func profile(theta,k,t):
	var c=cos(theta)
	var s=sin(theta)
	var h=H[k]
	var w=W[k]
	var u=2.0*clampf(t,0.0,1.0)-1.0
	if k<4:
		var r=sqrt(maxf(0.0,1.0-0.987*u*u)) if k==0 else 1.0
		w*=r
		if k==0:h*=0.045+0.955*pow(r,0.75)
		var shoulder=[0.205,0.56,0.52,0.395][k]
		if absf(theta)<=PI*0.5:
			var dome=shoulder+(1-shoulder)*maxf(0.0,c)
			return Vector2(dome*h,s*w)
		var v=(absf(theta)-PI*0.5)/(PI*0.5)
		var bend=[0.145,0.44,0.45,0.32][k]
		var radius=0.11 if k!=0 else 0.165
		if v<bend:
			return Vector2(h*lerpf(shoulder,0.06,v/bend),sign(s)*w*(1.0-0.022*pow(v/bend,2)))
		if v<bend+radius:
			var a=(v-bend)*PI*0.5/radius
			return Vector2(h*0.06*(1.0-sin(a)),sign(s)*w*(0.89+0.088*cos(a)))
		return Vector2(0,sign(s)*w*0.89*(1-v)/(1-bend-radius))
	if k==4:
		var f=1.0-0.44*pow(u,14)
		return Vector2((1+c*f)*w,w*f*s)
	if k==5:
		var f=0.045+0.955*clampf(t*5,0,1)
		var r=h*0.5/cos(fposmod(theta+PI/6,PI/3)-PI/6)
		return Vector2(h*0.5+r*c*f,r*s*f)
	if k==BRICK:
		var edge=1./maxf(absf(c),absf(s))
		return Vector2((1.+c*edge)*h*.5,s*w*edge)
	if k==WURST:
		var f=1.-.065*pow(u,16)
		return Vector2(w*(1.+c*f),s*w*f)
	if k==SOAP:
		# Softly pressed bar with rounded shoulders and a shallow foot.
		var f=sqrt(1.-.39*pow(u,8))
		var shape=pow(pow(c,4)+pow(s,4),-.25)
		return Vector2(h*.5*(1.+c*shape*f),w*s*shape*f)
	if k==BAUM:
		# Six slightly uneven ridges left by the comb on the turning spit.
		var turn=TAU*6*t+.39*sin(12*t+theta)+.16*sin(theta*3)+.21*cos(19*t)
		var ridge=pow(.5-.5*cos(turn+.48*sin(turn)),1.6)
		var radius=w-.184+.159*ridge+.016*sin(7*theta+15*t)+.019*sin(theta*3-18*t)
		return Vector2(w+c*radius,s*radius)
	if k==STOLLEN:
		var taper=sqrt(1.-.91*pow(u,10))
		var z=w*taper*s
		var top=.32+.68*c
		if c>=0.:
			# One flap folds over the other, leaving a sugar-filled seam.
			top-=.176*exp(-pow((s-.46-.076*sin(9*t))/.108,2))+.124*s*smoothstep(0.,.42,c)
		else:top=.32*pow(1.+c,2.7)
		return Vector2(h*(top*taper+.4*(1.-taper)),z)
	# Scrubbing sponge. Follow its perimeter at nearly uniform spacing
	# so that the porous texture and the scouring layer wrap over the sides.
	var d=absf(theta)/PI*(2*w+h)
	var r=0.075
	var z=sign(s)
	if d<w-r:return Vector2(h,d*z)
	if d<w+r:
		var a=(d-w+r)*PI/(4*r)
		return Vector2(h-r+r*cos(a),(w-r+r*sin(a))*z)
	if d<w+h-r:return Vector2(h+w-d,w*z)
	if d<w+h+r:
		var a=(d-w-h+r)*PI/(4*r)
		return Vector2(r-r*sin(a),(w-r+r*cos(a))*z)
	return Vector2(0,(2*w+h-d)*z)

func cut_height(mm):
	return outlines[mm][N>>1][0].y

func item_length(kind,resume_mm=0):
	if kind==6 and resume_mm!=DEFAULT_MM:return SPONGE_MM
	if kind==WURST:return 152
	if kind==SOAP:return 104
	return DEFAULT_MM

func prepare_shape(kind,resume_mm=0):
	type_id=kind
	length_mm=item_length(kind,resume_mm)
	span=length_mm*U
	start_x=-1.80+(DEFAULT_MM-length_mm)*U*0.5
	var key=Vector2i(kind,length_mm)
	if cache.has(key):
		outlines=cache[key][0]
		seeds=cache[key][1]
		seed_offsets=cache[key][2]
		return
	outlines=[]
	seeds=[]
	seed_offsets=PackedInt32Array()
	var h=H[kind]
	var w=W[kind]
	var local=RandomNumberGenerator.new()
	local.seed=85420+kind
	for mm in length_mm+1:
		seed_offsets.append(seeds.size())
		var col=[]
		var t=mm/float(length_mm)
		var x=t*span
		var fade=1.0-0.085*pow(2*t-1,12)
		var shrink=0.024*sin(6.7*t)+0.011*cos(14*t)
		for j in N+1:
			var a=TAU*(float(j)/N-0.5)
			var dir=Vector2(cos(a),sin(a))
			var coords=profile(a,kind,t)
			var y=coords.x
			var z=coords.y
			var uv=Vector2(0.045+0.91*t,0.5+0.485*a/PI)
			if kind==0:
				# Top projection blended with a geodesic around the low shoulder.
				var rad=sqrt(1-0.987*pow(2*t-1,2))
				var vx=(t-0.5)*0.93+0.009*sin(3*a)*rad
				var vy=0.121*sin(a)+0.335*a/PI
				uv=Vector2(0.5+vx,0.50+vy*(0.39+0.61*rad))
			elif kind==3:
				uv=Vector2(0.045+0.88*(0.5+0.47*a/PI),0.06+0.87*t)
			elif kind in [1,2]:
				uv=Vector2(0.04+0.92*t,0.5+0.475*a/PI)
			var dim=skin_img[kind].get_width()-1
			var value=skin_img[kind].get_pixel(int(dim*uv.x),int(dim*uv.y)).g
			var n=noise.get_noise_3d(x*4.4,y*4.4,z*4.4)
			var grain=0.035*n+0.044*(value-0.47)+0.012*sin(t*44.0+5*a)
			var color=Color.WHITE
			if kind<4:
				if kind==0:fade=1.0
				var macro=noise.get_noise_3d(1.55*x,1.55*y,1.55*z)
				var shoulder=smoothstep(h*0.16,h*0.78,y)
				grain=0.029*n+0.073*macro+0.065*(value-0.40)
				if kind in [0,3]:
					grain+=shoulder*(-0.066*(1-smoothstep(0.07,0.32,value))+0.031*(value-0.49))
				elif kind==1:
					grain+=shoulder*(0.037*sin(x*5.7+z*2.7)-0.07*smoothstep(0.54,0.79,value))
				z=z*(fade+shrink)+dir.y*grain+0.023*sin(x*2)
				y=maxf(0.0,y*(1.0+shrink*0.7)+dir.x*grain*clampf(y*2,0,1)-(1.0-fade)*(y-h*0.40))
				var toast=(1.03+0.075*macro+0.028*sin(8*t+a)-0.13*pow(abs(2*t-1),9))
				toast*=0.61+0.39*smoothstep(0,0.31,y)
				var coverage=[1.49,1.16,0.93,1.1][kind]
				var top=1.0-smoothstep(coverage-0.22,coverage+0.32,absf(a)+0.15*macro+0.12*n)
				if kind==0:top*=smoothstep(0.028,0.119,minf(t,1.0-t))
				color=Color(toast,toast,toast,top)
			elif kind==4:
				z+=0.038*sin(x*1.8)+dir.y*(grain+0.026*sin(11*a))
				y=maxf(0,y+dir.x*grain)
			elif kind==5:
				color=Color("ffb116")
				if t<0.043:color=Color("22252d")
				elif t<0.20+0.009*sin(a*6):color=Color("f9d199")
				elif t>0.90:color=Color("ff7491")
				elif t>0.79:
					color=Color("ccd9e5") if mm%5 else Color("69798b")
					z*=1.025
					y=0.63+(y-0.63)*1.025
			elif kind==6:
				if y>h*0.806:color=Color("228145")
				z+=dir.y*grain*0.4
				y=maxf(0,y+dir.x*grain*0.5)
			elif kind==BAUM:
				y=maxf(0.,y+dir.x*n*.016)
				z+=dir.y*n*.016
			elif kind==STOLLEN:
				var crumb=.105*noise.get_noise_3d(x*2.9,y*2.9,z*2.9)+grain*.99
				y=maxf(0.,y+crumb*smoothstep(.04,.5,y))
				z+=dir.y*crumb
			elif kind==WURST:
				var fold=.011*sin(46*a+3*x)*pow(absf(2*t-1),8)+n*.003
				z+=dir.y*fold
				y=maxf(0.,y+dir.x*fold)
			var pos=Vector3(x,y,z)
			col.append([pos,uv,color])
			var chance=0.0
			if kind==2 and abs(a)<2.23:chance=0.32 if abs(a)>1.22 else 0.16
			if kind==1 and abs(a)<1.80 and abs(a)>0.88:chance=0.052
			if chance and local.randf()<chance:
				var angle=clampf(a,-PI*0.5,PI*0.5)
				# The whole loaf owns the tint. A new cut only changes the seed's slice.
				var tint=SEED_COLORS[seeds.size()%SEED_COLORS.size()]
				seeds.append([mm,pos+Vector3(0,cos(angle),sin(angle))*0.005,angle,local.randf_range(-1.55,1.55),local.randf_range(0.55,1.09),tint])
		outlines.append(col)
	cache[key]=[outlines,seeds,seed_offsets]

# Build the bore as a separate inner surface so the hole stays open through
# every slice. Both sides of a cut share the same ring and crumb coordinates.
func bore(mm,k,offset):
	var angle=TAU*(float(k)/N-.5)
	var r=.419+.006*sin(4*angle+mm*.06)
	return Vector3(mm*U-offset,W[BAUM]+r*cos(angle),r*sin(angle))

func ring_face(mm,offset,left):
	var a=mesh_data()
	var rows=[0.,.04,.42,.8,.962,.978,1.]
	for j in rows.size():
		var f=rows[j]
		for k in N+1:
			var outer=outlines[mm][k][0]-Vector3(offset,0,0)
			var p=bore(mm,k,offset).lerp(outer,f)
			var uv=Vector2(.025+.93*f+.009*sin(7*TAU*k/N+mm*.05)*sin(f*PI),.04+.91*k/N+.022*sin(mm*.071))
			var c=Color.WHITE
			if j==0:c=Color("b78c5f")
			if j>=5:c=Color("512b23")
			put(a,p,uv,c)
			if j and k:join(a,(j-1)*(N+1)+k-1,N+1,left)
	return solid(a,inside[BAUM])

# A brick is six hollow cells. The cut faces and tunnel walls share a rim
# so the holes stay open at every thickness, even on a fallen slice.
func brick_surface(depth,left=false,wall=false):
	var a=mesh_data()
	var half=Vector2(H[BRICK]/4.,W[BRICK]/3.)
	const SEG=32
	for row in 2:
		for col in 3:
			var center=Vector2(2*row+1,2*col-2)*half
			var base=a[0].size()
			for k in SEG+1:
				var ray=Vector2.from_angle(TAU*k/SEG)
				var edge=center+half*ray/maxf(absf(ray.x),absf(ray.y))
				var hole=center+ray*.232
				for side in 2:
					var v=hole if wall or side==0 else edge
					var p=Vector3(depth*side if wall else depth,v.x,v.y)
					var uv=Vector2(p.x*.2,k/float(SEG)) if wall else Vector2(.5+v.y*.29,v.x*.55)
					put(a,p,uv,Color("713a2a") if wall else Color.WHITE)
				if k:join(a,base+2*(k-1),2,false if wall else not left)
	return solid(a,inside[BRICK])

func face(mm,offset,left):
	if type_id==BRICK:return brick_surface(mm*U-offset,left)
	if type_id==BAUM:return ring_face(mm,offset,left)
	var a=mesh_data()
	var curve=[0.0001,0.5,0.83,0.902,0.939,0.966,0.982,1.0]
	var tints=[1.0,1.0,1.0,1.0,0.97,0.83,0.61,0.48]
	var center=Vector3(mm*U-offset,(cut_height(mm)+outlines[mm][0][0].y)*0.50,0)
	var loop=outlines[mm]
	var sz=Vector2(2*W[type_id],H[type_id])
	for j in curve.size():
		var f=curve[j]
		for k in N+1:
			var edge=loop[k][0]-Vector3(offset,0,0)
			var blend=f+sin(k*12.23)*0.013*(1.0 if j>1 and j<7 else 0.0)
			var p=center.lerp(edge,blend)
			var uv=Vector2(p.z,-p.y+center.y)/sz
			var patch_scale=[4.93,3.22,3.03,3.77][type_id] if type_id<4 else 2.
			uv=Vector2(p.z,center.y-p.y)/patch_scale+Vector2(0.5+0.033*sin(mm*0.077),0.49+0.068*cos(mm*0.082))
			var c=tints[j]
			var tint=Color(c,c*(1.0 if j<5 else 0.815),c*(1.0 if j<5 else 0.66))
			if type_id==0 and mm in [0,length_mm]:tint=Color(0.91,0.90,0.89,0.0)
			if type_id>=4:
				uv=Vector2(p.z,center.y-p.y)/sz*0.98+Vector2(0.5,0.5)
				tint=Color.WHITE
				if type_id==5 and (j>=6 or mm>0.9*length_mm):tint=loop[k][2]
				if type_id==6 and p.y>H[6]*0.806:tint=Color("228145")
				if type_id==STOLLEN:
					uv=Vector2(p.z,center.y-p.y)/3.48+Vector2(.5+.037*sin(mm*.04),.5+.14*cos(mm*.048))
					if j>=5:tint=Color("ab5c2d") if j==5 or p.y<.24 else Color("ffffff")
					if mm in [0,length_mm]:
						uv=Vector2(.48+p.z*.26,.82-p.y*.27)
						tint=Color.WHITE
			put(a,p,uv,tint)
			if j and k:join(a,(j-1)*(N+1)+k-1,N+1,left)
	var heel=(mm in [0,length_mm] and type_id in [0,4,5,STOLLEN]) or (type_id==5 and mm>0.9*length_mm)
	return solid(a,bark[type_id] if heel else inside[type_id])

func slice_geometry(from_mm,to_mm):
	var key=Vector4i(type_id,length_mm,from_mm,to_mm)
	if slice_meshes.has(key):
		var hit=slice_meshes[key]
		slice_meshes.erase(key)
		slice_meshes[key]=hit
		return hit
	var a=mesh_data()
	for mm in range(from_mm,to_mm+1):
		for j in N+1:
			var u=outlines[mm][j]
			put(a,u[0]-Vector3(from_mm*U,0,0),u[1],u[2])
			if mm>from_mm and j>0:join(a,(mm-from_mm-1)*(N+1)+j-1,N+1,true)
	var mantle=solid(a,bark[type_id])
	var inner
	var grains
	if type_id==BRICK:inner=brick_surface((to_mm-from_mm)*U,false,true)
	if type_id==BAUM:
		var wall=mesh_data()
		for mm in [from_mm,to_mm]:
			for k in N+1:
				put(wall,bore(mm,k,from_mm*U),Vector2(.08+.8*mm/length_mm,.05+.9*k/N),Color("aa744c"))
				if k and mm==to_mm:join(wall,k-1,N+1)
		inner=solid(wall,inside[BAUM])
	if type_id in [1,2]:
		if not seed_model:
			seed_model=SphereMesh.new()
			seed_model.radial_segments=7
			seed_model.rings=3
			seed_model.height=2
			seed_model.radius=1
			var tex=mat("c7baa5")
			tex.vertex_color_use_as_albedo=true
			seed_model.material=tex
		grains=MultiMesh.new()
		grains.mesh=seed_model
		grains.transform_format=MultiMesh.TRANSFORM_3D
		grains.use_colors=true
		var start=seed_offsets[from_mm]
		grains.instance_count=seed_offsets[to_mm]-start
		for i in grains.instance_count:
			var s=seeds[start+i]
			var basis=Basis(Vector3.RIGHT,s[2])*Basis(Vector3.UP,s[3])
			basis=basis*Basis.from_scale(Vector3(0.073,0.022,0.033)*s[4])
			grains.set_instance_transform(i,Transform3D(basis,s[1]-Vector3(from_mm*U,0,0)))
			grains.set_instance_color(i,s[5])
	var result={"shell":mantle,"inner":inner,"grains":grains,
		"left":face(from_mm,from_mm*U,true),"right":face(to_mm,from_mm*U,false)}
	if slice_meshes.size()>=SLICE_LIMIT:slice_meshes.erase(slice_meshes.keys()[0])
	slice_meshes[key]=result
	return result

func part(from_mm,to_mm,p):
	var shape=slice_geometry(from_mm,to_mm)
	var o=node(p)
	var mantle=geo(o,shape.shell,null)
	if shape.inner:geo(o,shape.inner,null)
	if shape.grains:
		var stem=MultiMeshInstance3D.new()
		stem.multimesh=shape.grains
		o.add_child(stem)
	var first=geo(o,shape.left,null)
	var last=geo(o,shape.right,null)
	first.visible=from_mm==0
	last.visible=to_mm==length_mm
	o.position.x=from_mm*U
	return {"obj":o,"shell":mantle,"left":first,"right":last,"a":from_mm,"b":to_mm,"fall":0.0,"speed":0.0}

func create_knife():
	knife=node(self)
	# Serrated steel, beveled tip, dark walnut scales and inlaid rivets.
	var steel=mat("bec6c4",0.26,0.28)
	var blade=mesh_data()
	steel.cull_mode=BaseMaterial3D.CULL_DISABLED
	steel.vertex_color_use_as_albedo=true
	var rows=[[0.0,0.006,1.3],[0.062,0.024,1.45],[0.074,0.027,0.61],[0.334,0.031,0.92],[0.38,0.029,1.1]]
	for side in [-1,1]:
		var start=blade[0].size()
		for i in 289:
			var t=i/288.0
			# The spine rounds down at the nose. All tooth points stay on the cutting plane.
			var tip=maxf(0.,1.-t/.085)
			var height=.05+.33*sqrt(1.-tip*tip)
			var z=-2.88+t*5.56
			for r in 5:
				var pt=rows[r]
				var tooth=.024*sqrt(1.-pow((i%8)/4.-1.,2.)) if r==0 else 0.
				var shine=pt[2]*(0.86+0.2*sin(12*t)+0.28*sin(3*t))
				var y=pt[0]*height/.38+tooth
				put(blade,Vector3(pt[1]*side,y,z),Vector2(t,r*0.2),Color(shine,shine,shine))
				if r and i:join(blade,start+(i-1)*5+r-1,5,side>0)
	# Close the two faces with a strip following the same curved spine.
	var edge_start=blade[0].size()
	for i in 289:
		var top=blade[0][i*5+4]
		put(blade,top,Vector2(0,i/288.))
		put(blade,Vector3(-top.x,top.y,top.z),Vector2(1,i/288.))
		if i:join(blade,edge_start+(i-1)*2,2)
	geo(knife,solid(blade,steel),null)
	cylinder(knife,0.21,0.21,Vector3(0,0.225,2.67),inox,"z")
	var handle=surface(image_part("maple"),"604332",0.36)
	cylinder(knife,0.183,1.52,Vector3(0,0.241,3.54),handle,"z")
	ellipsoid(knife,Vector3(0.186,0.19,0.17),Vector3(0,0.24,4.30),handle)
	for q in [2.86,4.15]:
		cylinder(knife,0.186,0.046,Vector3(0,0.24,q),gold,"z")
	for q in [3.05,3.51,3.94]:
		cylinder(knife,0.038,0.382,Vector3(0,0.24,q),inox,"x",16)

func bar(p,y1,z1,y2,z2,w,m):
	var length=Vector2(y2-y1,z2-z1).length()
	var o=box(p,Vector3(w,w,length+w*0.4),Vector3(0,(y1+y2)*0.5,(z1+z2)*0.5),m)
	o.rotation.x=-atan2(y2-y1,z2-z1)

func create_hand_saw():
	var saw=node(self)
	tools.append(saw)
	var enamel=mat("db4219",0.31,0.07)
	var steel=mat("d3e2ea",0.32,0.24)
	steel.cull_mode=BaseMaterial3D.CULL_DISABLED
	steel.vertex_color_use_as_albedo=true
	var m=mesh_data()
	for side in [-1,1]:
		var start=m[0].size()
		for i in 83:
			var u=i/82.0
			var z=lerpf(-2.87,2.95,u)
			var h=0.39+u*0.60
			for j in 4:
				var v=[0.107*(i%2),0.14,h-0.045,h][j]
				var b=[1.49,0.66,1.08,1.31][j]*(1.0+0.12*cos(u*18))
				put(m,Vector3(side*(0.012 if j==0 else 0.042),v,z),Vector2(u,j/3.0),Color(b,b,b))
				if i and j:join(m,start+(i-1)*4+j-1,4,side>0)
	geo(saw,solid(m,steel),null)
	bar(saw,0.40,-2.85,0.98,2.94,0.085,steel)
	bar(saw,0.21,2.83,1.02,2.94,0.26,enamel)
	bar(saw,1.02,2.94,1.02,3.83,0.225,enamel)
	bar(saw,0.20,2.82,0.12,3.51,0.2,enamel)
	var grip=cylinder(saw,0.153,0.92,Vector3(0,0.56,3.68),dark)
	grip.rotation.x=0.335
	for j in 6:
		var mid=0.245+j*0.123
		var ridge=cylinder(saw,0.158,0.039,Vector3(0,mid,3.49+mid*0.35),mat("324656",0.67))
		ridge.rotation.x=0.335
	for y in [0.12,1.02]:
		ellipsoid(saw,Vector3(0.165,0.176,0.175),Vector3(0,y,3.52 if y<0.5 else 3.84),enamel)
	for y in [0.36,0.61,0.86]:
		cylinder(saw,0.054,0.282,Vector3(0,y,2.86),gold,"x")

func create_motor():
	machine_base=node(self)
	box(machine_base,Vector3(6.2,0.32,0.4),Vector3(0.56,0.172,-2.14),dark)
	cylinder(machine_base,0.081,6.32,Vector3(0.56,0.45,-2.1),inox,"x")
	for x in [-2.46,3.58]:
		box(machine_base,Vector3(0.28,0.66,0.58),Vector3(x,0.33,-2.14),dark)
		cylinder(machine_base,0.092,0.06,Vector3(x,0.48,-1.84),gold,"z")
	press=node(machine_base)
	box(press,Vector3(0.6,1.24,0.56),Vector3(0,0.73,-2.1),inox)
	box(press,Vector3(0.69,0.71,0.85),Vector3(0,1.55,-2.02),dark)
	wheel=node(press)
	cylinder(wheel,1.695,0.065,Vector3.ZERO,inox,"x",80)
	cylinder(wheel,1.56,0.09,Vector3.ZERO,mat("7c8784",0.32,0.5),"x",80)
	cylinder(wheel,0.38,0.22,Vector3.ZERO,dark,"x")
	for j in 6:
		cylinder(wheel,0.069,0.24,Vector3(0,cos(j*TAU/6)*0.28,sin(j*TAU/6)*0.28),gold,"x")
	var hood=mesh_data()
	for j in 65:
		var a=PI*j/64.0
		for i in 4:
			var r=1.78 if i==1 or i==2 else 1.33
			put(hood,Vector3(-0.15 if i<2 else 0.15,sin(a)*r,-cos(a)*r),Vector2(i/3.0,j/64.0))
			if i and j:join(hood,(j-1)*4+i-1,4)
	var m=dark.duplicate()
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	guard=geo(press,solid(hood,m),null)
	slide_arm=box(press,Vector3(0.13,0.12,1),Vector3(-0.19,1.66,0),dark)
	# Two slim parallel discs and separate enamel guards on a common spindle.
	twin_wheel=wheel.duplicate()
	press.add_child(twin_wheel)
	twin_wheel.scale.x=.65
	twin_guard=guard.duplicate()
	press.add_child(twin_guard)
	twin_guard.scale.x=.48
	var enamel=mat("ed8a24",.32,.16)
	enamel.cull_mode=BaseMaterial3D.CULL_DISABLED
	twin_guard.material_override=enamel
	twin_trim=node(guard)
	var band=geo(twin_trim,guard.mesh,enamel)
	band.scale=Vector3(.51,1.008,1.008)
	cylinder(twin_trim,.176,.38,Vector3(-.39,0,0),enamel,"x")
	cylinder(twin_trim,.083,.08,Vector3(-.61,0,0),dark,"x",6)
	twin_guard.hide()
	twin_wheel.hide()
	twin_trim.hide()
	machine_base.visible=false

func make_label(id):
	var vp=SubViewport.new()
	vp.size=Vector2i(576,404)
	vp.disable_3d=true
	add_child(vp)
	vp.transparent_bg=true
	var stamp=preload("res://stamp.gd").new()
	stamp.round_seal=id==0
	stamp.book=serif
	stamp.plain=makefont(["Helvetica Neue","Arial"],true)
	stamp.title=DE[id]
	stamp.stripe=Color(ACCENT[id])
	vp.add_child(stamp)
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	var m=mat("ffffff",0.47)
	m.albedo_texture=vp.get_texture()
	if id==0:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold=0.46
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m

func make_plastic():
	var sh=Shader.new()
	sh.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 r=reflect(-VIEW,n);
	float x=UV.x;
	float y=UV.y;
	float border=smoothstep(.22,.49,abs(x-.5));
	float ripple=sin(x*42.+sin(y*11.+x*3.)*2.+3.*sin(x*18.+y*4.));
	float crease=pow(abs(ripple),53.)*(.016+.135*border);
	float shine=pow(max(0.,dot(r,normalize(vec3(-.43,.68,.62)))),26.);
	float strip=pow(max(0.,1.-abs(r.y-.5+r.x*.16)*2.1),8.);
	float grazing=pow(1.-abs(dot(n,VIEW)),3.);
	float s=crease+shine*.37+strip*.24+grazing*.17;
	float a=abs(y);
	float edge=smoothstep(.02,.05,x)*(1.-smoothstep(.95,.98,x));
	float band=smoothstep(1.48,1.5,a)*edge;
	float trim=(1.-smoothstep(.009,.028,abs(a-1.43)))*edge;
	vec3 bronze=mix(vec3(.29,.103,.029),vec3(.62,.27,.078),.5+.25*ripple+.22*sin(y*13.));
	ALBEDO=mix(mix(vec3(.82,.88,.92),bronze,band),vec3(.89,.6,.22),trim)+vec3(s);
	ALPHA=clamp(.028+s+.79*band+.66*trim,.038,.91);
}
"""
	plastic=ShaderMaterial.new()
	plastic.shader=sh

func wrap_point(k,t,a,f):
	var q=profile(a,k,t)
	var mid=Vector2(H[k]*0.5,0)
	if k==BAUM:q=mid+Vector2(cos(a),sin(a))*W[k]
	if k in [0,4,5,STOLLEN,WURST,SOAP]:
		# Gradually gather the sleeve over its ends, keeping room for the shoulders.
		var r=profile(a,k,clampf(t,0.12,0.88))
		if k==0:mid.x=profile(0,k,clampf(t,0.12,0.88)).x*0.5
		if t<0.12 or t>0.88:q=r
	# The taut sleeve bridges the Stollen fold instead of dipping into it.
	if k==STOLLEN and cos(a)>0.:
		q.x=H[k]*(.32+.68*cos(a)+(.022-.115*sin(a))*smoothstep(0.,.42,cos(a)))
	return mid+(q-mid)*f

const BAG_ROWS=81
func wrap_geometry(kind):
	var a=mesh_data()
	var rows=BAG_ROWS
	var segs=116
	for i in rows:
		var step=(i-4.0)/(rows-13.0)
		var x=step*span
		var b=smoothstep(0.31,0.54,absf(step-0.5))
		var pinch=1.0
		if i<4:pinch=[1.007,1.014,1.01,0.998][i]
		if i>rows-9:pinch=[0.99,0.85,0.58,0.34,0.15,0.14,0.28,0.45][i-(rows-8)]
		for j in segs+1:
			var t=TAU*(j/float(segs)-0.5)
			var fold=0.024*sin(15*t+3.0*step)+0.011*cos(24*x+4*t)
			fold+=0.073*b*sin(14*t+x*10)+0.012*sin(t*9+x*8)
			var q=wrap_point(kind,1-step,t,pinch*(1.088+fold*0.57))
			var over=(0.16*sin(t*3)+0.085*cos(t*7)) if i==rows-1 else 0.0
			var pos=Vector3(span-x-over-maxf(0,(i-rows+7)*0.061),maxf(0.011,q.x),q.y)
			put(a,pos,Vector2(step,t))
			if i and j:join(a,(i-1)*(segs+1)+j-1,segs+1,true)
	var endfilm=mesh_data()
	for j in segs+1:
		var t=TAU*(j/float(segs)-0.5)
		for s in [0.002,1.0]:
			var q=wrap_point(kind,1,t,s*1.10)
			put(endfilm,Vector3(span*(1.0+4.0/(rows-13.0))+sin(7*t)*0.016,q.x,q.y),Vector2(s,t))
		if j:join(endfilm,(j-1)*2,2)
	return [solid(a,plastic),solid(endfilm,plastic)]

func bag(p,kind):
	var key=Vector2i(kind,length_mm)
	if not bag_meshes.has(key):bag_meshes[key]=wrap_geometry(kind)
	var shapes=bag_meshes[key]
	var root=node(p)
	geo(root,shapes[0],null).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish=node(root)
	geo(finish,shapes[1],null).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var clip=node(finish,Vector3(-0.61+(DEFAULT_MM-length_mm)*U*5.0/(BAG_ROWS-13.),wrap_point(kind,0,0,0).x,0))
	cylinder(clip,0.212,0.102,Vector3.ZERO,styles[kind],"x",14)
	box(clip,Vector3(0.21,0.40,0.11),Vector3(0,0.21,0.13),styles[kind])
	box(clip,Vector3(0.17,0.035,0.095),Vector3(0,0.28,0.121),gold)
	finish.visible=false
	return [root,finish]

func tag_point(kind,t,angle):
	var q=wrap_point(kind,t,angle,1.123)
	return Vector3(span*t,q.x,q.y)

func make_sticker(p,kind,shift,label_id):
	var patch=mesh_data()
	for j in 35:
		var t=j/34.0
		var angle=lerpf(0.09,1.08,t)+shift.y
		if kind==0:angle=lerpf(0.32,1.01,t)+shift.y
		for i in 29:
			var u=i/28.0
			var z=0.5+shift.x+(u-0.5)*(0.274 if kind==0 else (0.32 if kind in [6,SOAP] else 0.248))
			put(patch,tag_point(kind,z,angle),Vector2(u,t))
			if i and j:join(patch,(j-1)*29+i-1,29,true)
	var sticker=geo(p,solid(patch,label[label_id]),null)
	sticker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
