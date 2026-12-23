extends ActionState

var auta: Auta
var inp: InputManager
var anim: AnimationTree

var mov_param: EntityMovementParameters
var jmp_param: EntityJumpParameters
var can_short_hop: bool

@export var jump_sound: AudioStream
@export var land_sound: AudioStream

var grabbed_chain: ChainLink
var climb_cooldown: float = 0.25
var climb_cooldown_max: float = 0.25
var lerp_bias: float = 0
var boost_dir: int = 0

@export var swing_influence: float = 0
@export var boosted_swing_influence: float = 0

@export var swing_frame_range: Vector2i

func _ready() -> void:
	super._ready()
	inp = entity.get_node("GenericAttributes/InputManager")
	mov_param = entity.parameters["movement"]
	jmp_param = entity.parameters["jump"]
	anim = entity.get_node("Art/AnimationTree")
	inp.action_a_just_pressed.connect(on_jump)
	inp.action_c_just_pressed.connect(on_orb)
	auta = entity as Auta

func _start() -> void:
	super._start()
		
	entity.get_node("EnvironmentBox").set_deferred("shape", mov_param.collision_shape)
	entity.get_node("EnvironmentBox").position = mov_param.collision_shape_position
	entity.get_node("Art/AfterImageGenerator").call("stop_afterimages")
	anim.get("parameters/playback").start("Rope", true)
	auta.recharge_orb = true
	can_short_hop = false
	
	if entity.last_action_state.name == "OrbState" and grabbed_chain.chain_index >= grabbed_chain.anchor.length-4:
		boost_dir = sign(entity.velocity.x)
		$"../../Art/AfterImageGenerator".start_afterimages()
		
	climb_cooldown = climb_cooldown_max
	grabbed_chain.anchor.chain_collision.connect(on_chain_collision)
	
	$"../../Art/AnimationTree".active = false
	
func _process(delta: float) -> void:
	super._process(delta)
	
	if not active: return

	var _art: Sprite2D = entity.get_node("Art")
	var _to_angle: float = 0
	var _pos: Vector2 = grabbed_chain.get_node("RigidBody2D").global_position
	var _rot: float = grabbed_chain.get_node("RigidBody2D").global_rotation
	var _vert = inp.input_direction.y
	
	_art.rotation = lerp_angle(_art.rotation,_to_angle,delta * 10)
	entity.velocity = Vector2.ZERO
	
	entity.global_position = lerp(global_position, _pos + Vector2(-sin(_rot), cos(_rot))*20, lerp_bias)
	entity.global_rotation = _rot
	lerp_bias = move_toward(lerp_bias, 1.0, delta * 5)
	
	# Climb up and down
	climb_cooldown = move_toward(climb_cooldown, 0, delta)
	if _vert < -0.5:
		if climb_cooldown == 0:
			grabbed_chain = grabbed_chain.get_higher_chain()
			climb_cooldown = climb_cooldown_max
			lerp_bias = 0
			anim.get("parameters/playback").start("Rope", true)
	
	if _vert > 0.5:
		if climb_cooldown == 0:
			grabbed_chain = grabbed_chain.get_lower_chain()
			climb_cooldown = climb_cooldown_max/2
			lerp_bias = 0
			anim.get("parameters/playback").start("Rope", true)

func _physics_process(_delta):
	
	if not active: return
	var _link_rb: RigidBody2D = grabbed_chain.get_node("RigidBody2D")
	var _hor_input = inp.input_direction.x
	var _swing_mult: float = max(0, 0.75 - abs(grabbed_chain.vector_to_anchor().normalized().rotated(PI/2).angle()))
	var _vector_to_anchor = grabbed_chain.vector_to_anchor().normalized()
	var _chain_length = grabbed_chain.anchor.length
	if boost_dir != 0:
		var _link_radius_factor = float(grabbed_chain.chain_index+1) / _chain_length
		var _rotated_vector = _vector_to_anchor.rotated(boost_dir * PI/2)
		_swing_mult += 1
		_link_rb.linear_velocity = _rotated_vector * boosted_swing_influence * _link_radius_factor
		
		for _link_inst: ChainLink in grabbed_chain.anchor.chain_link_instances:
			if _link_inst.chain_index <= grabbed_chain.chain_index:
				var _link_inst_rb = _link_inst.get_node("RigidBody2D")
				_link_radius_factor = float(_link_inst.chain_index+1) / _chain_length
				_rotated_vector = _link_inst.vector_to_anchor().normalized().rotated(boost_dir * PI/2)
				
				_link_inst_rb.apply_force(_rotated_vector * swing_influence/2)
				_link_inst_rb.linear_velocity = _rotated_vector * boosted_swing_influence * _link_radius_factor
		
		if _swing_mult <= 1: boost_dir = 0
		
		if sign(_hor_input) != boost_dir:
			boost_dir = 0
		if boost_dir == 0:
			entity.get_node("Art/AfterImageGenerator").call("stop_afterimages")
			
	#print(swing_mult)
	
	if abs(_hor_input) > 0.5:
		_link_rb.apply_force(Vector2.RIGHT * sign(_hor_input) * swing_influence * _swing_mult)
	
	for _link_inst: ChainLink in grabbed_chain.anchor.chain_link_instances:
		if _link_inst.chain_index <= grabbed_chain.chain_index:
			_link_inst.get_node("RigidBody2D").apply_force(grabbed_chain.vector_to_anchor().normalized().rotated(PI) * swing_influence/2)
			_link_inst.get_node("RigidBody2D").apply_force(Vector2.RIGHT * sign(_hor_input) * swing_influence * _swing_mult/2)
	
	var mult = -1 if $"../../Art".flip_h else 1
	var swing_frame_t = clamp(0.5 - mult*_vector_to_anchor.rotated(PI/2).angle()*0.4, 0, 1)
	print(swing_frame_t)
	$"../../Art".frame = lerp(swing_frame_range.x, swing_frame_range.y, swing_frame_t)
		
func _end() -> void:
	anim.get("parameters/playback").start("Grounded", true)
	entity.global_rotation = 0
	boost_dir = 0
	entity.get_node("Art/AfterImageGenerator").call("stop_afterimages")
	grabbed_chain.anchor.chain_collision.disconnect(on_chain_collision)
	$"../../Art/AnimationTree".active = true
	super._end()
	
func on_jump():
	if not active: return
	entity.switch_action_state_name("NormalState")
	anim.get("parameters/playback").start("Grounded", true)
	
	grabbed_chain.player_just_detached()
	can_short_hop = true
	
	var vert = inp.input_direction.y
	if vert > 0.5:
		entity.velocity.y = 0
	
	else:
		entity.velocity.y = jmp_param.get_jump_power()
	SFXController.play_sound(jump_sound, global_position)
	
	var _link_rb: RigidBody2D = grabbed_chain.get_node("RigidBody2D")
	entity.velocity += _link_rb.linear_velocity
	entity.velocity.y = clamp(entity.velocity.y, -400, 0)
	entity.velocity.x = clamp(entity.velocity.x, -300, 300)

func on_orb():
	if not active: return
	if auta.can_orb and auta.unlocked_orb:
		var _link_rb: RigidBody2D = grabbed_chain.get_node("RigidBody2D")
		entity.velocity_true = _link_rb.linear_velocity
		entity.switch_action_state_name("OrbState")
		grabbed_chain.player_just_detached()


func play_animation_oneshot(_anim: String):
	anim.get("parameters/Grounded/playback").start(_anim, true)
	
func on_chain_collision(body: Node2D):
	if boost_dir != 0:
		boost_dir = 0
		entity.get_node("Art/AfterImageGenerator").call("stop_afterimages")
	
