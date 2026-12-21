extends SceneTree
func _initialize():
	render.call_deferred()

func render():
	var vp=SubViewport.new()
	vp.size=Vector2i(528,300)
	vp.transparent_bg=true
	vp.own_world_3d=true
	vp.msaa_3d=Viewport.MSAA_4X
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var scene=load("res://bakery.gd").new()
	vp.add_child(scene)
	var args=OS.get_cmdline_user_args()
	var cutters="cutters" in args or "knife" in args
	var boards_only="boards" in args
	var only=scene.GOLD_BOARD if "gold" in args else (scene.MIRROR if "mirror" in args else -1)
	for name in ([] if only>=0 or cutters or boards_only else ["walnut"]):
		var pixels=FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://../local/")+name+".rgb")
		var im=Image.create_from_data(1536,832,false,Image.FORMAT_RGB8,pixels)
		im.save_webp("res://art/"+name+".webp",false,0.93)
	scene.create_space()
	for n in scene.get_children():
		if n is Node3D and not (n is Camera3D or n is Light3D):n.hide()
	for id in ([] if only>=0 or cutters or boards_only else range(4,7)):
		scene.prepare_shape(id)
		var parent=scene.node(scene,Vector3(-scene.span*0.5,-scene.H[id]*0.5,0))
		scene.part(0,scene.length_mm,parent)
		scene.camera.position=Vector3(-6,6.1,13)
		scene.camera.look_at(Vector3.ZERO)
		scene.camera.fov=12.8 if id!=6 else 12.1
		await snap(vp,"tray%d"%id)
		parent.queue_free()
	for id in (0 if only>=0 or boards_only else scene.tools.size()):
		if "knife" in args:
			if id!=0:continue
		elif cutters and id<scene.KATANA:continue
		if "katana" in args and id!=scene.KATANA:continue
		var parent=scene.tools[id]
		parent.show()
		scene.camera.position=Vector3(-12,5,4)
		scene.camera.look_at(Vector3(0,0.51,0.55))
		scene.camera.fov=20.7
		if id>=scene.KATANA:
			scene.camera.position=Vector3(-9,9,6)
			scene.camera.look_at(Vector3(0.,.3,.24) if id==scene.KATANA else Vector3(0.,.5,.68))
			scene.camera.fov=21. if id==scene.KATANA else 23.
		await snap(vp,"tool%d"%id)
		parent.hide()
	for id in (0 if cutters else scene.boards.size()):
		if only>=0 and id!=only:continue
		scene.select_board(id)
		scene.garland.hide()
		scene.camera.position=Vector3(-4,12,15)
		scene.camera.look_at(Vector3.ZERO)
		scene.camera.fov=23
		await snap(vp,"board%d"%id)
	quit()

func snap(vp,key):
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var pic=vp.get_texture().get_image()
	print("RENDER ",key," ",pic.get_used_rect())
	pic.save_webp("res://art/%s.webp"%key,false,0.95)
