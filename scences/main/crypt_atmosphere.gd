extends Node2D
## Four shared low-cost glow textures, pixel flames and sparse deterministic dust.
## Updates at 20 Hz, pauses with combat, and never consumes the game RNG.

var torch_positions: Array[Vector2] = []
const DUST_COUNT := 24
const UPDATE_INTERVAL := 0.05
var elapsed := 0.0
var accumulator := 0.0
var glows: Array[Sprite2D] = []

func _ready() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0,Color(1.0,0.55,0.22,0.22))
	gradient.set_color(1,Color(1.0,0.36,0.08,0.0))
	gradient.add_point(0.45,Color(0.9,0.38,0.12,0.11))
	var texture := GradientTexture2D.new()
	texture.gradient=gradient
	texture.width=160
	texture.height=160
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(0.5,0.5)
	texture.fill_to=Vector2(0.5,0.0)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	for point in torch_positions:
		var glow:=Sprite2D.new()
		glow.position=point+Vector2(0,-21)
		glow.texture=texture
		glow.material=additive
		add_child(glow)
		glows.append(glow)

func set_enabled(enabled: bool) -> void:
	visible=enabled
	set_process(enabled)

func _process(delta: float) -> void:
	elapsed+=delta
	accumulator+=delta
	if accumulator<UPDATE_INTERVAL:
		return
	accumulator=fmod(accumulator,UPDATE_INTERVAL)
	for i in glows.size():
		var flicker:=0.87+0.09*sin(elapsed*9.7+i*1.8)+0.04*cos(elapsed*15.1+i*2.4)
		glows[i].modulate.a=flicker
	queue_redraw()

func _draw() -> void:
	for i in torch_positions.size():
		var point: Vector2 = torch_positions[i]
		var height:=12+roundi(3.0*sin(elapsed*12.0+i*2.2)+2.0*cos(elapsed*8.5+i))
		var lean:=roundi(sin(elapsed*7.0+i)*2.0)
		draw_rect(Rect2(point+Vector2(-7,-23),Vector2(14,6)),Color("e3672e"))
		draw_rect(Rect2(point+Vector2(-5+lean,-21-height),Vector2(10,height+2)),Color("ff9e3d"))
		draw_rect(Rect2(point+Vector2(-2+lean,-23-height),Vector2(5,height)),Color("ffe49a"))
		draw_rect(Rect2(point+Vector2(lean,-25-height),Vector2(3,5)),Color("fff3c8"))
	for i in DUST_COUNT:
		var x:=fmod(float(i*137)+elapsed*(3.0+float(i%4)),770.0)-385.0
		var y:=fmod(float(i*89)+elapsed*(1.1+float(i%3)*0.3),460.0)-230.0
		var alpha:=0.05+0.10*absf(sin(elapsed*0.7+i))
		draw_rect(Rect2(Vector2(roundf(x),roundf(y)),Vector2(1+i%2,1)),Color(1.0,0.88,0.66,alpha))
