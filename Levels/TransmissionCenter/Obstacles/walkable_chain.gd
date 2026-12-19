extends Node2D

@onready var chain_link = $RigidBody2D

@export var length: int = 50
@export var chain_curve: Curve
@export var y_scale = 50

func _ready():
	var last_position = chain_link.global_position
	var index = 0
	
	for i in range(length):
		var new_link = chain_link.duplicate()
		add_child(new_link)
		index += 1
		
		new_link.position = Vector2(index*16, (1-chain_curve.sample(float(index)/float(length))) * y_scale)
		


func _process(delta):
	pass
