extends Node2D

@onready var opo: ObjectPoolObject = $ObjectPoolObject
@export var move_speed: float

var active: bool = false

func OnSpawn():
	active = true
	
func _physics_process(delta):
	if not active: return
	
	global_position += Vector2.from_angle(global_rotation) * move_speed * delta

func _on_environment_box_body_entered(body):
	active = false
	global_position = Vector2.ONE * -1000
	opo.despawn()
