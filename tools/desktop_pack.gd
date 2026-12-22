extends SceneTree
# Keep the original art and audio bytes: the game decodes them via FileAccess.
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=2 or not build(args[0],args[1]):
		quit(1)
		return
	quit()

func build(out,source):
	var pack=PCKPacker.new()
	if pack.pck_start(out.path_join("Brotzeit.pck"))!=OK:return false
	var count=0
	for dir in ["res://","res://art","res://audio"]:
		for file in DirAccess.get_files_at(dir):
			if file=="verify.gd":continue
			if file.get_extension() not in ["godot","gd","tscn","gdshader","png","webp","wav"]:continue
			var path=dir.path_join(file)
			if pack.add_file(path,path)!=OK:return false
			count+=1
	# Release runtimes read the global class list even for a project with no
	# class_name declarations. Generate only this metadata, never copy editor state.
	var cache=ConfigFile.new()
	cache.set_value("","list",ProjectSettings.get_global_class_list())
	var class_file=out.path_join("global_script_class_cache.cfg")
	if cache.save(class_file)!=OK:return false
	if pack.add_file("res://.godot/global_script_class_cache.cfg",class_file)!=OK:return false
	var font_path=source.path_join("NotoSansSC.ttf")
	if pack.add_file("res://fonts/NotoSansSC.ttf",font_path)!=OK:return false
	if pack.flush()!=OK:return false
	print("Packed ",count," game files and Noto Sans SC")
	var notes=FileAccess.open(out.path_join("GODOT_LICENSES.txt"),FileAccess.WRITE)
	if not notes:return false
	notes.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		notes.store_line("\n"+component.name)
		for part in component.parts:
			notes.store_line("Files: "+", ".join(part.files))
			for author in part.copyright:notes.store_line(author)
			notes.store_line("License: "+part.license)
	var licenses=Engine.get_license_info()
	for key in licenses:
		notes.store_line("\n"+key+"\n"+licenses[key])
	notes.close()
	return true
