extends GutTest

const Enemies := preload("res://scripts/enemy_catalog.gd")
const Sun := preload("res://scripts/horde_pacing.gd")
const Canyon := preload("res://scripts/ember_canyon_pacing.gd")
const Crypt := preload("res://scripts/royal_crypt_pacing.gd")
const Bestiary := preload("res://scences/ui/enemy_bestiary.gd")

const EXPECTED := [
	["rat", "Rat", "res://scences/game_object/basic_enemy/basic_enemy.tscn", "res://scences/game_object/basic_enemy/basic_enemy.png"],
	["wizard", "Wizard", "res://scences/game_object/wizard_enemy/wizard_enemy.tscn", "res://scences/game_object/wizard_enemy.png"],
	["brute", "Brute", "res://scences/game_object/brute_enemy/brute_enemy.tscn", "res://scences/game_object/brute_enemy/brute.svg"],
	["wraith", "Wraith", "res://scences/game_object/wraith_enemy/wraith_enemy.tscn", "res://scences/game_object/wraith_enemy/wraith.png"],
	["mummy", "Mummy", "res://scences/game_object/mummy_enemy/mummy_enemy.tscn", "res://scences/game_object/mummy_enemy/mummy.svg"],
	["colossus", "Colossus", "res://scences/game_object/colossus_enemy/colossus_enemy.tscn", "res://scences/game_object/colossus_enemy/colossus.png"],
	["pharaoh", "Pharaoh", "res://scences/game_object/pharaoh_enemy/pharaoh_enemy.tscn", "res://scences/game_object/pharaoh_enemy/pharaoh.svg"],
]


func test_catalog_registers_every_live_enemy() -> void:
	var all := Enemies.all()
	assert_eq(all.size(), EXPECTED.size())
	for i in EXPECTED.size():
		var data: EnemyData = all[i]
		assert_eq(data.id, EXPECTED[i][0])
		assert_eq(data.display_name, EXPECTED[i][1])
		assert_eq(data.scene.resource_path, EXPECTED[i][2])
		assert_eq(data.portrait.resource_path, EXPECTED[i][3])
		assert_eq(data.bestiary_order, i)
		assert_false(data.description.is_empty(), data.id)
	assert_eq(Enemies.by_id("wizard").tough_slot, "wizard")
	assert_eq(Enemies.by_id("brute").tough_slot, "brute")
	assert_true(Enemies.by_id("wraith").recycle_exempt)
	assert_eq(Enemies.boss(false).id, "colossus")
	assert_eq(Enemies.boss(true).id, "pharaoh")


func test_arena_weight_lookups_keep_the_existing_curves() -> void:
	assert_eq(Sun.enemy_weights(20.0, 0, 0), {"rat": 80, "wizard": 20, "brute": 0})
	assert_eq(Sun.enemy_weights(225.0, 0, 0), {"rat": 40, "wizard": 40, "brute": 20})
	assert_eq(Sun.enemy_weights(90.0, 30, 0).wizard, 0)
	assert_eq(Canyon.enemy_weights(240.0, 0, 0, true), {"rat": 60, "wizard": 30, "brute": 10})
	assert_eq(Crypt.enemy_weights(330.0, 0, 0), {"rat": 55, "wizard": 30, "brute": 15})
	assert_eq(Crypt.mummy_weight(315.0, 0), 12)


func test_bestiary_portraits_come_from_the_enemy_catalog() -> void:
	var gallery = Bestiary.new()
	add_child_autofree(gallery)
	await wait_idle_frames(1)
	assert_eq(gallery.PORTRAITS.size(), Enemies.all().size())
	for i in Enemies.all().size():
		var data: EnemyData = Enemies.all()[i]
		assert_eq(gallery.PORTRAITS[i].id, data.display_name)
		assert_eq(gallery.PORTRAITS[i].texture, data.portrait)
		assert_eq(gallery.cards[i].name, StringName(data.display_name))
