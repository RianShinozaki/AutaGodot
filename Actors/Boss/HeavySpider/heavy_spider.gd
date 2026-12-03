extends Node2D

@export var start_on_ready: bool = false
@onready var chain_anchor: ChainAnchor = $Anchor
@onready var art: Node2D = $Art
var attached_link: ChainLink

@export var swing_influence: float
@export var weight: float
@export var climb_down_speed: float
@onready var laser_pool = $LaserPool

@export var power_resistance = 2

var hitbox_data: HitboxData

var head_turn_timer = 0
var head_turn_timer_max = 5

var current_link_index = 6

var position_lerp = 1

var move_down_timer = 0
var move_down_timer_max = 5

var art_shake = 0

func _ready():
	hitbox_data = $Art/Shell/Hitbox.hitbox_data
	if start_on_ready:
		init_fight()


func init_fight():
	GameCamera.instance.retarget_multiple([Auta.instance, $Art])

func _physics_process(delta: float) -> void:
	if attached_link == null: return
	
	var _link_rb: RigidBody2D = attached_link.get_node("RigidBody2D")
	var hor = 1 if _link_rb.linear_velocity.x > 0 else -1
	if abs(hor) > 0.5:
		var force_dir: Vector2 = attached_link.vector_to_anchor().normalized().rotated(PI/2)
		_link_rb.apply_force(force_dir * sign(hor) * swing_influence)
	
	_link_rb.apply_force(Vector2.DOWN * weight)
	
	art.global_position = lerp(art.global_position, _link_rb.global_position + Vector2.from_angle(_link_rb.global_rotation + PI/2)*70, position_lerp) + Vector2(randf_range(-art_shake, art_shake), randf_range(-art_shake, art_shake))
	if position_lerp < 1:
		position_lerp += delta * 5
	if art_shake > 0:
		art_shake = move_toward(art_shake, 0, delta*2)
	art.global_rotation = (chain_anchor.global_position - art.global_position).angle() + PI/2
	hitbox_data.x_knockback = _link_rb.linear_velocity.x
	hitbox_data.y_knockback = _link_rb.linear_velocity.y
	
	head_turn_timer += delta
	if head_turn_timer > head_turn_timer_max:
		head_turn_timer = 0
		var _rot_to_player = (Auta.instance.global_position - $Art/Shell/Neck/Head.global_position).angle() - PI/2
		await get_tree().create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).tween_property($Art/Shell/Neck/Head, "rotation", _rot_to_player + randf_range(-PI/8, PI/8), 0.2).finished
		var _laser = laser_pool.spawn_object()
		_laser.global_position =  $Art/Shell/Neck/Head.global_position
		_laser.global_rotation =  $Art/Shell/Neck/Head.global_rotation + PI/2
	
	move_down_timer += delta
	if move_down_timer > move_down_timer_max:
		move_down_timer = 0
		if current_link_index < 10:
			switch_to_link(current_link_index + 2)
	
	swing_influence = 80
		
func _on_anchor_links_established():
	switch_to_link(2)
	$Anchor.make_links_hot()
	
func switch_to_link(_index: int):
	print("switching to ", _index)
	attached_link = $Anchor.get_link(_index)
	current_link_index = _index
	position_lerp = 0
	for _link: ChainLink in $Anchor.chain_link_instances:
		if _link.chain_index > current_link_index:
			_link.set_mass(0.1)
		else:
			_link.return_default_mass()

func attach_to_chain(chain_link: ChainLink):
	pass

func _on_hurtbox_hurtbox_entered(_area):
	#Get knockback attributes for hitstun
	var _hb_data: HitboxData = _area.hitbox_data
	
	#Process X knockback direction
	var _x_knockback: float = _hb_data.x_knockback
	if _hb_data.x_knockback_is_relative:
		_x_knockback *= -1 if art.global_position.x > global_position.x else 1
	
	var _knockback_total: Vector2 = Vector2(_x_knockback, _hb_data.y_knockback)
	
	#Apply all knockback
	if power_resistance < _hb_data.knockback_power:
		attached_link.get_node("RigidBody2D").apply_impulse(_knockback_total * 6)
		
	var _len = _knockback_total.length() / 60
	var _dir = _knockback_total.normalized()
	
	attached_link.get_node("RigidBody2D").set_deferred("freeze", true)
	$Art/Shell.material.set_shader_parameter("stunFX", 1)
	art_shake = 2
	await get_tree().create_timer(0.3).timeout
	attached_link.get_node("RigidBody2D").set_deferred("freeze", false)
	art_shake = 0
	$Art/Shell.material.set_shader_parameter("stunFX", 0)
	
	switch_to_link(max(current_link_index-4, 2))
	
	GameCamera.instance.shake_screen(sqrt(_len), 0.25)
	
	#Play sound
	if _hb_data.impact_sound:
		SFXController.play_sound(_hb_data.impact_sound, global_position, 1, randf_range(0.9, 1.1))
		
	#Create FX
	if _hb_data.impact_fx != "":
		var pool = CommonObjectPools.get_node(_hb_data.impact_fx)
		var fx: Node2D = pool.spawn_object()
		if fx != null and is_instance_valid(fx):
			fx.global_position = _area.global_position
			fx.global_scale.x = sign(_x_knockback)
		
	#Draw damage text
	var _dc = $GenericAttributes/DamageCounterParent/DamageCounter
	var _dca = $"GenericAttributes/DamageCounterParent/DamageCounter/AnimationPlayer"
	var _display: float = _hb_data.damage
	if _dca.is_playing():
		_display += _dc.text as float
		_dca.stop()
	_dc.text = str(roundi(_display))
	_dca.play("trigger")
	$GenericAttributes/DamageCounterParent.global_position = art.global_position + Vector2.UP*2
	
