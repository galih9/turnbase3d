extends Resource
class_name Stats

## Character statistics resource
## Stores HP, MP, ATK, DEF, SPD and status effects

signal hp_changed(current: int, maximum: int)
signal defeated
signal status_applied(effect_name: String, duration: int)

# Base stats
@export var max_hp: int = 100
@export var max_mp: int = 50
@export var atk: int = 10
@export var def: int = 5
@export var spd: int = 5

# Current values
var hp: int = 100
var mp: int = 50

# Status effects: Dictionary[String, int] - effect name : remaining turns
var status_effects: Dictionary = {}

func _init() -> void:
	hp = max_hp
	mp = max_mp

## Check if character is alive
func is_alive() -> bool:
	return hp > 0

## Take damage and return actual damage taken
func take_damage(amount: int) -> int:
	var damage = max(0, amount - int(def / 2.0)) # Simple damage reduction
	hp = max(0, hp - damage)
	hp_changed.emit(hp, max_hp)
	
	if hp <= 0:
		defeated.emit()
	
	return damage

## Heal HP
func heal(amount: int) -> void:
	hp = min(max_hp, hp + amount)
	hp_changed.emit(hp, max_hp)

## Restore MP
func restore_mp(amount: int) -> void:
	mp = min(max_mp, mp + amount)

## Apply a status effect
func apply_status(effect_name: String, duration: int) -> void:
	status_effects[effect_name] = duration
	status_applied.emit(effect_name, duration)

## Process status effects each turn
## Returns array of status effect damages/results
func tick_status_effects() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	
	# Process each status effect
	for effect in status_effects.keys():
		match effect:
			"poison":
				var damage = take_damage(int(max_hp / 10.0)) # 10% max HP poison damage
				results.append({"effect": "poison", "damage": damage})
			"burn":
				var damage = take_damage(int(max_hp / 8.0)) # 12.5% max HP burn damage
				results.append({"effect": "burn", "damage": damage})
			"regen":
				var heal_amount = int(max_hp / 10.0)
				heal(heal_amount) # 10% max HP regen
				results.append({"effect": "regen", "heal": heal_amount})
		
		# Decrease duration
		status_effects[effect] -= 1
		if status_effects[effect] <= 0:
			status_effects.erase(effect)
	
	return results

## Check if has specific status
func has_status(effect_name: String) -> bool:
	return status_effects.has(effect_name)

## Clear all status effects
func clear_status_effects() -> void:
	status_effects.clear()
