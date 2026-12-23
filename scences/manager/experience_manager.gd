extends Node

signal experience_updated(current_experience: float, target_experience: float)
signal level_up(new_level: int)

const TARGET_EXPERIENCE_GROWTH = 5
const CryptPacing = preload("res://scripts/royal_crypt_pacing.gd")
const CanyonPacing = preload("res://scripts/ember_canyon_pacing.gd")
var crypt_progression := false
var canyon_progression := false

var current_experience = 0
var total_experience: float = 0.0
var current_level = 0
var target_experience = 1


func _ready():
	GameEvents.experience_vial_collected.connect(increment_experience)

func increment_experience(number: float):
	total_experience += number
	current_experience += number
	experience_updated.emit(current_experience, target_experience)
	while current_experience >= target_experience:
		current_experience -= target_experience
		current_level += 1
		target_experience += experience_growth()
		experience_updated.emit(current_experience, target_experience)
		level_up.emit(current_level)


func experience_growth() -> int:
	if crypt_progression:
		return CryptPacing.experience_growth(current_level)
	if canyon_progression:
		return CanyonPacing.experience_growth(current_level)
	return TARGET_EXPERIENCE_GROWTH
