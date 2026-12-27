extends "res://test/helpers/weapon_fixture.gd"


func test_idle_ballista_does_not_redraw_without_a_target() -> void:
	var scene := await load_combat_arena()
	var player_position: Vector2 = scene.get_node("%Player").global_position
	apply_weapon_upgrade(scene, "ballista")
	var controller := weapon_controller(scene, "BallistaController")
	var point: Vector2 = player_position + Vector2(48, 0)
	assert_true(controller.can_place(point))
	controller.place(point)
	var ballista: Node2D = controller.deployed
	assert_not_null(ballista)
	var draws := [0]
	ballista.draw.connect(func(): draws[0] += 1)
	await wait_physics_frames(2)
	var settled: int = draws[0]
	await wait_physics_frames(60)
	assert_eq(draws[0], settled, "An idle ballista should not redraw while nothing visible changes")


func test_ballista_redraws_when_it_fires_and_recoils() -> void:
	var scene := await load_combat_arena()
	var player_position: Vector2 = scene.get_node("%Player").global_position
	apply_weapon_upgrade(scene, "ballista")
	var controller := weapon_controller(scene, "BallistaController")
	var point: Vector2 = player_position + Vector2(48, 0)
	assert_true(controller.can_place(point))
	controller.place(point)
	var ballista: Node2D = controller.deployed
	var draws := [0]
	ballista.draw.connect(func(): draws[0] += 1)
	await wait_physics_frames(2)
	var settled: int = draws[0]
	spawn_target(scene, point + Vector2(70, 0), 100.0)
	assert_true(await wait_for_condition(func(): return ballista.reload > 0.0))
	await wait_physics_frames(2)
	assert_gt(draws[0], settled, "Firing and recoil should redraw the ballista")
