class_name SnappingScroll
extends ScrollContainer

## A ScrollContainer that snaps to row boundaries after scrolling stops.
## Handles mouse drag, touchpad gestures, and scroll wheel.

const GESTURE_IDLE_THRESHOLD := 0.4

var row_height: int = 28
var _snap_tween: Tween
var _scroll_held := false
var _snap_pending := false
var _last_gesture_time := 0.0

func _init(p_row_height: int, visible_rows: int) -> void:
	row_height = p_row_height
	custom_minimum_size.y = p_row_height * visible_rows
	size_flags_vertical = Control.SIZE_FILL
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

func _ready() -> void:
	get_v_scroll_bar().value_changed.connect(_on_scroll_changed)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_scroll_held = true
			if _snap_tween and _snap_tween.is_running():
				_snap_tween.kill()
		else:
			_scroll_held = false
			if _snap_pending:
				_snap_pending = false
				_schedule_snap()
	elif event is InputEventPanGesture:
		_last_gesture_time = Time.get_ticks_msec() / 1000.0

func _is_gesture_active() -> bool:
	return (Time.get_ticks_msec() / 1000.0 - _last_gesture_time) < GESTURE_IDLE_THRESHOLD

func _on_scroll_changed(_value: float) -> void:
	if _snap_tween and _snap_tween.is_running():
		return
	_schedule_snap()

func _schedule_snap() -> void:
	if _snap_tween and _snap_tween.is_running():
		_snap_tween.kill()
	_snap_tween = create_tween()
	_snap_tween.tween_callback(_snap_scroll).set_delay(0.25)

func _snap_scroll() -> void:
	if _scroll_held or _is_gesture_active():
		_snap_pending = true
		_schedule_snap()
		return
	var current := scroll_vertical
	var snapped_val := roundi(float(current) / row_height) * row_height
	if snapped_val == current:
		return
	_snap_tween = create_tween()
	_snap_tween.tween_property(self, "scroll_vertical", snapped_val, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
