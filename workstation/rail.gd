# A side of the dock holding the rail's tab groups. Collapsed, it hides until opened; unpinned, it also hides while a centre group is maximised.
class_name Rail
extends MarginContainer

signal pinned_changed(is_pinned: bool)

@export var collapse_text: String

var is_collapsed := false
var is_pinned := true
var is_dock_maximised := false:
	set(value):
		is_dock_maximised = value
		_update_visibility()


func open() -> void:
	is_collapsed = false
	if is_dock_maximised and not is_pinned:
		is_pinned = true
		pinned_changed.emit(true)
	_update_visibility()


func collapse() -> void:
	is_collapsed = true
	_update_visibility()


func set_pinned(pinned: bool) -> void:
	is_pinned = pinned
	_update_visibility()


func _update_visibility() -> void:
	visible = not is_collapsed and (is_pinned or not is_dock_maximised)
