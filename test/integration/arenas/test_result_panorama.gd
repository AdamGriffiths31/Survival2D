extends "res://test/helpers/arena_fixture.gd"

# Headless rendering does not provide a framebuffer. Intercept the header
# callbacks while executing the real panorama draw routine.
class PanoramaProbe extends "res://scences/ui/end_screen_panorama.gd":
	var drawn_header := ""

	func box(_x, _y, _w, _h, _color):
		pass

	func centered_text(_value, _x, _y, _font_size, _color, _outline = 0):
		pass

	func draw_sun_header():
		drawn_header = "sun"

	func draw_crypt_header():
		drawn_header = "crypt"

	func draw_canyon_header():
		drawn_header = "canyon"


func _assert_result(path: String, defeat: bool, header: String, subtitle: String) -> void:
	var scene := await load_scene(path)
	scene.finish_run(defeat)
	var screen := scene.get_node_or_null("EndScreen")
	assert_not_null(screen, "The real run must add the result screen")
	if not is_instance_valid(screen):
		return
	var panorama = screen.get_node("%Panorama")
	assert_eq(panorama.victory, not defeat)
	assert_eq(panorama.result_subtitle(), subtitle)
	assert_eq(screen.get_node("%RestartButton").text, "Try again" if defeat else "Play again")

	var probe := PanoramaProbe.new()
	probe.victory = panorama.victory
	probe.crypt = panorama.crypt
	probe.canyon = panorama.canyon
	probe._draw()
	assert_eq(probe.drawn_header, header, "Draw the matching arena header")
	probe.free()


func test_ember_canyon_draws_its_own_victory_panorama() -> void:
	await _assert_result(EMBER_CANYON, false, "canyon", "Ember Canyon secured.")


func test_ember_canyon_draws_its_own_defeat_panorama() -> void:
	await _assert_result(EMBER_CANYON, true, "canyon", "Lost in Ember Canyon.")


func test_sun_court_keeps_its_own_panorama() -> void:
	await _assert_result(SUN_COURT, false, "sun", "Sun Court stands.")


func test_royal_crypt_keeps_its_own_panorama() -> void:
	await _assert_result(ROYAL_CRYPT, true, "crypt", "Lost in the Royal Crypt.")
