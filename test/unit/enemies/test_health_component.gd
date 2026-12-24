extends GutTest

const Health := preload("res://scences/component/health_component.gd")


func test_damage_clamps_and_death_is_deferred_and_emitted_only_once() -> void:
	var health := Health.new()
	health.max_health = 10.0
	add_child_autofree(health)
	watch_signals(health)
	assert_eq(health.current_health, 10.0)
	assert_eq(health.get_health_percent(), 1.0)
	health.damage(0.0)
	health.damage(-5.0)
	assert_eq(health.current_health, 10.0)
	assert_signal_emit_count(health, "health_changed", 0)

	health.damage(3.0)
	assert_eq(health.current_health, 7.0)
	assert_almost_eq(health.get_health_percent(), 0.7, 0.001)
	assert_signal_emit_count(health, "health_changed", 1)
	health.damage(20.0)
	health.damage(20.0)
	assert_eq(health.current_health, 0.0)
	assert_eq(health.get_health_percent(), 0.0)
	assert_signal_emit_count(health, "health_changed", 2)
	assert_signal_emit_count(health, "died", 0, "Lethal emission is deferred")
	await wait_idle_frames(2)
	assert_signal_emit_count(health, "died", 1)
	health.check_death()
	health.damage(20.0)
	assert_true(health.death_emitted)
	assert_signal_emit_count(health, "died", 1, "Repeated lethal hits cannot emit death again")
