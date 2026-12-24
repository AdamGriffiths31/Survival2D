extends GutTest

const MummyHealth := preload("res://scences/game_object/mummy_enemy/mummy_health.gd")


func test_first_lethal_hit_leaves_a_six_health_pile() -> void:
	var health = MummyHealth.new()
	health.max_health = 24.0
	add_child_autofree(health)
	await wait_idle_frames(1)
	health.damage(24.0)
	await wait_idle_frames(2)
	assert_eq(health.current_health, 6.0)
	assert_true(health.revival_spent)
	assert_false(health.death_emitted)


func test_second_lethal_hit_finishes_the_pile() -> void:
	var health = MummyHealth.new()
	health.max_health = 24.0
	add_child_autofree(health)
	await wait_idle_frames(1)
	health.damage(24.0)
	await wait_idle_frames(2)
	health.damage(6.0)
	await wait_idle_frames(2)
	assert_eq(health.current_health, 0.0)
	assert_true(health.death_emitted)


func test_reform_restores_twelve_health() -> void:
	var health = MummyHealth.new()
	health.max_health = 24.0
	add_child_autofree(health)
	await wait_idle_frames(1)
	health.damage(24.0)
	await wait_idle_frames(2)
	health.restore_after_reform()
	assert_eq(health.current_health, 12.0)
