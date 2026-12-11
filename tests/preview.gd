extends SceneTree

func _initialize():
	call_deferred("render")

func render():
	var menu = load("res://main.tscn").instantiate()
	menu.web_root = ""
	menu.games_dir = "user://no-apps"
	menu.proof = true
	root.add_child(menu)
	await create_timer(0.45).timeout
	for i in menu.games.size():
		menu.choose(i,true)
		menu.change = 0
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var size := Vector2i((menu.DESIGN*menu.scale).round())
		img = img.get_region(Rect2i(Vector2i.ZERO,size))
		img.resize(1080,838,Image.INTERPOLATE_LANCZOS)
		img.save_png(OS.get_environment("PREVIEW_DIR").path_join(menu.games[i].id+".png"))
	quit()
