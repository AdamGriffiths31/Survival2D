extends GutTest

const FrameBudget := preload("res://scripts/interface_frame_budget.gd")


func test_nested_interface_budget_restores_previous_gameplay_cap() -> void:
	var original := Engine.max_fps
	assert_eq(FrameBudget.holders, 0)
	Engine.max_fps = 144
	FrameBudget.acquire()
	assert_eq(Engine.max_fps, 60)
	assert_eq(FrameBudget.holders, 1)
	FrameBudget.acquire()
	assert_eq(Engine.max_fps, 60)
	assert_eq(FrameBudget.holders, 2)
	FrameBudget.release()
	assert_eq(Engine.max_fps, 60)
	FrameBudget.release()
	assert_eq(FrameBudget.holders, 0)
	assert_eq(Engine.max_fps, 144)
	FrameBudget.release()
	assert_eq(Engine.max_fps, 144)
	Engine.max_fps = original


func test_interface_budget_respects_lower_cap_and_restores_unlimited() -> void:
	var original := Engine.max_fps
	Engine.max_fps = 30
	FrameBudget.acquire()
	assert_eq(Engine.max_fps, 30)
	FrameBudget.release()
	assert_eq(Engine.max_fps, 30)
	Engine.max_fps = 0
	FrameBudget.acquire()
	assert_eq(Engine.max_fps, 60)
	FrameBudget.release()
	assert_eq(Engine.max_fps, 0)
	assert_eq(FrameBudget.holders, 0)
	Engine.max_fps = original
