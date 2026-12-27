extends GutTest

const CATALOGS := [
	"res://scripts/enemy_catalog.gd",
	"res://scripts/upgrade_catalog.gd",
]


func test_catalogs_list_exported_resources_without_diraccess() -> void:
	for path in CATALOGS:
		var source := FileAccess.get_file_as_string(path)
		assert_false(source.is_empty(), path)
		assert_true(source.contains("ResourceLoader.list_directory"), path)
		assert_false(source.contains("DirAccess"), path)
		assert_true(source.contains(".tres"), path)
