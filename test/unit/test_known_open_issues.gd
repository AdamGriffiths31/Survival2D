extends GutTest
## Open issues from the main review. These stay pending so the suite does not
## treat the current broken behaviour as correct.

func test_escape_cancels_ballista_or_obelisk_aiming() -> void:
	pending("Escape while aiming a Ballista or Obelisk opens pause and leaves aiming active.")


func test_ember_canyon_end_screen_uses_canyon_art() -> void:
	pending("Ember Canyon victory and defeat screens still draw the Sun Court desert panorama.")


func test_bestiary_portraits_show_enemy_names() -> void:
	pending("Bestiary portraits have no visible names.")


func test_sword_damage_card_states_the_damage_curve() -> void:
	pending("Sword Damage text says only \"Increased damage\".")


func test_sun_court_camera_stays_inside_the_sand() -> void:
	pending("Sun Court camera limits show a maroon strip past the west wall.")


func test_finale_crowd_leaves_the_player_visible() -> void:
	pending("Finale crowds can hide the player sprite.")


func test_doorway_warning_is_visible_from_the_arena_centre() -> void:
	pending("Doorway warnings can sit off screen when the player is away from the entrance.")
