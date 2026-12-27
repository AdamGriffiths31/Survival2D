extends RefCounted
## Limit standalone menu and terminal result screens to 60 FPS.
## Resume-capable gameplay overlays must not change the active run's cap.

const INTERFACE_FPS := 60

static var holders := 0
static var saved_limit := 0


static func acquire() -> void:
	if holders == 0:
		saved_limit = Engine.max_fps
		Engine.max_fps = INTERFACE_FPS if saved_limit == 0 else mini(INTERFACE_FPS, saved_limit)
	holders += 1


static func release() -> void:
	if holders == 0:
		return
	holders -= 1
	if holders == 0:
		Engine.max_fps = saved_limit
