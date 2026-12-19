extends Node

@export var one_shot: bool
@export var dialogue_resource: DialogueResource
@export var dialogue_id: String
var triggered: bool = false
func on_triggered():
	print("triggered")
	if triggered: return
	DialogueManager.show_dialogue_balloon(dialogue_resource, dialogue_id)
	if one_shot: triggered = true
