extends RefCounted
## Availability, weights, and guide paths come from the upgrade resources.

const FOLDER := "res://resources/upgrades"

static var LIGHTNING: Ability
static var BALLISTA: Ability
static var AXE: Ability
static var OBELISK: Ability
static var SWORD_DAMAGE: AbilityUpgrade
static var SWORD_RATE: AbilityUpgrade
static var PLAYER_SPEED: AbilityUpgrade
static var STARTING: Array = []
static var SPECIALIZATIONS: Dictionary = {}
static var FOLLOWUPS: Dictionary = {}

static var _loaded := false
static var _by_id: Dictionary = {}
static var _paths: Array = []


static func _static_init() -> void:
	_ensure()


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var upgrades: Array[AbilityUpgrade] = []
	for file_name in _tres_files(FOLDER):
		var upgrade := load(FOLDER.path_join(file_name)) as AbilityUpgrade
		if upgrade != null and not upgrade.id.is_empty():
			upgrades.append(upgrade)
			_by_id[upgrade.id] = upgrade

	LIGHTNING = _by_id.get("lightning")
	BALLISTA = _by_id.get("ballista")
	AXE = _by_id.get("axe")
	OBELISK = _by_id.get("obelisk")
	SWORD_DAMAGE = _by_id.get("sword_damage")
	SWORD_RATE = _by_id.get("sword_rate")
	PLAYER_SPEED = _by_id.get("player_speed")

	var starting: Array[AbilityUpgrade] = []
	for upgrade in upgrades:
		if upgrade.starting:
			starting.append(upgrade)
	starting.sort_custom(func(a: AbilityUpgrade, b: AbilityUpgrade) -> bool: return a.starting_order < b.starting_order)
	STARTING = starting

	for upgrade in upgrades:
		if upgrade.path_id.is_empty():
			continue
		if upgrade.specialization:
			if not SPECIALIZATIONS.has(upgrade.path_id):
				SPECIALIZATIONS[upgrade.path_id] = []
			SPECIALIZATIONS[upgrade.path_id].append(upgrade)
		elif not upgrade.starting:
			if not FOLLOWUPS.has(upgrade.path_id):
				FOLLOWUPS[upgrade.path_id] = []
			FOLLOWUPS[upgrade.path_id].append(upgrade)
	for path_id in SPECIALIZATIONS:
		SPECIALIZATIONS[path_id].sort_custom(func(a: AbilityUpgrade, b: AbilityUpgrade) -> bool: return a.followup_order < b.followup_order)
	for path_id in FOLLOWUPS:
		FOLLOWUPS[path_id].sort_custom(func(a: AbilityUpgrade, b: AbilityUpgrade) -> bool: return a.followup_order < b.followup_order)

	var owners: Array[AbilityUpgrade] = []
	for upgrade in upgrades:
		if not upgrade.path_name.is_empty():
			owners.append(upgrade)
	owners.sort_custom(func(a: AbilityUpgrade, b: AbilityUpgrade) -> bool: return a.path_order < b.path_order)
	for owner in owners:
		_paths.append({
			"id": owner.path_id,
			"name": owner.path_name,
			"icon": owner.icon_tile,
			"color": owner.path_color,
			"root_name": owner.path_root_name if not owner.path_root_name.is_empty() else owner.path_name,
			"summary": owner.path_summary,
			"summary_touch": owner.path_summary_touch,
			"requirement": owner.path_requirement,
		})


static func _tres_files(folder: String) -> PackedStringArray:
	# Exported packs store resources as .tres.remap; list_directory returns the editor names.
	var files: PackedStringArray = []
	for entry in ResourceLoader.list_directory(folder):
		var file_name := String(entry)
		if file_name.ends_with("/"):
			continue
		if file_name.ends_with(".remap"):
			file_name = file_name.trim_suffix(".remap")
		if file_name.ends_with(".tres"):
			files.append(file_name)
	files.sort()
	return files


static func by_id(id: String) -> AbilityUpgrade:
	_ensure()
	return _by_id.get(id)


static func paths() -> Array:
	_ensure()
	return _paths


static func followups_for(id: String) -> Array:
	_ensure()
	var upgrade := by_id(id)
	var weapon := upgrade.path_id if upgrade != null else id
	var followups: Array = FOLLOWUPS.get(weapon, []).duplicate()
	followups.append_array(SPECIALIZATIONS.get(weapon, []))
	return followups


static func shared_for(path_id: String) -> Array:
	_ensure()
	var shared: Array = []
	for upgrade in _by_id.values():
		if upgrade.path_id == path_id and upgrade.guide_section == "shared":
			shared.append(upgrade)
	shared.sort_custom(func(a: AbilityUpgrade, b: AbilityUpgrade) -> bool: return a.guide_order < b.guide_order)
	return shared


static func weight(upgrade: AbilityUpgrade) -> int:
	return upgrade.offer_weight


static func exclusive_alternative(upgrade: AbilityUpgrade) -> AbilityUpgrade:
	if upgrade == null or upgrade.exclusive_id.is_empty():
		return null
	return by_id(upgrade.exclusive_id)
