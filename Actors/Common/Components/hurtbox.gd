class_name Hurtbox

extends Area2D

@export var entity_hitbox: bool = true
var entity: CollisionEntity

@export var ignores: Array[Hitbox]
var brief_invincibility = false

signal hurtbox_entered(_area: Area2D)

func _ready() -> void:
	area_entered.connect(on_area_entered)
	if entity_hitbox:
		entity = $"../.."
	
func on_area_entered(_area: Area2D):
	if brief_invincibility: return
	brief_invincibility = true

	if _area is Hitbox and _area not in ignores:
		var _hb_data: HitboxData = _area.hitbox_data
		if entity_hitbox:
			entity.get_node("GenericAttributes/EntityStatus").health -= _hb_data.damage
			var _action_state = entity.current_action_state
			if _action_state != null and _action_state.has_method("process_damage"):
				entity.current_action_state.process_damage(_area)
			else:
				entity.process_damage(_area)
		_area.on_impact(self)
	
	hurtbox_entered.emit(_area)
	await get_tree().create_timer(0.25).timeout
	brief_invincibility = false
