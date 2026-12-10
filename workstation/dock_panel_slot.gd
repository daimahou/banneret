# Where a dock group shows its current panel. The panel stays in the dock's panel layer and is laid over the slot.
# A panel not on show is parked far outside the window.
class_name DockPanelSlot
extends Control

const PARKED_POSITION := Vector2(-100000, -100000)

# Null for a group with no panels.
var panel: Control:
	set(value):
		panel = value
		_fit_panel()


static func park(panel: Control) -> void:
	panel.position = PARKED_POSITION


static func is_parked(panel: Control) -> bool:
	return panel.position == PARKED_POSITION


func _ready() -> void:
	set_notify_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED or what == NOTIFICATION_RESIZED:
		_fit_panel()


func _fit_panel() -> void:
	if panel and is_inside_tree():
		panel.global_position = global_position
		panel.size = size
