extends SceneTree
# Bake one still with the game's own meshes, materials, lights and shadows.
var bench=preload("res://bakery.gd").new()

func _initialize():
	render.call_deferred()

func render():
	var vp=SubViewport.new()
	vp.size=Vector2i(2560,1600)
	vp.own_world_3d=true
	vp.msaa_3d=root.msaa_3d
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	vp.add_child(bench)
	bench.create_space(false)
	for tool in bench.tools:tool.hide()
	bench.knife.show()
	bench.prepare_shape(0)
	var camera=bench.camera
	camera.position=Vector3(-3.85,9.5,12.05)
	camera.look_at(Vector3.ZERO)
	camera.position-=camera.basis.x*3.18
	camera.fov=31.
	loaf()
	# Lay the knife on its side with the handle and tip resting on the board.
	var flat=Basis(Vector3.DOWN,Vector3.FORWARD,Vector3.RIGHT)
	bench.knife.basis=Basis(Vector3.UP,-.036)*Basis(Vector3.BACK,.028)*flat
	bench.knife.position=Vector3(-2.18,.114,2.38)
	bench.ao(bench,9.,.73,Vector3(-1.36,.013,2.22),.48).rotation.y=-.036
	crumbs()
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	var pic=vp.get_texture().get_image()
	pic.convert(Image.FORMAT_RGB8)
	var result=pic.save_webp("res://art/title_scene.webp",true,.90)
	print("Title still ",pic.get_size()," ",error_string(result))
	quit(0 if result==OK else 1)

func loaf():
	var parent=bench.node(bench,Vector3(.35,0,-.55))
	parent.rotation.y=.78
	bench.ao(parent,6.6,7.26,Vector3(.34,.013,0),.78)
	var offset=0.
	var split=87
	var half=bench.part(split,bench.length_mm,parent)
	half.obj.position=Vector3.ZERO
	half.left.show()
	for angle in [.028,.052,.086]:
		var piece=bench.part(split-12,split,parent)
		offset-=12*bench.U+.123
		piece.obj.position.x=offset
		piece.obj.rotation.z=-angle
		piece.obj.position.y=12*bench.U*sin(angle)
		piece.left.show()
		piece.right.show()
		split-=12
	var loose=bench.part(split-12,split,bench)
	loose.obj.position=Vector3(-2.96,12*bench.U,1.46)
	loose.obj.basis=Basis(Vector3.UP,1.65)*Basis(Vector3.BACK,-PI/2.)
	loose.left.show()
	loose.right.show()
	bench.ao(bench,5.2,2.1,Vector3(-2.87,.013,.78),.65).rotation.y=.08

func crumbs():
	var rng=RandomNumberGenerator.new()
	rng.seed=1608
	var chip=BoxMesh.new()
	for i in 210:
		var pos=Vector3(rng.randf_range(-4.65,4.1),.012,rng.randf_range(-2.38,2.12))
		var flake=bench.geo(bench,chip,bench.matter[rng.randi_range(0,4)],pos)
		flake.scale=Vector3(1.3,.65,1.)*rng.randf_range(.012,.053)
		flake.rotation.y=rng.randf_range(0,TAU)
