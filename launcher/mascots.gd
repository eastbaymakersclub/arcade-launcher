extends RefCounted

# Hand-pixelled marquee art. Build a tiny indexed cel once, then reuse it.
const INK := "10132d"
const PAPER := "fff5cc"
const ICE := "a5fbff"
const CORAL := "ff5570"
const GOLD := "ffbf32"
const WHITE := "fffdf3"
const STEEL := "536286"
const SLATE := "292948"
const CYAN := "33dcfa"
const DEEP := "1b3569"
var _cache := {}
var _paints := {}
var _image: Image

func draw_art(c: CanvasItem, id: String, t: float) -> void:
	var tick := int(t * 8.0)
	var frame := tick % 8
	var key := id + str(frame)
	if not _cache.has(key):
		_image = Image.create(84,64,false,Image.FORMAT_RGBA8)
		match id:
			"derby": _truck(frame)
			"snake": _snake(frame)
			"frog": _frog(frame)
			"bunny": _bunny(frame)
			"owl": _owl(frame)
			"sprint": _sprint(frame)
			_: _truck(frame)
		_image.resize(420,320,Image.INTERPOLATE_NEAREST)
		_cache[key] = ImageTexture.create_from_image(_image)
		_image = null
	c.draw_texture(_cache[key],Vector2.ZERO)

func _paint(code: String) -> Color:
	if not _paints.has(code): _paints[code] = Color(code)
	return _paints[code]

func _box(x: int, y: int, w: int, h: int, col: String):
	if w>0 and h>0: _image.fill_rect(Rect2i(x,y,w,h),_paint(col))

func _oval(x: int, y: int, rx: int, ry: int, col: String):
	if ry<=0: return
	for i in range(-ry,ry+1):
		var r := roundi(rx*sqrt(1.0-pow(i/(ry+0.4),2)))
		_box(x-r,y+i,2*r+1,1,col)

func _ring(x: int, y: int, rx: int, ry: int, col: String, rim := 2):
	_oval(x,y,rx,ry,INK)
	_oval(x,y,rx-rim,ry-rim,col)

func _poly(a: Array, col: String, dy := 0):
	var low := 100
	var high := -100
	for i in range(1,a.size(),2):
		low = mini(low,a[i])
		high = maxi(high,a[i])
	for row in range(low,high):
		var hits := []
		var j := a.size()-2
		for i in range(0,a.size(),2):
			if (a[i+1]<=row) != (a[j+1]<=row):
				hits.append(roundi(a[i]+float(a[j]-a[i])*(row+0.5-a[i+1])/(a[j+1]-a[i+1])))
			j = i
		hits.sort()
		for i in range(0,hits.size()-1,2):
			_box(hits[i],row+dy,hits[i+1]-hits[i],1,col)

func _line(x: int, y: int, u: int, v: int, width: int, col: String):
	var n := maxi(1,maxi(absi(u-x),absi(v-y)))
	for i in n+1:
		var k := float(i)/n
		_box(roundi(lerpf(x,u,k))-floori(width/2.0),roundi(lerpf(y,v,k))-floori(width/2.0),width,width,col)

func _star(x: int, y: int, r: int, col := PAPER):
	_box(x-r,y,2*r+1,1,col)
	_box(x,y-r,1,2*r+1,col)
	if r>=3: _box(x-1,y-1,3,3,col)

func _sprint(f: int):
	var d: int = [0,-1,-2,-1,0,1,2,1][f]
	var y := 35+d
	var flap: int = [0,2,4,3,0,-3,-4,-3][f]
	const AMBER := "ef7126"
	const SKY := "3998d3"
	_oval(42,60,18-abs(d),2,"10132d77")
	# Split bird wings with alternating pearl highlights and blue shadows.
	for s: int in [-1,1]:
		var tip := 42+s*40
		var top := 15+flap
		var root := 42+s*17
		_poly([root,25+d,tip,top,tip-s,top+9,tip-5*s,top+14,tip-3*s,top+13,tip-5*s,top+21,tip-10*s,top+24,tip-8*s,top+24,tip-11*s,top+29,root,48+d],INK)
		_poly([root,28+d,tip-2*s,top+4,tip-3*s,top+9,tip-7*s,top+13,root,36+d],SKY)
		_poly([root,27+d,tip-2*s,top+3,tip-4*s,top+8,root,33+d],ICE)
		_line(root,28+d,tip-3*s,top+5,2,WHITE)
		_poly([root,36+d,tip-6*s,top+16,tip-8*s,top+20,root,42+d],CYAN)
		_line(root,36+d,tip-7*s,top+17,2,ICE)
		_poly([root,43+d,tip-11*s,top+26,tip-14*s,top+28,root,46+d],SKY)
		_line(root,y-12,42+s*20,y-17,7,INK)
		_line(42+s*16,y-21,42+s*22,y-15,6,INK)
		_line(42+s*16,y-21,42+s*22,y-15,3,CORAL)
		_line(42+s*16,y-22,42+s*19,y-19,1,PAPER)
	# Knurled crown and bevels.
	_box(37,7+d,11,8,INK)
	_box(40,7+d,5,7,AMBER)
	_box(34,3+d,17,8,INK)
	_box(36,5+d,13,4,GOLD)
	_box(36,5+d,13,1,WHITE)
	for x in [38,41,44,47]: _box(x,6+d,1,3,AMBER)
	_ring(42,y,24,24,"b53932")
	_oval(42,y-1,22,21,AMBER)
	_oval(42,y-2,22,20,GOLD)
	_oval(41,y-3,20,19,"ffec70")
	_ring(42,y,19,19,DEEP)
	_oval(42,y+1,16,16,"154977")
	_oval(42,y+2,15,15,DEEP)
	_oval(42,y+1,12,12,"202951")
	# Tick marks and moving needle.
	for i in 16:
		var v := Vector2.from_angle(i*TAU/16.0)
		var a := 13 if i%4==0 else 15
		_line(42+roundi(v.x*a),y+roundi(v.y*a),42+roundi(v.x*16),y+roundi(v.y*16),2 if i%4==0 else 1,WHITE if i%4==0 else CYAN)
	for i in 3:
		var trail := Vector2.from_angle((f-2-i*0.3)*TAU/8.0)
		_box(41+roundi(trail.x*10),y-1+roundi(trail.y*10),2,2,[ICE,CYAN,SKY][i])
	var hand := Vector2.from_angle((f-1)*TAU/8.0)
	var x1 := 42+roundi(hand.x*13)
	var y1 := y+roundi(hand.y*13)
	_line(42-roundi(hand.x*5),y-roundi(hand.y*5),x1,y1,5,INK)
	_line(42-roundi(hand.x*5),y-roundi(hand.y*5),x1,y1,3,CORAL)
	_line(42,y-1,x1,y1-1,1,"ffb872")
	_ring(42,y,4,4,GOLD,1)
	_box(41,y-2,2,2,WHITE)
	_star(25,22+d,3+f%2,WHITE)
	_star(69,10,2+(f/2)%2,GOLD)
	_star(13,50,3-(f/2)%2,ICE)
	_star(64,52,2,WHITE)

func _tire(x: int, y: int, r: int, phase: int):
	_oval(x+4,y,r,r+1,INK)
	_oval(x+3,y,r-1,r-1,SLATE)
	_oval(x,y,r,r+1,INK)
	_oval(x-1,y,r-2,r-1,SLATE)
	_oval(x,y+1,r-3,r-2,INK)
	for i in 10:
		var a := (i+float(phase%2)*0.5)*TAU/10.0
		var p := Vector2.from_angle(a)
		var b := Vector2(x,y)+p*(r-1)
		_line(roundi(b.x-p.y*1.2),roundi(b.y+p.x*1.2),roundi(b.x+p.y),roundi(b.y-p.x),2,STEEL if p.y< -0.16 else SLATE)
	_oval(x-1,y,5,6,"b74c32")
	_oval(x-2,y-1,4,5,GOLD)
	_oval(x-2,y,3,3,INK)
	_box(x-3,y-1,3,3,"83a5be")
	_box(x-3,y-1,2,1,PAPER)
	_box(x-5,y-4,3,1,PAPER)

func _truck(f: int):
	var d: int = [0,0,-1,0,1,0,0,-1][f]
	# Dust and flying gravel fly left as the suspension moves.
	for j in 8:
		var k := (f+j*3)%8
		var x := 5+j*4-k
		var y := 51-j%3*3-k
		_oval(x,y,3+j%3,2+j%3,"cc6138")
		_oval(x-1,y-1,2+j%3,1+j%3,"ffac46")
		_box(x-2,y-2,3,1,PAPER)
	for j in 7:
		var u := 3+(j*7-2*f+16)%22
		_box(u,29+(j*13+f)%15,2+j%2,2,PAPER if j%2 else GOLD)
	_oval(45,55,33,3,"10132d99")
	_oval(68,43,10,12,INK)
	_oval(69,44,7,9,SLATE)
	_oval(69,45,5,7,INK)
	_poly([9,21,25,19,30,9,49,6,57,8,66,19,78,22,81,26,80,38,75,42,45,46,19,40,10,34],INK,d)
	# Side of pickup, folded tailgate and a low, dark chassis.
	_poly([11,23,27,21,31,11,46,9,56,25,53,39,16,35], "dd3923",d)
	_poly([11,23,29,21,42,22,46,30,18,31,12,28],"ff7224",d)
	_poly([12,23,32,21,32,23,12,25],"ffcb48",d)
	_box(11,26+d,4,3,"a4203c")
	_poly([14,32,54,31,56,43,39,43,17,38],"732543",d)
	_poly([27,29,53,26,54,36,32,39],"ff7028",d)
	_poly([28,36,51,30,49,35,30,39],"d63527",d)
	# Windshield and side light.
	_poly([27,22,31,11,46,9,56,24,38,26],INK,d)
	_poly([30,21,33,13,39,12,42,21],"2791c8",d)
	_poly([30,21,33,13,36,13,32,21],ICE,d)
	_poly([42,12,55,10,64,20,50,23],"2287bb",d)
	_poly([42,12,55,10,57,13,45,15],CYAN,d)
	_poly([45,12,50,11,56,22,52,22],ICE,d)
	_poly([52,11,54,11,60,20,58,21],PAPER,d)
	_poly([29,10,49,7,56,8,58,10,43,12,30,13],"fe5627",d)
	_poly([31,10,49,7,54,8,37,11],"ffe565",d)
	_poly([38,9,44,8,48,11,42,12],PAPER,d)
	_box(39,23+d,5,3,INK)
	_box(39,23+d,4,1,PAPER)
	# Racing bolt on the door.
	_poly([37,24,44,23,39,29,44,28,32,37,35,31,31,31],PAPER,d)
	_poly([49,24,65,20,78,24,80,28,58,32],"ff7724",d)
	_poly([49,24,65,20,75,22,58,27],"ffb629",d)
	_poly([56,23,62,21,73,26,67,28],PAPER,d)
	_poly([51,26,61,33,61,38,47,34],"c82a30",d)
	_poly([56,30,79,26,79,37,59,41],INK,d)
	_poly([57,30,78,27,78,29,58,33],"e23c22",d)
	_poly([59,32,65,31,65,35,60,36],GOLD,d)
	_poly([60,32,64,31,64,34,60,34],WHITE,d)
	_box(75,29+d,3,4,GOLD)
	_box(75,29+d,3,2,WHITE)
	for j in 3: _box(67+j*3,31-j/2+d,1,4,STEEL)
	_poly([60,38,81,34,80,39,62,43],INK,d)
	_poly([62,39,80,35,79,38,63,41],"8fa0bb",d)
	_poly([62,39,80,35,80,36,63,40],PAPER,d)
	# Arched fenders, front and rear.
	for p in [Vector2i(21,41),Vector2i(51,46)]:
		_oval(p.x,p.y-2+d,13 if p.x==21 else 15,13,INK)
		_oval(p.x,p.y-2+d,11 if p.x==21 else 13,11,"ff8624")
		_oval(p.x,p.y+d,11 if p.x==21 else 13,11,INK)
	_tire(21,42,11,f)
	_tire(51,46,13,f)
	_star(74,14,3+(f/2)%2)
	_star(22,12,2)
	_box(3,21+d,6,1,GOLD)
	_box(1,25+d,7,1,PAPER)

func _snake(f: int):
	var d: int = [0,-1,-2,-2,-1,0,1,1][f]
	var green := "37d88a"
	var dark := "097279"
	var lime := "bbfa57"
	_oval(40,56,31,4,"10132d99")
	# Curling tail and the back coil.
	_poly([33,52,19,53,10,47,5,37,8,26,11,24,12,34,19,39,32,37],INK)
	_poly([30,51,19,51,11,45,7,37,9,30,10,36,19,42,30,39],green)
	_poly([10,39,18,43,28,40,26,44,18,46],lime)
	_ring(42,46,27,12,dark)
	_oval(42,43,23,7,green)
	_oval(43,45,14,4,INK)
	for j in 8:
		var a := (j-4)*0.33
		_box(39+roundi(19*sin(a)),37+roundi(5*(1-cos(a))),4,2,lime)
	# Hood and bright belly plates.
	_poly([26,48,23,40,24,30+d,32,19+d,50,24+d,43,36,44,47,39,52],INK)
	_poly([28,49,25,39,26,31+d,35,22+d,49,25+d,41,35,42,46,39,49],green)
	_poly([31,45,29,38,32,29+d,47,26+d,40,36,42,46,39,50],"ffcb49")
	for j in 3: _line(31,35+j*4,40,36+j*4,1,"d77731")
	# Big front coil.
	_ring(37,51,23,8,dark)
	_oval(36,49,20,5,green)
	for j in 5:
		_poly([18+j*7,47,24+j*7,45,23+j*7,50,21+j*7,51],lime)
	_line(22,54,45,54,1,"62ecab")
	# Flicking forked tongue.
	var z := 2*(f%3)
	_line(57,30+d,72+z,35+d,3,INK)
	_line(71+z,35+d,77+z,32+d,2,INK)
	_line(71+z,35+d,76+z,39+d,2,INK)
	_line(57,30+d,72+z,35+d,2,CORAL)
	_line(71+z,35+d,77+z,32+d,1,CORAL)
	_line(71+z,35+d,76+z,39+d,1,CORAL)
	_ring(44,21+d,22,15,dark)
	_oval(44,19+d,20,11,green)
	_ring(54,24+d,16,10,green)
	_oval(52,24+d,16,7,green)
	_oval(51,28+d,15,5,"ffe078")
	_line(36,25+d,44,29+d,2,INK)
	_line(44,29+d,61,29+d,2,INK)
	_line(61,29+d,66,26+d,2,INK)
	_poly([45,30,49,30,47,34],WHITE,d)
	_poly([59,30,62,30,60,34],WHITE,d)
	_oval(34,23+d,4,2,"ff8060")
	for p in [Vector2i(55,14),Vector2i(39,15)]:
		_ring(p.x,p.y+d,8,9,PAPER)
		_oval(p.x+2,p.y+1+d,4,6,INK)
		_box(p.x+1,p.y-3+d,3,3,WHITE)
		_box(p.x+3,p.y+3+d,2,1,CYAN)
	_box(59,23+d,2,2,INK)
	_box(64,22+d,2,2,INK)
	_line(26,16+d,30,12+d,2,lime)
	_star(15,16,3+f%2)
	_star(72,9,2,GOLD)

func _frog(f: int):
	var d: int = [1,0,-2,-3,-3,-2,0,1][f]
	var green := "6ada45"
	var lime := "bcf349"
	var teal := "078882"
	_oval(39,59,27,2,"10132d99")
	# Far kicking leg.
	_poly([34,39,19,37,14,45,3,45,4,50,9,51,6,55,11,58,28,50,39,48],INK,d)
	_poly([33,41,20,39,15,47,6,47,13,50,9,55,26,48,36,47],teal,d)
	_ring(38,36+d,17,15,teal)
	_oval(42,37+d,12,12,"ffcf4d")
	_oval(44,35+d,10,10,PAPER)
	# High-five.
	_line(51,34+d,65,37+d,8,INK)
	_line(64,36+d,72,25+d,7,INK)
	_line(49,33+d,65,36+d,4,green)
	_line(65,36+d,72,25+d,4,lime)
	for q in [Vector2i(69,19),Vector2i(76,16),Vector2i(80,23)]:
		_line(72,26+d,q.x,q.y+d,3,INK)
		_ring(q.x,q.y+d,3,3,GOLD,1)
		_line(72,26+d,q.x,q.y+1+d,1,GOLD)
	_oval(72,26+d,3,3,GOLD)
	# Broad smiling face.
	_ring(42,24+d,23,13,teal)
	_oval(42,22+d,21,10,green)
	_oval(42,20+d,17,7,lime)
	_oval(44,28+d,17,7,"ffdf77")
	_poly([29,25,43,27,60,24,56,30,49,33,41,33,34,30],INK,d)
	_oval(45,31+d,7,1,CORAL)
	_oval(28,25+d,4,2,"f46a43")
	_oval(60,24+d,3,2,"f46a43")
	for x in [32,53]:
		_ring(x,16+d,11,12,green)
		_oval(x,16+d,8,9,INK)
		_oval(x,16+d,7,8,PAPER)
		_oval(x+2,16+d,5,7,INK)
		_box(x,11+d,3,4,WHITE)
		_box(x+3,19+d,2,2,CYAN)
	_box(41,23+d,2,1,INK)
	_box(46,23+d,2,1,INK)
	# Arm, foot and splayed toes.
	_ring(27,43+d,10,8,teal)
	_oval(26,41+d,7,5,green)
	_box(22,38+d,6,2,lime)
	_line(34,36+d,41,49+d,8,INK)
	_line(34,36+d,41,49+d,4,green)
	for p in [Vector2i(35,55),Vector2i(46,57),Vector2i(54,51)]:
		_line(41,48+d,p.x,p.y+d,4,INK)
		_ring(p.x,p.y+d,4,3,GOLD,1)
		_line(41,48+d,p.x,p.y+d,2,GOLD)
		_box(p.x-1,p.y-1+d,2,1,PAPER)
	_oval(41,49+d,4,3,GOLD)
	_star(13,19,3+f%2)
	_star(68,49,2,GOLD)
	_line(6,32,12,29,2,ICE)
	_line(5,38,13,35,1,ICE)

func _bunny(f: int):
	var d: int = [1,0,-1,-2,-2,-1,0,1][f]
	var lilac := "b28dcf"
	var pink := "ff87a3"
	_oval(40,59,27,3,"10132d99")
	# Windblown ears.
	_poly([35,29,17,23,9,14,8,7,12,4,21,6,36,20,40,26],INK,d)
	_poly([34,27,18,21,11,13,10,8,13,6,20,8,36,23],PAPER,d)
	_poly([31,24,19,19,13,11,17,10,23,14],pink,d)
	_poly([43,24,45,10,53,3,60,4,64,10,56,19,54,25],INK,d)
	_poly([45,23,47,11,54,5,59,6,61,10,53,18,52,23],WHITE,d)
	_poly([49,21,49,12,55,8,58,10,53,16],pink,d)
	_ring(19,41+d,8,8,lilac)
	_oval(18,39+d,6,5,WHITE)
	_ring(35,43+d,14,11,lilac)
	_oval(36,41+d,11,8,PAPER)
	_ring(21,51+d,11,6,lilac)
	_oval(19,50+d,7,4,PAPER)
	# Racing scarf fluttering behind.
	_poly([37,39,22,41,11,35,2,37,8,29,5,25,18,26,28,31,39,29],INK,d)
	_poly([36,37,22,39,11,33,6,34,10,30,8,27,18,28,27,33,38,31],"e62751",d)
	_poly([28,33,15,28,9,28,16,31,27,36],CORAL,d)
	_poly([17,28,20,29,15,35,13,34],GOLD,d)
	_ring(46,30+d,20,15,lilac)
	_oval(46,28+d,18,12,WHITE)
	_oval(34,33+d,9,6,INK)
	_oval(57,33+d,11,7,INK)
	_oval(34,33+d,7,4,PAPER)
	_oval(57,33+d,9,5,PAPER)
	_oval(46,31+d,15,10,PAPER)
	_oval(46,26+d,15,8,WHITE)
	for x in [41,56]:
		_oval(x,28+d,3,5,INK)
		_box(x-1,24+d,2,2,WHITE)
		_box(x,30+d,1,1,CYAN)
	_oval(34,33+d,4,2,pink)
	_oval(61,33+d,3,2,pink)
	_poly([46,31,52,31,49,34],"d73964",d)
	_box(48,34+d,2,2,INK)
	_box(45,35+d,3,1,INK)
	_box(50,35+d,3,1,INK)
	_box(48,36+d,3,2,WHITE)
	# Front foot.
	_ring(53,50+d,10,9,lilac)
	_oval(53,49+d,8,7,WHITE)
	_oval(54,51+d,4,3,pink)
	for x in [50,54,58]: _box(x-1,44+d,2,3,pink)
	_ring(68,41+d,7,6,lilac)
	_oval(68,40+d,5,4,WHITE)
	_star(73,16,3+f%2,GOLD)
	_star(8,44,2)
	_box(4,19,8,2,ICE)
	_box(1,23,12,1,ICE)

func _owl(f: int):
	var d: int = [0,1,2,1,0,-1,-2,-1][f]
	var w := d*3
	var violet := "8055e0"
	var lilac := "c18cff"
	var plum := "492a8d"
	_oval(42,59,21,2,"10132d99")
	for side: int in [-1,1]:
		var x := 42+side*16
		var tip := 42+side*40
		_poly([x,25+d,tip,11-w,tip-side*2,26-w,tip-side*6,26-w,tip-side*5,34-w,tip-side*10,34-w,tip-side*10,41-w,x,47+d],INK)
		_poly([x,28+d,tip-side*2,16-w,tip-side*4,24-w,tip-side*9,26-w,tip-side*8,32-w,tip-side*14,32-w,tip-side*12,39-w,x,44+d],plum)
		_poly([x,27+d,tip-side*2,16-w,tip-side*5,23-w,x,35+d],violet)
		_line(x,30+d,tip-side*4,19-w,2,lilac)
		_line(x,37+d,tip-side*10,30-w,2,violet)
	_ring(42,38+d,20,17,plum)
	_oval(42,39+d,13,13,lilac)
	_oval(42,39+d,10,12,"ffe2a7")
	for i in 3:
		var x := 36+i*6
		_poly([x-3,42,x,44,x+3,42,x,47],"c77b72",d)
	for x in [33,51]:
		_ring(x,52+d,6,4,GOLD)
		_box(x-2,51+d,1,3,"e36428")
		_box(x+1,51+d,1,3,"e36428")
	_poly([20,5,34,11,42,9,50,11,64,5,63,21,65,29,58,39,49,41,42,39,35,41,26,39,19,29,21,21],INK,d)
	_poly([22,9,34,13,42,11,50,13,62,9,61,21,63,28,56,37,48,39,42,37,34,39,27,37,21,28,23,21],violet,d)
	for side: int in [-1,1]:
		var x := 42+side*11
		_ring(x,27+d,11,11,GOLD)
		_oval(x,26+d,8,8,"ffed6c")
		_oval(x-side,27+d,6,7,INK)
		_box(x-side-3,22+d,4,4,WHITE)
		_box(x-side+2,30+d,2,2,"bb95ee")
		_poly([42,21,x+side*10,9,x+side*8,16,42,25],INK,d)
		_poly([42,19,x+side*7,11,x+side*4,15,42,22],lilac,d)
	_poly([36,32,42,28,48,32,42,41],INK,d)
	_poly([39,32,42,30,45,32,42,38],"ff8626",d)
	_poly([39,32,42,30,45,32,42,34],"ffe55e",d)
	_star(12,49,3+f%2)
	_star(72,10,2,GOLD)
