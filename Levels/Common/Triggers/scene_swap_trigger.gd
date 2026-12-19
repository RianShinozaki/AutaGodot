extends Area2D

@export var to_scene: PackedScene



func _on_body_entered(body):
	GameSystem.instance.change_game_world(to_scene)
