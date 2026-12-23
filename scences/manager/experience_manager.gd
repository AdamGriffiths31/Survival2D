extends Node

signal experience_updated(current_experience: float, target_experience: float)
signal level_up(new_level: int)

const TARGET_EXPERIENCE_GROWTH = 5
const CryptPacing = preload("res://scripts/royal_crypt_pacing.gd")
var crypt_progression := false

var current_experience = 0
var total_experience: float = 0.0
var current_level = 0
var target_experience = 1


func _ready():
	GameEvents.experience_vial_collected.connect(increment_experience)

func increment_experience(number: float):
	total_experience += number
	current_experience = min(current_experience+number,target_experience)
	experience_updated.emit(current_experience,target_experience)
	if current_experience == target_experience:
		current_level += 1
		target_experience += CryptPacing.experience_growth(current_level) if crypt_progression else TARGET_EXPERIENCE_GROWTH
		current_experience = 0
		experience_updated.emit(current_experience,target_experience)
		level_up.emit(current_level)
