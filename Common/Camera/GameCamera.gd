class_name GameCamera

extends Camera2D

@export var do_fade_in: bool = true
@export var targets: Array[Node2D]
@export var target_override: bool = false
@export var position_override: bool = false
@export var target_position: Vector2
@export var ignore_boundaries: bool = false

static var instance: GameCamera

signal reached_position

var x_extents: Vector2
var y_extents: Vector2

var shake_amount: float = 0

var tween: Tween

var zoom_lock: bool

var speed_lines_visible: bool = false

var flat_color: ColorRect

var lerp_speed: float = 8

func _enter_tree() -> void:
	instance = self
	flat_color = $CanvasLayer/FlatColor
	if not targets.is_empty():
		get_camera_target()
		global_position = target_position
	if do_fade_in:
		flat_color.color = Color(0, 0, 0, 1)
		get_tree().create_tween().tween_property(flat_color, "color", Color(0.032, 0.062, 0.194, 0.0), 2)

func lerp_zoom(_target: int, _trans_time: float = 0.3) -> void:
	if zoom_lock: return
	zoom_lock = true
	var _to_size = get_viewport_rect().size/_target
	var _extents_size = get_extents_size()

	if _extents_size.x < _to_size.x:
		_target = roundi(get_viewport_rect().size.x / _extents_size.x)
	if _extents_size.y < _to_size.y:
		_target = roundi(get_viewport_rect().size.y / _extents_size.y)
		
	if _trans_time == 0.0:
		zoom = Vector2.ONE * _target
		zoom_lock = false
		return
	var _targf: float = float(_target)
	if tween == null:
		tween = create_tween()
	else:
		tween.kill()
		tween = create_tween()
	tween.tween_property(self, "zoom", Vector2.ONE * _targf, _trans_time).set_trans(Tween.TRANS_SINE)
	zoom_lock = false

func _physics_process(_delta: float) -> void:
	if !position_override:
		var _cs = get_camera_size()
		get_camera_target()
		global_position = global_position.lerp(target_position, lerp_speed * _delta)
		if lerp_speed <= 8:
			lerp_speed += 16 * _delta
		if not ignore_boundaries:
			global_position.x = clamp(global_position.x, x_extents.x + _cs.x/2, x_extents.y - _cs.x/2)
			global_position.y = clamp(global_position.y, y_extents.x + _cs.y/2, y_extents.y - _cs.y/2)
		
	if shake_amount > 0:
		global_position += Vector2(randf_range(-shake_amount, shake_amount), randf_range(-shake_amount, shake_amount))
	
	$CanvasLayer/SpeedLines.speed_scale = 1.0/Engine.time_scale
	if speed_lines_visible: 
		$CanvasLayer/SpeedLines.modulate.a = move_toward($CanvasLayer/SpeedLines.modulate.a, 0.4, _delta / Engine.time_scale)
	else:
		$CanvasLayer/SpeedLines.modulate.a = move_toward($CanvasLayer/SpeedLines.modulate.a, 0, _delta / Engine.time_scale)
	
func get_camera_size():
	return get_viewport_rect().size/zoom.x
	
func get_camera_target() -> void:
	if !target_override:
		var _avg_pos: Vector2 = Vector2.ZERO
		for _target in targets:
			_avg_pos += _target.global_position
		target_position = _avg_pos / targets.size()

func set_extents(_x_extents: Vector2, _y_extents: Vector2):
	x_extents = _x_extents
	y_extents = _y_extents

func get_extents_size() -> Vector2:
	return Vector2(abs(x_extents.y - x_extents.x), abs(x_extents.x - x_extents.y))
	
func shake_screen(_amount: float, _duration: float):
	if shake_amount > _amount: return
	shake_amount = _amount
	await get_tree().create_timer(_duration).timeout
	shake_amount = 0

func override_target(_target_position: Vector2, _ignore_boundaries: bool = true):
	ignore_boundaries = _ignore_boundaries
	target_override = true
	target_position = _target_position

func unoverride_target():
	ignore_boundaries = false
	target_override = false
	
func snap_to_target():
	get_camera_target()
	global_position = target_position
	if not ignore_boundaries:
		var _cs = get_camera_size()
		global_position.x = clamp(global_position.x, x_extents.x + _cs.x/2, x_extents.y - _cs.x/2)
		global_position.y = clamp(global_position.y, y_extents.x + _cs.y/2, y_extents.y - _cs.y/2)
	
func retarget(_target):
	targets.clear()
	targets.append(_target)
	target_override = false
	position_override = false

func retarget_multiple(_target: Array[Node2D]):
	targets = _target
	target_override = false
	position_override = false
	

func lerp_to_position(_target: Vector2, _time: float):
	ignore_boundaries = true
	target_override = true
	var _tween = get_tree().create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC).tween_property(self, "global_position", _target, _time)
	await _tween.finished
	target_position = _target
	emit_signal("reached_position")
	
func set_speed_line_visibility(_visible: bool):
	speed_lines_visible = _visible
