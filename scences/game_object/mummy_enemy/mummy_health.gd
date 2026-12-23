extends HealthComponent
class_name MummyHealthComponent
## First lethal blow creates a vulnerable bandage pile, not a death/drop.

const PILE_HEALTH := 6.0
const REFORM_HEALTH := 12.0
var revival_spent := false
signal collapsed

func check_death() -> void:
	if current_health <= 0.0 and not death_emitted and not revival_spent:
		revival_spent = true
		current_health = PILE_HEALTH
		collapsed.emit()
		health_changed.emit()
		return
	super.check_death()


func restore_after_reform() -> void:
	current_health = REFORM_HEALTH
	health_changed.emit()
