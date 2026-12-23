extends ActionState

var land_fx_pool = CommonObjectPools.get_node("Land")
var auta: Auta
var inp: InputManager
var anim: AnimationTree

var mov_param: EntityMovementParameters
var jmp_param: EntityJumpParameters
var can_short_hop: bool

@export var jump_sound: AudioStream
@export var land_sound: AudioStream
@onready var ledge_grab_area: Area2D = $"../../SpecialAttributes/LedgeClimbDetector/Area2D"
@onready var ledge_grab_ray: RayCast2D = $"../../SpecialAttributes/LedgeClimbDetector/RayCast2D"
@onready var ledge_grab_pivot: Node2D = $"../../SpecialAttributes/LedgeClimbDetector"

var coyote_time_max: float = 0.07
var coyote_time: float = 0.07

func _ready() -> void:
	super._ready()
	inp = entity.get_node("GenericAttributes/InputManager")
	mov_param = entity.parameters["movement"]
	jmp_param = entity.parameters["jump"]
	anim = entity.get_node("Art/AnimationTree")
	inp.action_a_just_pressed.connect(on_jump)
	inp.action_b_just_pressed.connect(on_attack)
	inp.action_c_just_pressed.connect(on_orb)
	entity.just_grounded.connect(just_grounded)
	auta = entity as Auta

func _start() -> void:
	super._start()
	entity.get_node("EnvironmentBox").set_deferred("shape", mov_param.collision_shape)
	entity.get_node("EnvironmentBox").position = mov_param.collision_shape_position
	can_short_hop = false
	
func _physics_process(delta: float) -> void:
	super._process(delta)
	
	if entity.is_on_floor():
		coyote_time = coyote_time_max
	else:
		coyote_time = move_toward(coyote_time, 0, delta)
		
	if not active: return
	
	#Accelerate and decelerate
	var hor = inp.input_direction.x
	if abs(hor) > 0.5 && (sign(hor) == sign(entity.velocity.x) || entity.velocity.x == 0):
		entity.accelerate_x(mov_param.get_acceleration(entity) * delta * sign(hor), sign(hor) * mov_param.get_max_speed(), true)
		if abs(entity.velocity.x) < mov_param.get_initial_speed(entity):
			entity.velocity.x = mov_param.get_initial_speed(entity) * sign(hor)
	
	if abs(hor) > 0.5 && sign(hor) != sign(entity.velocity.x):
		entity.accelerate_x(mov_param.get_reverse_acceleration(entity) * delta, 0, false)
		

	var _norm := entity.get_floor_normal()
	var _slope_influence = 1.0 if hor < 0.5 else mov_param.slope_uphill_influence if sign(entity.velocity.x) != sign(_norm.x) else mov_param.slope_downhill_influence
	var _amount: float = _norm.x * entity.gravity * _slope_influence * delta
	entity.accelerate_x(_amount, mov_param.absolute_limit * sign(_norm.x), true)
	
	if abs(hor) < 0.5 or sign(hor) == -sign(entity.velocity.x):
		entity.accelerate_x(mov_param.get_deceleration(entity) * delta, 0, false)
		if abs(entity.velocity.x) < mov_param.get_minimum_speed(entity):
			entity.velocity.x = 0
	
	#Turn the player around
	var _flip_h = entity.get_node("Art").flip_h
	if(entity.velocity.x != 0 and entity.is_on_floor()):
		entity.get_node("Art").flip_h = entity.velocity.x < 0
		entity.get_node("SpecialAttributes/Hitboxes").scale = Vector2(sign(entity.velocity.x), 1.0)
		if(entity.get_node("Art").flip_h != _flip_h):
			play_animation_oneshot("Turn")
	
	#Update gravity
	if(entity.velocity.y > jmp_param.falling_threshold): can_short_hop = false
	var _do_short_hop = can_short_hop and not inp.action_a_pressed
	entity.gravity = jmp_param.get_gravity(entity, jmp_param.short_hop_gravity_scale if _do_short_hop else 1.0)
	entity.velocity.y = min(entity.velocity.y, jmp_param.max_falling_speed)
	
	#Ledge Grab
	if abs(hor) > 0.25:
		ledge_grab_pivot.scale.x = sign(hor)
		if anim.get("parameters/playback").get_current_node() != "LedgeGrab":
			if entity.is_on_wall() and entity.velocity.y >= -40:
				if not ledge_grab_area.has_overlapping_bodies():
					if ledge_grab_ray.is_colliding():
						GameCamera.instance.lerp_speed = 3
						entity.get_node("Art").flip_h = entity.velocity.x < 0
						entity.global_position = ledge_grab_ray.get_collision_point() + Vector2(-6 * ledge_grab_pivot.scale.x, -10)
						anim.get("parameters/playback").start("LedgeGrab", true)
						await get_tree().process_frame
						entity.velocity.y = 0
										
	if entity.is_on_floor(): 
		entity.get_node("Art/AfterImageGenerator").call("stop_afterimages")
		if inp.input_direction.y > 0.3:
			entity.switch_action_state_name("DuckState")
	
	var _art: Sprite2D = entity.get_node("Art")
	var _to_angle: float = 0
	_art.rotation = lerp_angle(_art.rotation,_to_angle,delta * 10)
	

func _end() -> void:
	super._end()
	
func on_jump():
	if not active: return
	if(coyote_time > 0):
		can_short_hop = true
		coyote_time = 0
		entity.velocity.y = jmp_param.get_jump_power()
		SFXController.play_sound(jump_sound, global_position)

func on_attack():
	if not active: return
	entity.switch_action_state_name("AttackState")
		
func on_orb():
	if not active: return
	if auta.can_orb and auta.unlocked_orb:
		entity.switch_action_state_name("OrbState")

#Grounded animation handler
func just_grounded(_normal: Vector2, _velocity: Vector2, _position: Vector2):
	if _velocity.y < 60: return
	
	SFXController.play_sound(land_sound, global_position)
	var fx: Node2D = land_fx_pool.spawn_object()
	if fx != null:
		fx.global_position = entity.global_position + Vector2.DOWN*8;
		fx.rotation = entity.get_floor_angle() * sign(entity.get_floor_normal().x)
		
	if not active: return
	if not anim.active: return
	play_animation_oneshot("Land")

func play_animation_oneshot(_anim: String):
	anim.get("parameters/Grounded/playback").start(_anim, true)
