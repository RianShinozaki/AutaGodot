extends Area2D

var echo_object = preload("res://Levels/TransmissionCenter/Decoration/echo_parent.tscn")
@export var dialogue_resource: DialogueResource

func _on_area_2d_body_entered(body):
	global_position = Vector2(-1000, -1000)
	var echo_instance = echo_object.instantiate()
	$"../../Entities/Tess".add_child(echo_instance)
	
	await get_tree().create_timer(0.7).timeout
	
	for i in range(3):
		echo_instance = echo_object.instantiate()
		echo_instance.modulate = Color(1, 1, 1, randf_range(0.1, 0.3))
		$"../../GameSystem/Cam/Camera2D".add_child(echo_instance)
		echo_instance.position = Vector2(randf_range(-300, -100), randf_range(100, 200))
		echo_instance.get_node("Sprite2D/AudioStreamPlayer2D").volume_linear = randf_range(0.4, 0.5) - i*0.1
		await get_tree().create_timer(0.3).timeout
		
		echo_instance = echo_object.instantiate()
		echo_instance.modulate = Color(1, 1, 1, randf_range(0.1, 0.3))
		$"../../GameSystem/Cam/Camera2D".add_child(echo_instance)
		echo_instance.position = Vector2(randf_range(100, 300), randf_range(100, 200))
		echo_instance.get_node("Sprite2D/AudioStreamPlayer2D").volume_linear = randf_range(0.4, 0.5) - i*0.
		await get_tree().create_timer(0.3).timeout
	
	await get_tree().create_timer(2).timeout
	DialogueManager.show_dialogue_balloon(dialogue_resource, "echo")
