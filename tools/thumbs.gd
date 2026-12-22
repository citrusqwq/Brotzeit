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
	scene.create_space()
	for n in scene.get_children():
		if n is Node3D and not (n is Camera3D or n is Light3D):n.hide()
	var cakes="cakes" in OS.get_cmdline_user_args()
	var items=[scene.BAUM,scene.STOLLEN] if cakes else range(4)
	if "supplies" in OS.get_cmdline_user_args():items=[scene.BRICK,scene.WURST,scene.SOAP]
	for id in items:
		scene.prepare_shape(id)
		var parent=scene.node(scene,Vector3(-scene.span*0.5,-scene.H[id]*0.5,0))
		scene.part(0,scene.length_mm,parent)
		scene.camera.position=Vector3(-10,6,11) if cakes or id in [scene.WURST,scene.BRICK] else Vector3(-6,6.1,13)
		scene.camera.look_at(Vector3.ZERO)
		scene.camera.fov=13.6 if id==0 else (10.4 if id==scene.SOAP else 14.8)
		for i in 3:await process_frame
		await RenderingServer.frame_post_draw
		var pic=vp.get_texture().get_image()
		print("RENDER ",id," ",pic.get_used_rect())
		pic.save_webp("res://art/tray%d.webp"%id,false,0.94)
		parent.queue_free()
	quit()
