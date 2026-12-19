extends SceneTree
func _initialize():
	for name in ["maple","slate","flour","toast","open","fine","skin","gurke","graphite","sponge","plain"]:
		var pixels=FileAccess.get_file_as_bytes(ProjectSettings.globalize_path("res://../local/")+name+".rgb")
		var im=Image.create_from_data(1024,1024,false,Image.FORMAT_RGB8,pixels)
		im.save_webp("res://art/"+name+".webp",true,0.93)
	quit()
