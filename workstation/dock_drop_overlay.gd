# Laid over the dock while a tab is dragged: it marks where the tab would land, and drops it there.
class_name DockDropOverlay
extends Control

signal tab_dropped(panel_name: StringName, target: DockDropTarget)

const DRAG_KEY := &"dock_panel_name"
const FILL_COLOR := Color(0.38, 0.47, 0.96, 0.16)
const BORDER_COLOR := Color(0.38, 0.47, 0.96, 0.9)

# Takes a point in the overlay's space and returns the DockDropTarget under it, or null over no group.
var find_target: Callable
# Null while the pointer is over no group.
var _target: DockDropTarget


static func is_tab_drag(data: Variant) -> bool:
	return data is Dictionary and (data as Dictionary).has(DRAG_KEY)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN and is_tab_drag(get_viewport().gui_get_drag_data()):
		mouse_filter = MOUSE_FILTER_STOP
	elif what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT:
		_show_target(null)
	if what == NOTIFICATION_DRAG_END:
		mouse_filter = MOUSE_FILTER_IGNORE


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	_show_target(find_target.call(at_position) if is_tab_drag(data) else null)
	return _target != null


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var target := _target
	_show_target(null)
	tab_dropped.emit(data[DRAG_KEY], target)


func _show_target(target: DockDropTarget) -> void:
	_target = target
	queue_redraw()


func _draw() -> void:
	if _target:
		draw_rect(_target.rect, FILL_COLOR)
		draw_rect(_target.rect, BORDER_COLOR, false, 2.0)
