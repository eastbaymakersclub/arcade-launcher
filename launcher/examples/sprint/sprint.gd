extends Node2D
## A one-button game. The host sets embedded before adding the scene to its window.
signal return_requested
var embedded := false

enum { READY, RUNNING, FEEDBACK, FINISHED }
const PANEL := Vector2(2160, 1675)
const DESIGN := Vector2(1080, 838)
const INK := Color("0d1029")
const PAPER := Color("fff5d7")
const CYAN := Color("51eddd")
const MELON := Color("ff607b")
const GOLD := Color("ffce42")
const LILAC := Color("bcb8e9")
const CENTER := 540.0
const TRAVEL := 426.0

var state := READY
var score := 0
var streak := 0
var best := 0
var lives := 3
var marker := 0.0
var direction := 1
var zone := 90.0
var elapsed := 0.0
var flash := 0.0
var feedback := ""
var armed := false
var display := SystemFont.new()
var body := SystemFont.new()
var sound := AudioStreamPlayer.new()

func _ready():
	display.font_names = PackedStringArray(["Impact", "DIN Condensed", "DejaVu Sans"])
	display.font_weight = 900
	body.font_names = PackedStringArray(["Avenir Next", "Helvetica Neue", "DejaVu Sans"])
	body.font_weight = 800
	add_child(sound)
	get_window().size_changed.connect(_fit)
	_fit()

func _fit():
	var available := Vector2(get_window().size)
	var fit := minf(1.0, minf(available.x / PANEL.x, available.y / PANEL.y))
	scale = (PANEL * fit).round() / DESIGN

func _process(dt):
	elapsed += dt
	if not armed:
		# Wait for the button that opened the game to be released.
		var held := Input.is_key_pressed(KEY_ENTER) or Input.is_key_pressed(KEY_SPACE)
		held = held or Input.is_key_pressed(KEY_KP_ENTER) or Input.is_key_pressed(KEY_J)
		for pad in Input.get_connected_joypads():
			held = held or Input.is_joy_button_pressed(pad, JOY_BUTTON_A)
		armed = not held and elapsed > 0.2
	match state:
		READY:
			marker = TRAVEL * sin(elapsed * 1.9)
		RUNNING:
			marker += direction * dt * minf(990, 430 + 30 * streak)
			if absf(marker) > TRAVEL:
				marker = direction * TRAVEL
				_judge()
		FEEDBACK:
			flash -= dt
			if flash <= 0:
				if lives == 0: state = FINISHED
				else: _next_pass()
	queue_redraw()

func _input(event):
	if not armed or not event.is_pressed() or event.is_echo(): return
	var key: int = event.keycode if event is InputEventKey else -1
	var button: int = event.button_index if event is InputEventJoypadButton else -1
	if button == JOY_BUTTON_B or key in [KEY_ESCAPE, KEY_K]:
		armed = false
		sound.stop()
		if embedded: return_requested.emit()
		else: get_tree().quit()
	elif button == JOY_BUTTON_A or key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_J]:
		if state in [READY, FINISHED]:
			score = 0
			streak = 0
			lives = 3
			direction = -1
			_next_pass()
		elif state == RUNNING:
			_judge()

func _next_pass():
	direction *= -1
	marker = -direction * TRAVEL
	zone = maxf(54, 90 - 2 * streak)
	state = RUNNING

func _judge():
	state = FEEDBACK
	flash = 0.52
	if absf(marker) <= zone:
		streak += 1
		var perfect := absf(marker) <= zone * 0.3
		var points := (100 + 10 * mini(streak - 1, 20)) * (2 if perfect else 1)
		score += points
		best = maxi(best, score)
		feedback = ("PERFECT" if perfect else "IN SYNC") + "   +%d" % points
		_beep(880 if perfect else 660)
	else:
		lives -= 1
		streak = 0
		feedback = "TOO EARLY" if marker * direction < 0 else "TOO LATE"
		_beep(147)

func _beep(hz: int):
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_8_BITS
	wave.mix_rate = 22050
	var samples := PackedByteArray()
	for i in 2646:
		var signal_value := sin(TAU * hz * i / 22050.0)
		samples.append(int(34 * signal_value * (1.0 - i / 2646.0)) & 255)
	wave.data = samples
	sound.stream = wave
	sound.play()

func _text(value: String, x: float, y: float, width: float, size: int, color: Color, title := false):
	var font := display if title else body
	var measured := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var px := mini(size, floori(size * width / maxf(measured, 1)))
	draw_string(font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_CENTER, width, px, color)

func _draw():
	draw_rect(Rect2(0, 0, 1080, 838), INK)
	for i in 104:
		var star := Vector2(20 + (i * 173) % 1040, 125 + (i * 67) % 326)
		draw_rect(Rect2(star, Vector2(3, 3)), Color(LILAC, 0.45 + 0.32 * sin(i + elapsed * 2)))
	_text("SIGNAL", 42, 86, 188, 66, PAPER, true)
	_text("SPRINT", 242, 86, 179, 66, CYAN, true)
	_text("LIVES", 747, 73, 95, 23, LILAC)
	for i in 3:
		var heart := MELON if i < lives else Color("343859")
		for row in 6:
			var span: int = [2, 3, 3, 2, 1, 0][row]
			draw_rect(Rect2(876 + i * 64 - span * 6, 45 + row * 6, span * 12 + 6, 6), heart)
		draw_rect(Rect2(870 + i * 64, 45, 18, 6), INK)
		draw_rect(Rect2(876 + i * 64, 51, 6, 6), INK)
	draw_rect(Rect2(48, 113, 984, 3), Color("393859"))
	_text("BEST", 50, 217, 226, 23, LILAC)
	_text("%06d" % best, 50, 277, 226, 56, PAPER, true)
	_text("SCORE", 305, 179, 470, 25, CYAN)
	_text("%06d" % score, 305, 291, 470, 114, PAPER, true)
	_text("STREAK", 804, 217, 226, 23, LILAC)
	_text("×%d" % streak, 804, 277, 226, 56, GOLD, true)

	# The signal glows above a row of city rooftops.
	for i in 4:
		var pulse := fposmod(elapsed * 0.65 + i * 0.25, 1.0)
		draw_arc(Vector2(CENTER, 438), 26 + 94 * pulse, PI, TAU, 48, Color(CYAN, 1 - pulse), 5)
	for i in 36:
		var height := 20 + (i * 43) % 73
		if absf(i - 17.5) < 4: height = 17
		var x := 54 + 27 * i
		draw_rect(Rect2(x, 459 - height, 26, height), Color("332956"))
		for k in range(1, height / 12):
			draw_rect(Rect2(x + 7, 459 - k * 12, 6, 4), Color("8b699e") if (k + i) % 3 else GOLD)
	draw_rect(Rect2(50, 459, 980, 100), Color("37365c"))
	draw_rect(Rect2(55, 464, 970, 90), Color("1c1c3e"))
	for x in range(90, 1000, 30):
		draw_rect(Rect2(x, 502, 3, 14), Color("64638a"))
	draw_rect(Rect2(CENTER - zone, 459, 2 * zone, 100), CYAN)
	draw_rect(Rect2(CENTER - zone * 0.3, 459, zone * 0.6, 100), PAPER)
	var px := CENTER + marker
	draw_rect(Rect2(px - 12, 445, 24, 128), INK)
	draw_rect(Rect2(px - 7, 450, 14, 118), GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(px - 22, 415), Vector2(px + 22, 415), Vector2(px, 443)]), GOLD)

	var prompt := "PRESS 1 TO START"
	var color := GOLD
	match state:
		RUNNING:
			prompt = "HIT THE CENTER"
			color = CYAN
		FEEDBACK:
			prompt = feedback
			color = CYAN if streak > 0 else MELON
		FINISHED:
			prompt = "GAME OVER    /    PLAY AGAIN?"
	_text(prompt, 55, 657, 970, 70, color, true)
	_text("Tap as the marker crosses the center. White scores double.", 50, 710, 980, 26, PAPER)
	draw_rect(Rect2(48, 750, 984, 3), Color("393859"))
	_text("1   /   SPACE     PLAY", 52, 801, 345, 24, GOLD)
	_text("2   /   ESC     BACK", 683, 801, 345, 24, LILAC)
