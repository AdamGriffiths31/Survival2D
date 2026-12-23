extends Node2D
## The static visual layer; its footprints come from the arena's collision layout.

const FLOOR = RoyalCryptArena.FLOOR
const BOUNDS = RoyalCryptArena.BOUNDS
const PLINTH = RoyalCryptArena.PLINTH
const PILLARS = RoyalCryptArena.PILLARS
const DOOR_ANGLES = RoyalCryptArena.DOOR_ANGLES
const INK := Color("573742")
const GOLD := Color("ffd18b")
const TEAL := Color("287e80")


# Pixel-crisp artwork, using the same warm stone and teal palette as the Sun Court.
func box(x: float, y: float, w: float, h: float, color) -> void:
	draw_rect(Rect2(x,y,w,h),Color(color))

func bevel_block(r: Rect2, fill: String = "b97851") -> void:
	draw_rect(r.grow(1),INK)
	draw_rect(r,Color(fill))
	draw_rect(Rect2(r.position,r.size-Vector2(4,4)),Color("d69a63"))
	box(r.position.x+1,r.position.y+1,r.size.x-2,2,"f6c887")
	box(r.end.x-4,r.position.y+3,3,r.size.y-4,"92513e")

func diamond(p: Vector2, size: float, color) -> void:
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-size),p+Vector2(size,0),p+Vector2(0,size),p+Vector2(-size,0)]),Color(color))

func draw_ankh(p: Vector2, scale: float = 1.0) -> void:
	draw_rect(Rect2(p+Vector2(-3,-5)*scale,Vector2(6,5)*scale),GOLD,false,scale)
	box(p.x-scale,p.y,2*scale,9*scale,GOLD)
	box(p.x-5*scale,p.y+2*scale,10*scale,2*scale,GOLD)

func draw_door(index: int) -> void:
	var edge := Vector2(0,FLOOR.position.y) if index == 0 else (Vector2(FLOOR.end.x,0) if index == 1 else (Vector2(0,FLOOR.end.y) if index == 2 else Vector2(FLOOR.position.x,0)))
	draw_set_transform(edge, DOOR_ANGLES[index])
	box(-47,-34,94,48,INK)
	box(-40,-30,80,42,"2b2029")
	box(-32,-24,64,30,"33232c")
	box(-29,-4,58,24,"98614b")
	for x in [-47,37]:
		bevel_block(Rect2(x,-31,10,48))
		box(x+2,-21,6,17,TEAL)
		box(x+3,-20,2,16,GOLD)
	bevel_block(Rect2(-52,-38,104,10))
	box(-40,-35,80,4,TEAL)
	diamond(Vector2(0,-33),5,GOLD)
	for side in [-1,1]:
		box(side*7-2,-35,21,2,GOLD)
	draw_set_transform(Vector2.ZERO)

func draw_pillar(p: Vector2) -> void:
	draw_set_transform(p,0,Vector2(0.83,0.83))
	box(-19,-17,49,48,"6d453e65")
	bevel_block(Rect2(-24,-24,48,48))
	bevel_block(Rect2(-19,-28,38,36),"b47751")
	box(-13,-22,26,24,INK)
	box(-11,-20,22,20,TEAL)
	draw_ankh(Vector2(0,-13),1.6)
	bevel_block(Rect2(-22,-31,44,9))
	draw_set_transform(Vector2.ZERO)

func draw_sarcophagus() -> void:
	draw_rect(PLINTH.grow(3),INK)
	bevel_block(PLINTH,"a96949")
	bevel_block(PLINTH.grow(-7),"c08251")
	draw_rect(PLINTH.grow(-15),TEAL)
	draw_rect(PLINTH.grow(-21),Color("cd925c"))
	for point in [Vector2(-39,0),Vector2(39,0),Vector2(0,-34),Vector2(0,34)]:
		diamond(point,6,GOLD)
		diamond(point,3,INK)
	var coffin := PackedVector2Array([Vector2(-12,-41),Vector2(-21,-32),Vector2(-23,-13),Vector2(-16,33),Vector2(16,33),Vector2(23,-13),Vector2(21,-32),Vector2(12,-41)])
	draw_set_transform(Vector2(3,3),0,Vector2(0.77,0.77))
	draw_colored_polygon(coffin,Color("714739"))
	draw_set_transform(Vector2.ZERO,0,Vector2(0.77,0.77))
	draw_colored_polygon(coffin,INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-11,-38),Vector2(-18,-30),Vector2(-20,-12),Vector2(-13,30),Vector2(13,30),Vector2(20,-12),Vector2(18,-30),Vector2(11,-38)]),Color("e6ad47"))
	box(-12,-35,24,22,TEAL)
	box(-10,-33,20,19,"e5b365")
	box(-14,-27,3,20,TEAL)
	box(11,-27,3,20,TEAL)
	box(-7,-30,14,11,"ffdc88")
	box(-5,-27,3,2,INK)
	box(2,-27,3,2,INK)
	box(-1,-24,2,5,"ba7947")
	box(-4,-19,8,1,INK)
	for y in range(-10,29,6):
		var half := 17 - floori((y+10)*0.09)
		box(-half,y,2*half,3,TEAL if y%12==2 else "bf7935")
		box(-half+2,y,2*half-4,1,GOLD)
	# Crossed gold regalia and a dark central seam make the silhouette readable at game scale.
	for i in 12:
		box(-13+i,-8+i,3,2,GOLD)
		box(10-i,-8+i,3,2,GOLD)
	box(-11,27,22,3,"f3cb85")
	draw_set_transform(Vector2.ZERO)

func draw_jackal(p: Vector2) -> void:
	draw_set_transform(p)
	box(-17,3,34,3,"a46546")
	box(-14,-3,25,6,TEAL)
	box(-10,-8,16,6,TEAL)
	box(3,-15,8,15,TEAL)
	box(9,-12,8,4,TEAL)
	box(5,-18,2,5,TEAL)
	box(10,-18,2,6,TEAL)
	box(-17,-1,5,3,TEAL)
	box(7,-11,2,1,GOLD)
	box(-9,-4,12,1,"6caaa0")
	draw_set_transform(Vector2.ZERO)

func draw_brazier(p: Vector2) -> void:
	draw_set_transform(p)
	box(-13,-9,29,15,"603f3d75")
	bevel_block(Rect2(-12,-10,24,14))
	box(-14,-19,28,11,INK)
	box(-11,-17,22,6,"855341")
	box(-8,-20,16,6,"bf532d")
	draw_set_transform(Vector2.ZERO)

func draw_jar(p: Vector2) -> void:
	draw_set_transform(p)
	box(-6,-12,12,15,INK)
	box(-5,-11,10,12,"d9985f")
	box(-3,-12,6,5,TEAL)
	box(-4,-14,8,3,GOLD)
	box(-3,-7,2,6,"ffe1a0")
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	draw_rect(BOUNDS.grow(1000),Color("392630"))
	draw_rect(FLOOR,Color("b98357"))
	for y in range(int(FLOOR.position.y),int(FLOOR.end.y),32):
		for x in range(int(FLOOR.position.x),int(FLOOR.end.x),52):
			var shift := 26 if int((y-FLOOR.position.y)/32)%2 else 0
			var l := maxf(FLOOR.position.x,x+shift)
			var r := minf(FLOOR.end.x,x+shift+52)
			if r <= l:
				continue
			var shade: String = ["b68257","b47e54","ba865a","b07951"][absi(floori((x-FLOOR.position.x)/52)*7+floori((y-FLOOR.position.y)/32)*13)%4]
			box(l,y,r-l,minf(32,FLOOR.end.y-y),shade)
			box(l,y,r-l,1,"cf9a68")
			box(l,y,1,minf(32,FLOOR.end.y-y),"a97652")
			box(l+4,y+5,7,1,"d6a571")
	for i in 120:
		var p := Vector2((i*179+61)%770-385,(i*83+47)%470-235)
		box(p.x,p.y,2+i%4,1,"955f46")
		box(p.x,p.y-1,2+i%3,1,"dfac73")
	# Perimeter masonry and relief panels; doors are painted over its centre.
	for side in [-1,1]:
		var y := FLOOR.position.y-30 if side == -1 else FLOOR.end.y
		for x in range(-420,420,44):
			bevel_block(Rect2(x,y,minf(44,420-x),30),"b4764f")
		box(-412,y+9,824,4,"945b45")
		box(-412,y+13,824,2,TEAL)
		for x in [-335,-125,125,335]:
			draw_ankh(Vector2(x,y+18),1.4)
		for jackal_x in [-230,230]:
			draw_jackal(Vector2(jackal_x,y+22))
		var x := FLOOR.position.x-28 if side == -1 else FLOOR.end.x
		for yy in range(int(FLOOR.position.y),int(FLOOR.end.y),40):
			bevel_block(Rect2(x,yy,28,minf(40,FLOOR.end.y-yy)),"b4764f")
		for yy in [-185,-90,90,185]:
			box(x+8,yy-12,14,24,TEAL)
			diamond(Vector2(x+15,yy),6,GOLD)
	for index in 4:
		draw_door(index)
	for p in PILLARS:
		draw_pillar(p)
	draw_sarcophagus()
	for point in RoyalCryptArena.TORCHES:
		draw_brazier(point)
	for side in [-1,1]:
		for x in [-350,350]:
			draw_jar(Vector2(x,side*218))
			draw_jar(Vector2(x+16,side*218))
