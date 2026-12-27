extends Resource
class_name AbilityUpgrade

@export var id: String
@export var max_quantity: int
@export var name: String
@export_multiline var description: String

@export var icon_tile: int = 0
@export var accent: Color = Color("276b6a")
@export var card_family: String = "UPGRADE"
@export var card_effect: String = "Improved ability"
@export var card_note: String = ""
@export var touch_note: String = ""

@export var path_id: String = ""
@export var exclusive_id: String = ""
@export var offer_weight: int = 5
@export var starting: bool = false
@export var starting_order: int = 0
@export var followup_order: int = 0
@export var guide_order: int = 0
@export var specialization: bool = false
## Guide list: "shared" for rank upgrades, "branch" for exclusive paths.
@export var guide_section: String = ""

## Path gallery fields. Set on the upgrade that owns the guide card.
@export var path_name: String = ""
@export var path_color: Color = Color.WHITE
@export var path_summary: String = ""
@export var path_summary_touch: String = ""
@export var path_requirement: String = ""
@export var path_order: int = 0
@export var path_root_name: String = ""
