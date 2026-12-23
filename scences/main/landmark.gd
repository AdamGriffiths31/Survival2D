extends Node2D

enum Landmark { OASIS, COURT, CARAVAN, WORM, CACTI, CART }
@export var layout: Landmark = Landmark.COURT
const INK = "513640"
const LIGHT = "ffdc96"
const SHADOW = "69364455"
const POOLS = [Vector2(-140,-48), Vector2(142,65)]
const PALMS = [Vector2(225,-68), Vector2(-209,118)]

func _ready():
	match layout:
		Landmark.OASIS:
			for p in POOLS:
				var pond_body = StaticBody2D.new()
				pond_body.position = p
				var rim = CollisionPolygon2D.new()
				var points = PackedVector2Array()
				for i in 16:
					points.append(Vector2.RIGHT.rotated(TAU*i/16)*Vector2(58,33))
				rim.polygon = points
				pond_body.add_child(rim)
				add_child(pond_body)
			for p in PALMS:
				solid(p, Vector2(9,8))
		Landmark.COURT:
			for p in columns():
				solid(p, Vector2(26,20))
		Landmark.CARAVAN:
			for p in tents():
				solid(p, Vector2(48,26))
			solid(Vector2(0,-74),Vector2(28,20))

		Landmark.WORM:
			solid(Vector2(-86, 4), Vector2(74, 48))
		Landmark.CACTI:
			solid(Vector2.ZERO, Vector2(14, 10))
		Landmark.CART:
			solid(Vector2.ZERO, Vector2(52, 20))

func solid(p,size):
	var body = StaticBody2D.new()
	var shape = CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = size
	body.position = p
	body.add_child(shape)
	add_child(body)

func columns():
	return [Vector2(-104,-62),Vector2(104,-62),Vector2(-104,75),Vector2(104,75),Vector2(-228,6),Vector2(228,6)]

func tents():
	return [Vector2(-95,-77),Vector2(95,-77),Vector2(-155,56),Vector2(155,56)]

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),Color(c))

func oval(p,w,h,c):
	for y in range(-h,h+1,2):
		var dx = roundi(w*sqrt(maxf(0,1.0-pow(float(y)/h,2))))
		box(p.x-dx,p.y+y,dx*2,2,c)

func stone(p):
	oval(p+Vector2(2,2),9,4,SHADOW)
	box(p.x-6,p.y-4,12,7,"925849")
	box(p.x-4,p.y-7,8,6,"bd7855")
	box(p.x-4,p.y-7,6,2,LIGHT)

func palm(p):
	draw_set_transform(p)
	oval(Vector2(6,0),17,5,SHADOW)
	for i in 6:
		var x = -3-i
		box(x,-7*i-7,9,9,INK)
		box(x+1,-7*i-6,6,6,"a35438")
		box(x+1,-7*i-6,3,4,"eda153")
	for k in 7:
		var angle = k*TAU/7
		for j in 9:
			var x = -9+roundi(cos(angle)*j*3)
			var y = -42+roundi(sin(angle)*j*2 - sin(j*0.38)*9)
			var r = 5-abs(j-4)
			box(x-r-1,y-r-1,2*r+4,2*r+5,"25434a")
			box(x-r,y-r,2*r+2,2*r+2,"32816a" if k%2 else "4d9b63")
			box(x-r,y-r,r+2,2,"afcb69")
	box(-12,-43,6,6,"e58e38")
	box(-5,-40,5,5,"ffd673")
	draw_set_transform(Vector2.ZERO)

func pond(p):
	for layer in [[64,39,"c77e51"],[61,36,"ffe19c"],[58,33,"318c80"],[55,30,"67d5be"],[47,24,"399fa6"],[36,17,"317890"]]:
		oval(p,layer[0],layer[1],layer[2])
	for i in 13:
		box(p.x-35+i*17%64,p.y-19+i*11%39,4+i%9,2,"b8f4d8")
	palm(p+Vector2(-43,-9))
	palm(p+Vector2(46,14))
	for offset in [Vector2(-51,24),Vector2(-39,28),Vector2(31,-28)]:
		stone(p+offset)

func pillar(p,broken):
	draw_set_transform(p)
	oval(Vector2(7,1),23,7,SHADOW)
	var h = 18 if broken else 46
	for block in [[-15,-10,30,15],[-12,-15,24,7],[-10,-h,20,h-14],[-14,-h-6,28,9]]:
		var x = block[0]
		var y = block[1]
		var w = block[2]
		var height = block[3]
		box(x,y,w,height,INK)
		box(x+2,y+2,w-4,height-3,"bf704b")
		box(x+2,y+2,w-9,height-5,"e79a5f")
		box(x+2,y+1,w-4,2,LIGHT)
	if not broken:
		box(-5,-39,2,20,"aa5d42")
		box(1,-39,2,20,LIGHT)
		box(-6,-48,12,7,INK)
		box(-4,-47,8,4,"41b4a0")
	else:
		stone(Vector2(15,3))
	draw_set_transform(Vector2.ZERO)

func tent(p):
	draw_set_transform(p)
	oval(Vector2(4,4),35,9,SHADOW)
	for i in 20:
		var x = 7+i
		var y = -34+2*i
		box(-x-2,y,2*x+4,3,INK)
		box(-x,y,2*x,2,"b14338")
		box(-x,y,x,2,"e36139")
		box(-x+2,y,3,2,LIGHT)
		if i>5:
			box(5-i,y,2*i-10,2,INK)
			box(3-i,y,2,2,"fba950")
	box(-24,0,8,3,"79353b")
	box(16,0,8,3,"79353b")
	box(-3,-43,5,10,INK)
	box(0,-43,15,6,"25817f")
	box(-27,6,55,3,INK)
	draw_set_transform(Vector2.ZERO)

func _draw():
	for i in 44:
		var p = Vector2(i*137%590-295,i*79%310-155)
		if p.length()<60: continue
		if i%5 == 0:
			stone(p)
		else:
			for j in 3:
				box(p.x+j*3,p.y-(j*7+i)%6,2,5,"b87743")
				box(p.x+j*3,p.y-(j*7+i)%6,2,2,LIGHT)
	match layout:
		Landmark.OASIS:
			for p in POOLS: pond(p)
			for p in PALMS: palm(p)
		Landmark.COURT:
			for i in 48:
				var angle = TAU*i/48
				draw_set_transform(Vector2.RIGHT.rotated(angle)*75,angle)
				box(-4,-4,8,8,"c38153")
				box(-3,-3,6,6,LIGHT)
				if i%6==0: box(-6,-3,12,6,"358d86")
			draw_set_transform(Vector2.ZERO)
			for p in columns():
				pillar(p,p.x*p.y<0)
		Landmark.CARAVAN:
			for p in tents(): tent(p)
			var fire = Vector2(0,-74)
			oval(fire,39,21,"b66c49")
			oval(fire,27,14,"754347")
			for i in 10:
				stone(fire+Vector2(cos(i*TAU/10)*20,sin(i*TAU/10)*10))
			for i in 12:
				box(i-12,-78-i*2,24-2*i,3,"ed5225")
				box(-11+i/3,-78-i,5,2,"ff992c")
				box(5,-80-i,5-i/3,2,"ff992c")
				box(i-7,-77-i,14-i,2,"ffda54")
			# A woven runner marks the open southern exit.
			box(-34,51,68,85,"9b5140")
			box(-31,51,62,85,"37696b")
			for side in [-1,1]:
				box(side*26-1,51,3,85,"fcb969")
				for i in 8:
					box(side*21-1,55+i*10,3,4,"73b7a1")
			for i in 16:
				box(-31+i*4,136,2,4,LIGHT)
				box(-31+i*4,47,2,4,LIGHT)
			for y in [71,94,117]:
				draw_set_transform(Vector2(0,y),PI/4)
				box(-8,-8,16,16,"ffba67")
				box(-5,-5,10,10,"a54c36")
				box(-2,-2,4,4,LIGHT)
			draw_set_transform(Vector2.ZERO)
		Landmark.WORM:
			draw_fossil()
		Landmark.CACTI:
			cactus(Vector2.ZERO, 46)
			cactus(Vector2(-32, 19), 22)
			cactus(Vector2(29, 11), 30)
			stone(Vector2(-14, 8))
			stone(Vector2(12, 23))
		Landmark.CART:
			draw_cart()


func bone(a: Vector2, b: Vector2, width: int):
	draw_line(a, b, Color("895443"), width + 3)
	draw_line(a, b, Color("e6b579"), width)
	draw_line(a, b, Color("fff0bf"), width * 0.55)


func draw_fossil():
	# The spine and ribs lie flush with the sand. Only the skull blocks movement.
	for i in 12:
		var p = Vector2(-47 + i * 15, roundi(sin(i * 0.56) * 14))
		var size = 8 - i / 2
		oval(p + Vector2(2, 3), size + 3, size, SHADOW)
		bone(p - Vector2(8, 0), p + Vector2(7, 0), size + 1)
		oval(p, size, size, "ac6c4c")
		oval(p - Vector2(0, 2), size - 1, size - 1, "ffebba")
		if i >= 8: continue
		for side in [-1, 1]:
			var tip = p + Vector2(7, side * (39 - i * 3))
			var elbow = p + Vector2(10, side * (22 - i))
			bone(p + Vector2(0, side * 6), elbow, 7)
			bone(elbow, tip, 5)
			bone(tip, tip + Vector2(-6, side * 4), 3)
			box(tip.x - 9, tip.y + side * 4, 9, 2, "e5a569")
	draw_set_transform(Vector2(-86, 0))
	oval(Vector2(3, 10), 54, 26, SHADOW)
	for side in [-1, 1]:
		bone(Vector2(side * 29,-12),Vector2(side * 51,-25),15)
		bone(Vector2(side * 51,-25),Vector2(side * 58,-46),9)
		bone(Vector2(side * 58,-46),Vector2(side * 56,-55),4)
	oval(Vector2.ZERO, 41, 35, INK)
	oval(Vector2(0,-1), 39, 32, "d69a62")
	oval(Vector2(0,-6), 37, 27, "ffedbb")
	box(-26, 8, 52, 32, INK)
	for side in [-1, 1]:
		oval(Vector2(side * 18, -5), 13, 12, "cc8d55")
		oval(Vector2(side * 18, -3), 11, 10, INK)
		box(side * 18 - 4, -5, 7, 4, "965442")
		bone(Vector2(side * 26, 15),Vector2(side * 32, 36),7)
	box(-25, 9, 50, 11, "ffe5ab")
	box(-5, 8, 10, 7, "925544")
	for i in 6:
		box(-23 + 8*i, 19, 6, 5 + (i % 3)*2, "fff2ca")
		box(-22 + 8*i, 33, 6, 6, "e8b577")
	box(-26, 38, 52, 4, "bc7751")
	box(-31, 41, 67, 3, "f2b874")
	draw_set_transform(Vector2.ZERO)


func cactus(p: Vector2, h: int):
	draw_set_transform(p)
	oval(Vector2(4, 0), 16, 5, SHADOW)
	for side in [-1, 1]:
		var y = -h / 3 + side * 3
		box(mini(0, side * 15), y, 16, 8, "28504a")
		box(side * 13 - 4, y - 12, 8, 18, "28504a")
		box(side * 13 - 2, y - 10, 4, 15, "72ad63")
		box(mini(0, side * 13), y + 2, 14, 4, "72ad63")
	box(-7,-h,14,h,"25494a")
	box(-5,-h-2,10,h,"438962")
	box(-3,-h,3,h-3,"aaca67")
	for y in range(-h + 5, -3, 7):
		box(2,y,2,2,LIGHT)
	box(-4,-h-6,9,6,"bf3c48")
	box(-1,-h-9,4,8,"ff7070")
	box(-2,-h-5,4,3,"ffdc62")
	draw_set_transform(Vector2.ZERO)


func wheel(p: Vector2):
	oval(p, 13, 13, INK)
	oval(p, 11, 11, "cd874a")
	oval(p, 8, 8, "794038")
	for i in 3:
		var spoke = Vector2.RIGHT.rotated(i * PI / 3) * 9
		draw_line(p-spoke,p+spoke,Color(LIGHT),2)
	box(p.x-3,p.y-3,6,6,INK)


func draw_cart():
	oval(Vector2(5, 5), 42, 9, SHADOW)
	draw_set_transform(Vector2.ZERO, 0.17)
	box(-29,-23,58,28,INK)
	for i in 3:
		box(-27,-21+8*i,54,7,"ae5838")
		box(-27,-21+8*i,54,2,LIGHT)
	for x in [-23,18]:
		box(x,-27,5,32,INK)
		box(x+1,-26,2,30,"e29853")
	box(28,-4,34,5,INK)
	box(28,-3,34,2,"df9150")
	box(-8,-24,18,15,"24747a")
	box(-8,-13,18,2,"7fddc4")
	draw_set_transform(Vector2.ZERO)
	wheel(Vector2(-16, 3))
	wheel(Vector2(43, 20))
	stone(Vector2(-43, 6))


func detail_margin() -> Vector2:
	match layout:
		Landmark.WORM: return Vector2(155, 58)
		Landmark.CACTI, Landmark.CART: return Vector2(60, 40)
		_: return Vector2(286, 146)
