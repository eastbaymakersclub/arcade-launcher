extends SceneTree

var failed := false

func _initialize():
	call_deferred("run")

func check(condition: bool, message: String):
	if not condition:
		failed = true
		push_error(message)

func key(code: Key, down: bool):
	var event := InputEventKey.new()
	event.pressed = down
	event.keycode = code
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	# The test never opens a browser or launches an installed application.
	var menu = load("res://main.tscn").instantiate()
	menu.games_dir = "user://no-apps"
	menu.web_root = ""
	menu.proof = true
	root.add_child(menu)
	await create_timer(0.45).timeout
	var ids: Array = menu.games.map(func(game): return game.id)
	var imported := ResourceLoader.exists("res://games/derby/cabinet.tscn")
	check("sprint" in ids and ("derby" in ids)==imported, "Incorrect game discovery")
	check(not "snake" in ids, "Disabled browser titles must not appear")
	var original := root.size
	for id in ["sprint","derby","sprint"]:
		if not id in ids: continue
		menu.choose(ids.find(id),true)
		key(KEY_ENTER,true)
		key(KEY_ENTER,false)
		await create_timer(0.4).timeout
		var game = menu.active_game
		if not is_instance_valid(game):
			push_error("Unable to launch "+id)
			quit(1)
			return
		check(game.embedded and not menu.visible and root.size==original, "Window changed")
		key(KEY_ENTER,true)
		key(KEY_ENTER,false)
		await process_frame
		if id=="derby":
			check(game.game.mode=="countdown","Race did not start")
			check(game.screen.size==Vector2i((menu.DESIGN*menu.scale).round()),"Mask changed")
		else:
			check(game.state==game.RUNNING, "Sample did not start")
		key(KEY_ESCAPE,true)
		if id=="derby": game._process(2.1)
		key(KEY_ESCAPE,false)
		await create_timer(0.2).timeout
		check(menu.visible and menu.active_game==null and menu.armed,"Game return failed")
		check(root.size==original,"Window size changed on return")
	menu.games = []
	for i in 7:
		menu.games.append({"id":str(i)})
	menu.selected = 6
	menu.move_at = 0.0
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	menu._input(stick)
	menu.move_at = 0.0
	menu._input(stick)
	check(menu.selected==0 and menu.cart_index(2)==0,"Joystick wrap or debounce failed")
	menu.load_library()
	if not failed: print("PASS  Available games ",ids,", launches, returns, layout and joystick navigation")
	quit(1 if failed else 0)
