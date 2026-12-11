extends Node2D

const PANEL := Vector2(2160,1675)
const DESIGN := Vector2(1080,838)
const INK := Color("0d1029")
const LIGHT := Color("fff5d7")
const GOLD := Color("ffce42")
const CYAN := Color("51eddd")
const MUTED := Color("b3b9dd")
const FACE := preload("res://mascots.gd")
var art = FACE.new()
var title_font := SystemFont.new()
var regular := SystemFont.new()
var heavy := SystemFont.new()
var mono := SystemFont.new()
var games: Array = []
var games_dir := OS.get_environment("ARCADE_GAMES_DIR")
var web_root := OS.get_environment("ARCADE_WEB_ROOT")
var web_helper := ProjectSettings.globalize_path("res://").path_join("../web.rb").simplify_path()
var selected := 0
var clock := 0.0
var idle := 0.0
var change := 0.0
var move_at := 0.0
var stick := {}
var child := -1
var active_game: Node = null
var previous_mute := false
var previous_fps := 60
var cabinet_mode := false
var resize_check := 0.0
var fullscreen_retries := 0
var launched_at := 0
var armed := false
var error_time := 0.0
var sound := AudioStreamPlayer.new()
var pip := {}
var next_draw := 0.0
var proof := false
var deck := Rect2(36,111,1008,416)
var scene_sky := GradientTexture2D.new()

func _ready():
	cabinet_mode = "--fullscreen" in OS.get_cmdline_args() or get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] or OS.get_environment("EAST_BAY_CABINET")=="1"
	title_font.font_names = PackedStringArray(["Impact","DIN Condensed","DejaVu Sans Condensed","Helvetica Neue"])
	heavy.font_names = PackedStringArray(["Avenir Next","Helvetica Neue"])
	heavy.font_weight = 900
	regular.font_names = PackedStringArray(["Avenir Next","Helvetica Neue"])
	regular.font_weight = 650
	mono.font_names = PackedStringArray(["Menlo","Monaco"])
	mono.font_weight = 700
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("1b1757"),Color("58207e"),Color("dc4177"),Color("ff9952")])
	gradient.offsets = PackedFloat32Array([0,0.42,0.78,1])
	scene_sky.gradient = gradient
	scene_sky.fill_from = Vector2.ZERO
	scene_sky.fill_to = Vector2.DOWN
	load_library()
	add_child(sound)
	sound.volume_db = -12.0
	pip.move = tone([440,659],0.055)
	pip.go = tone([392,523,659,784,1046],0.059)
	pip.back = tone([659,523,392],0.06)
	get_window().size_changed.connect(resize)
	resize()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if cabinet_mode else Input.MOUSE_MODE_VISIBLE
	print("ARCADE ready ",games.size()," games, joysticks ",Input.get_connected_joypads())
	for pad in Input.get_connected_joypads(): print("ARCADE control ",Input.get_joy_name(pad))
	get_window().grab_focus()


func load_library():
	var keep: String = games[selected].id if games.size() else ""
	var entries = JSON.parse_string(FileAccess.get_file_as_string("res://library.json"))
	var next: Array = []
	if entries is Array:
		for item in entries:
			if not (item is Dictionary) or not item.has_all(["id","title","label","tag","color","glow"]):
				push_warning("Skipping an incomplete game entry.")
				continue
			if item.has("scene") and item.scene is String and item.scene.begins_with("res://") and ResourceLoader.exists(item.scene):
				next.append(item)
			elif item.has("web") and OS.get_name()=="macOS" and web_root!="" and FileAccess.file_exists(web_root.path_join("index.html")) and FileAccess.file_exists(web_helper):
				next.append(item)
	if next.is_empty():
		push_warning("No available entries in library.json. Starting with the bundled game.")
		next.append({"id":"sprint","title":"Signal Sprint","label":"TIMING CHALLENGE","tag":"Hit the mark. Keep the streak.","color":"ffce42","glow":"963de8","scene":"res://examples/sprint/sprint.tscn","return_hint":"Button 2 or Esc returns to the menu"})
	games = next
	var base := games_dir
	if base.is_empty() and OS.get_name()=="macOS":
		base = OS.get_environment("HOME").path_join("Arcade/Games")
	for file in DirAccess.get_directories_at(base) if not base.is_empty() and DirAccess.dir_exists_absolute(base) and OS.get_name()=="macOS" else []:
		if not file.ends_with(".app") or file.begins_with("."): continue
		var icon := base.path_join(file.get_basename()+".png")
		var cart := {"id":file,"title":file.get_basename(),"label":"CLUB ORIGINAL","tag":"Made at East Bay Makers Club.","color":"54ebdd","glow":"27b1d4","extra":base.path_join(file),"return_hint":"Quit the game to return to the menu"}
		if FileAccess.file_exists(icon):
			var im := Image.load_from_file(icon)
			if im!=null and not im.is_empty():
				im.resize(420,320,Image.INTERPOLATE_LANCZOS)
				cart.icon = ImageTexture.create_from_image(im)
		games.append(cart)
	selected = 0
	for i in games.size():
		if games[i].id==keep: selected = i

func resize():
	var avail := Vector2(get_window().size)
	var used := (PANEL*minf(1.0,minf(avail.x/PANEL.x,avail.y/PANEL.y))).round()
	scale = used/DESIGN
	get_window().oversampling_override = maxf(1.0,scale.x)
	print("ARCADE window=",avail," active=",used)
	resize_check = 1.3
	queue_redraw()

func check_display(dt: float):
	if not cabinet_mode or child>0: return
	resize_check -= dt
	if resize_check>0.0: return
	resize_check = 2.5
	var win := get_window()
	var expected := DisplayServer.screen_get_size(win.current_screen)
	if win.size==expected and win.position==DisplayServer.screen_get_position(win.current_screen):
		fullscreen_retries = 0
		return
	if win.mode==Window.MODE_WINDOWED and win.has_focus() and fullscreen_retries<2:
		fullscreen_retries += 1
		print("ARCADE restoring fullscreen from ",win.size," at ",win.position," to ",expected)
		win.mode = Window.MODE_FULLSCREEN

func tone(notes: Array,duration: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var n := int(22050*duration)
	for note in notes:
		for i in n:
			var phase: float = float(i)*note/22050.0
			var v := 1.0 if fmod(phase,1.0)<0.35 else -1.0
			var env := minf(1.0,i/40.0)*pow(1.0-float(i)/n,1.2)
			data.append(int(48*v*env)&255)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = 22050
	wav.data = data
	return wav

func play(key: String):
	if proof: return
	sound.stream = pip[key]
	sound.play()

func choose(which: int, auto := false):
	selected = posmod(which,games.size())
	change = 1.0
	if not auto:
		play("move")
		idle = 0
	error_time = 0
	queue_redraw()

func activate():
	if child>0 or active_game!=null or not armed: return
	armed = false
	var item: Dictionary = games[selected]
	play("go")
	idle = 0
	launched_at = Time.get_ticks_msec()
	if item.has("scene"):
		var scene := load(item.scene) as PackedScene
		if scene==null:
			error_time = 4
			return
		previous_mute = AudioServer.is_bus_mute(0)
		previous_fps = Engine.max_fps
		active_game = scene.instantiate()
		if not active_game.has_signal("return_requested") or not "embedded" in active_game:
			push_warning("Game needs an embedded property and a return_requested signal.")
			active_game.free()
			active_game = null
			error_time = 4
			return
		active_game.set("embedded",true)
		active_game.connect("return_requested",end_game,CONNECT_DEFERRED|CONNECT_ONE_SHOT)
		hide()
		set_process_input(false)
		get_window().add_child(active_game)
		print("ARCADE in-window ",item.id," ",get_window().size," position=",get_window().position)
		return
	elif item.has("web"):
		child = OS.create_process("/usr/bin/ruby",[web_helper,item.web])
	else:
		child = OS.create_process("/usr/bin/open",["-W","-n",item.extra])
	print("ARCADE launch ",item.id," pid=",child)
	if child<=0: error_time = 4
	queue_redraw()

func end_game():
	if not is_instance_valid(active_game): return
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if cabinet_mode else Input.MOUSE_MODE_VISIBLE
	get_window().remove_child(active_game)
	active_game.queue_free()
	active_game = null
	AudioServer.set_bus_mute(0,previous_mute)
	Engine.max_fps = previous_fps
	OS.low_processor_usage_mode = false
	stick.clear()
	armed = false
	idle = 0
	show()
	set_process(true)
	set_process_input(true)
	resize()
	play("back")
	print("ARCADE returned to menu")

func _process(dt):
	check_display(dt)
	if active_game!=null: return
	clock += dt
	if child>0:
		if clock<next_draw: return
		next_draw = clock+0.15
		if OS.is_process_running(child):
			return
		print("ARCADE returned from ",games[selected].id)
		if Time.get_ticks_msec()-launched_at<1200: error_time = 4
		child = -1
		idle = 0.0
		stick.clear()
		get_window().grab_focus()
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if cabinet_mode else Input.MOUSE_MODE_VISIBLE
		load_library()
		play("back")
		queue_redraw()
	# Rescan while the menu is idle, keeping the selected game by ID.
	if int(clock/10.0)!=int((clock-dt)/10.0): load_library()
	if not armed:
		var down := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_KP_ENTER)
		for id in Input.get_connected_joypads():
			down = down or Input.is_joy_button_pressed(id,JOY_BUTTON_A) or Input.is_joy_button_pressed(id,JOY_BUTTON_B)
		armed = not down and clock>0.28
	idle += dt
	if games.size()>1 and idle>27.0:
		choose(selected+1,true)
		idle = 20.0
	change = maxf(0,change-dt*3.4)
	error_time = maxf(0,error_time-dt)
	if clock>=next_draw:
		next_draw = clock+1.0/36.0
		queue_redraw()

func _input(e):
	if child>0 or not armed: return
	var step := 0
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_LEFT,KEY_UP,KEY_A,KEY_W: step = -1
			KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S: step = 1
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_J: activate()
			KEY_R: load_library()
	elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var key: int = e.device*10+e.axis
		if absf(e.axis_value)<0.35: stick[key] = 0
		elif absf(e.axis_value)>0.64 and stick.get(key,0)!=signf(e.axis_value):
			stick[key] = signf(e.axis_value)
			step = int(signf(e.axis_value))
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP: step = -1
			JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN: step = 1
			JOY_BUTTON_A,JOY_BUTTON_START: activate()
			JOY_BUTTON_B: step = 1
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		var point := get_local_mouse_position()
		if deck.has_point(point): activate()
		else:
			for slot in mini(5,games.size()):
				var idx := cart_index(slot)
				var y := 553 if idx==selected else 561
				if Rect2(slot_x(slot),y,192,164).has_point(point):
					if idx==selected: activate()
					else: choose(idx)
					break
	if step and clock>=move_at:
		move_at = clock+0.15
		choose(selected+step)

func slot_x(slot: int) -> int:
	return 36 + 102 * (5-mini(5,games.size())) + 204*slot

func cart_index(slot: int) -> int:
	if games.size()<=5: return slot
	return posmod(selected+slot-2,games.size())

func box(x: float,y: float,w: float,h: float,col: Color):
	draw_rect(Rect2(x,y,w,h),col)

func words(font: Font,s: String,x: float,y: float,px: int,col: Color,max_w := -1.0,center := false):
	var w := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if max_w>0 and w>max_w:
		px = maxi(10,floori(px*max_w/w))
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,max_w,px,col)

func polygon(points: Array, col: Color):
	draw_colored_polygon(PackedVector2Array(points),col)

func bolt(x: float,y: float,s: float,col: Color):
	var points := PackedVector2Array()
	for p in [Vector2(19,0),Vector2(45,0),Vector2(25,25),Vector2(41,25),Vector2(4,65),Vector2(16,36),Vector2(0,36)]:
		points.append(Vector2(x,y)+p*s)
	draw_colored_polygon(points,col)

func stamp(x: float,y: float,txt: String,px: int,col: Color,w: float):
	draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(-0.15,1),Vector2(x,y)))
	words(title_font,txt,5,7,px,INK,w)
	words(title_font,txt,0,0,px,col,w)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func sprite(entry: Dictionary, pos: Vector2, factor: float, time: float):
	draw_set_transform(pos,0,Vector2.ONE*factor)
	if entry.has("icon"): draw_texture(entry.icon,Vector2.ZERO)
	elif entry.has("extra") or entry.id not in ["sprint","derby","snake","frog","bunny","owl"]: bolt(118,35,3.9,Color(entry.color))
	else: art.draw_art(self,entry.id,time)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func skyline(entry: Dictionary):
	var accent := Color(entry.color)
	var glow := Color(entry.glow)
	draw_texture_rect(scene_sky,Rect2(36,111,1008,354),false)
	box(36,111,1008,354,Color(glow,0.14))
	for i in 93:
		var x := 42+posmod(i*167+int(clock*5),994)
		var y := 118+posmod(i*i*7+i*19,191)
		var lum := 0.4+0.33*sin(clock*2.0+i*87.0)
		box(x,y,3,3,Color(LIGHT,lum))
		if i%13==0:
			box(x-4,y,11,3,Color(LIGHT,lum))
			box(x,y-4,3,11,Color(LIGHT,lum))
	var sx := 791.0
	for i in range(-153,154,3):
		if i>6 and posmod(i,19)<int((i+16)*0.065): continue
		var rad := floorf(sqrt(154*154-i*i)/3)*3
		box(sx-rad,305+i,rad*2,3.3,GOLD.lerp(glow,(i+153)/306.0))
	for i in 43:
		var x := 37+i*23
		var h := 22+posmod(i*i*19,73)
		box(x,426-h,24,h,Color("342059"))
		for k in 3:
			box(x+6,432-h+8*k,4,3,Color(accent,0.6))
	for x in [479,941]:
		for j in 2:
			box(x+j*22,268,9,174,Color("26183f"))
			box(x+j*22-1,263,11,6,Color("ff886f"))
		for k in 5:
			box(x,280+k*30,31,6,Color("26183f"))
	for x in range(38,1042,3):
		var f := (x-494.0)/462.0
		var y := 271.0+90.0*absf(4*f*(1.0-f))
		if y>407: continue
		box(x,y,3,5,Color("281942"))
		if x%18==2: box(x,y,2,409-y,Color("291943"))
	box(36,408,1008,10,Color("241639"))
	box(36,425,1008,102,Color("241c51"))
	for i in 32:
		var x := 42+posmod(i*317+int(clock*25),914)
		var y := 431+posmod(i*47,90)
		box(x,y,12+i%9*7,3,Color(glow,0.33))
	for i in 80:
		var x := 36+i*8
		box(x,111,8,416,Color(INK,0.97*(1.0-smoothstep(0.4,1.0,i/80.0))))
	for i in 104: box(36,111+i*4,1008,1,Color(INK,0.08))

func _draw():
	if games.is_empty(): return
	var entry: Dictionary = games[selected]
	var accent := Color(entry.color)
	box(0,0,1080,838,INK)
	for x in range(6,1080,18):
		for y in range(7,838,18): box(x,y,2,2,Color("202340"))
	bolt(40,22,1,GOLD)
	stamp(92,78,"EAST BAY",55,LIGHT,216)
	stamp(314,78,"ARCADE",55,CYAN,212)
	for i in 3:
		var x := 538+16*i
		polygon([Vector2(x,68),Vector2(x+13,42),Vector2(x+20,42),Vector2(x+7,68)],Color("50517d"))
	box(592,52,228,3,Color("363958"))
	var lights := 0.68+0.25*sin(clock*2.5)
	draw_circle(Vector2(858,53),7,Color(CYAN,lights))
	words(mono,"FREE PLAY",883,62,26,LIGHT,154)
	box(33,108,1014,422,Color("656083"))
	skyline(entry)
	var bump := change*change
	sprite(entry,Vector2(527+51*bump,129+4*sin(clock*2)),1.18,clock)
	box(72,146,45,29,accent)
	words(mono,"%02d"%(selected+1),72,168,21,INK,45,true)
	words(mono,entry.label,132,169,21,accent,360)
	var parts: PackedStringArray = entry.title.to_upper().split(" ",false,1)
	var a: String = parts[0]
	var b := parts[1] if parts.size()>1 else ""
	stamp(69,278+10*bump,a,113,LIGHT,436)
	stamp(69,379+10*bump,b,113,accent,435)
	words(regular,entry.tag,75,419,24,LIGHT,472)
	var play_col := GOLD.lerp(LIGHT,0.08+0.08*sin(clock*3.6))
	box(73,447,309,57,Color("ac4931"))
	box(73,441,309,57,play_col)
	box(73,441,309,3,LIGHT)
	draw_circle(Vector2(106,469),18,INK)
	words(heavy,"1",87,478,23,GOLD,38,true)
	words(heavy,"PLAY GAME" if child<0 else "LOADING",140,480,29,INK,203)
	polygon([Vector2(350,459),Vector2(364,469),Vector2(350,479)],INK)
	for j in mini(5,games.size()):
		var i := cart_index(j)
		var g: Dictionary = games[i]
		var x := slot_x(j)
		var yes := i==selected
		var y := 553 if yes else 561
		var color := Color(g.color)
		box(x,y,192,164,color if yes else Color("353956"))
		box(x+3,y+3,186,158,Color("202343") if not yes else INK)
		box(x+5,y+5,182,111,Color(color,0.22 if yes else 0.08))
		for k in 7: box(x+6,y+9+k*16,180,3,Color(INK,0.16))
		sprite(g,Vector2(x+29,y+6),0.32,clock if yes else 0)
		if yes:
			box(x,y+117,192,47,color)
			polygon([Vector2(x+83,y-1),Vector2(x+96,y-12),Vector2(x+109,y-1)],color)
		words(title_font,g.title.to_upper(),x+5,y+150,27,INK if yes else LIGHT,182,true)
	box(36,752,1008,2,Color("373959"))
	if error_time>0:
		words(heavy,"Game unavailable. Pick another game.",36,804,29,GOLD,1008,true)
	else:
		if games.size()>1:
			words(heavy,"◀  ▶",38,801,24,CYAN,76)
			words(heavy,"CHOOSE",121,803,24,LIGHT,172)
		else:
			words(heavy,"READY TO PLAY",38,803,24,CYAN,245)
		draw_circle(Vector2(329,793),17,GOLD)
		words(heavy,"1",311,801,21,INK,36,true)
		words(heavy,"PLAY",359,803,24,LIGHT,96)
		words(regular,entry.get("return_hint","Hold both buttons or Esc for 2s to return"),504,803,24,MUTED,540)
	if child>0:
		box(36,111,1008,416,Color(INK,0.78))
		words(title_font,"NOW PLAYING",36,282,47,accent,1008,true)
		words(title_font,entry.title.to_upper(),36,376,90,LIGHT,1008,true)
		words(regular,entry.get("return_hint","Hold both buttons or Esc for 2s to return"),36,456,26,LIGHT,1008,true)
