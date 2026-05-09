extends Node
class_name BattleCameraController


const MIN_ZOOM: float = 0.75
const MAX_ZOOM: float = 1.6
const ZOOM_STEP: float = 0.10
const ROTATION_STEP_DEGREES: float = 90.0

var battlefield_pivot: Node2D = null
var battle_ui: BattleUI = null
var default_center: Vector2 = Vector2.ZERO
var board_pixel_size: Vector2 = Vector2.ZERO
var current_zoom: float = 1.0
var current_rotation_steps: int = 0
var pan_offset: Vector2 = Vector2.ZERO
var _is_drag_panning: bool = false
var _last_drag_screen_position: Vector2 = Vector2.ZERO
var _active_pan_button: int = -1
var _active_touch_index: int = -1


func setup(pivot_node: Node2D, battle_ui_node: BattleUI = null) -> void:
	battlefield_pivot = pivot_node
	battle_ui = battle_ui_node
	_apply_transform()


func configure_view(viewport_size: Vector2, board_size: Vector2) -> void:
	board_pixel_size = board_size
	var board_origin: Vector2 = Vector2(
		floor((viewport_size.x - board_pixel_size.x) * 0.5),
		floor((viewport_size.y - board_pixel_size.y) * 0.5 - 24.0)
	)
	board_origin.x = max(board_origin.x, 32.0)
	board_origin.y = max(board_origin.y, 96.0)
	default_center = board_origin + board_pixel_size * 0.5
	_clamp_pan(viewport_size)
	_apply_transform()


func handle_input(event: InputEvent) -> bool:
	if battlefield_pivot == null:
		return false
	if battle_ui != null and battle_ui.is_pause_menu_open():
		if event is InputEventMouseMotion and _is_drag_panning:
			return true
		return false
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT or mouse_event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_drag_panning = mouse_event.pressed
			_active_pan_button = mouse_event.button_index if mouse_event.pressed else -1
			if not mouse_event.pressed:
				_active_touch_index = -1
			_last_drag_screen_position = mouse_event.position
			return true
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP and mouse_event.pressed:
			_set_zoom(current_zoom + ZOOM_STEP)
			return true
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse_event.pressed:
			_set_zoom(current_zoom - ZOOM_STEP)
			return true
	elif event is InputEventMouseMotion and _is_drag_panning:
		var motion_event: InputEventMouseMotion = event
		if _active_pan_button == MOUSE_BUTTON_RIGHT and (motion_event.button_mask & MOUSE_BUTTON_MASK_RIGHT) == 0:
			_is_drag_panning = false
			_active_pan_button = -1
			return false
		if _active_pan_button == MOUSE_BUTTON_MIDDLE and (motion_event.button_mask & MOUSE_BUTTON_MASK_MIDDLE) == 0:
			_is_drag_panning = false
			_active_pan_button = -1
			return false
		var delta: Vector2 = motion_event.position - _last_drag_screen_position
		_last_drag_screen_position = motion_event.position
		pan_offset += delta
		_clamp_pan(get_viewport().get_visible_rect().size)
		_apply_transform()
		return true
	elif event is InputEventScreenTouch:
		var touch_event: InputEventScreenTouch = event
		if touch_event.pressed:
			if _active_touch_index != -1 and _active_touch_index != touch_event.index:
				return false
			_is_drag_panning = true
			_active_pan_button = -2
			_active_touch_index = touch_event.index
		else:
			if _active_touch_index != touch_event.index:
				return false
			_is_drag_panning = false
			_active_pan_button = -1
			_active_touch_index = -1
		_last_drag_screen_position = touch_event.position
		return true
	elif event is InputEventScreenDrag:
		var drag_event: InputEventScreenDrag = event
		if _active_pan_button != -2 or drag_event.index != _active_touch_index:
			return false
		pan_offset += drag_event.relative
		_last_drag_screen_position = drag_event.position
		_clamp_pan(get_viewport().get_visible_rect().size)
		_apply_transform()
		return true
	elif event is InputEventKey and event.pressed and not event.echo:
		var key_event: InputEventKey = event
		if key_event.keycode == KEY_Q:
			rotate_left()
			return true
		if key_event.keycode == KEY_E:
			rotate_right()
			return true
		if key_event.keycode == KEY_R:
			reset_view()
			return true
	return false


func rotate_left() -> void:
	current_rotation_steps = posmod(current_rotation_steps - 1, 4)
	_apply_transform()


func rotate_right() -> void:
	current_rotation_steps = posmod(current_rotation_steps + 1, 4)
	_apply_transform()


func reset_view() -> void:
	current_zoom = 1.0
	current_rotation_steps = 0
	pan_offset = Vector2.ZERO
	_apply_transform()


func _set_zoom(value: float) -> void:
	current_zoom = clampf(value, MIN_ZOOM, MAX_ZOOM)
	_clamp_pan(get_viewport().get_visible_rect().size)
	_apply_transform()


func _clamp_pan(viewport_size: Vector2) -> void:
	if board_pixel_size == Vector2.ZERO:
		pan_offset = Vector2.ZERO
		return
	var rotated_size: Vector2 = board_pixel_size
	if abs(current_rotation_steps % 2) == 1:
		rotated_size = Vector2(board_pixel_size.y, board_pixel_size.x)
	var max_pan_x: float = max(160.0, rotated_size.x * current_zoom - viewport_size.x * 0.35)
	var max_pan_y: float = max(120.0, rotated_size.y * current_zoom - viewport_size.y * 0.35)
	pan_offset.x = clampf(pan_offset.x, -max_pan_x, max_pan_x)
	pan_offset.y = clampf(pan_offset.y, -max_pan_y, max_pan_y)


func _apply_transform() -> void:
	if battlefield_pivot == null:
		return
	battlefield_pivot.position = default_center + pan_offset
	battlefield_pivot.scale = Vector2.ONE * current_zoom
	battlefield_pivot.rotation_degrees = current_rotation_steps * ROTATION_STEP_DEGREES
