# Where a dock group shows its current panel. The panel stays in the dock's panel layer and is laid over the slot.
class_name DockPanelSlot
extends Control

# Null for a group with no panels.
var panel: Control:
	set(value):
		panel = value
		_fit_panel()


func _ready() -> void:
	set_notify_transform(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED or what == NOTIFICATION_RESIZED:
		_fit_panel()


func _fit_panel() -> void:
	if panel and is_inside_tree():
		panel.global_position = global_position
		panel.size = size
