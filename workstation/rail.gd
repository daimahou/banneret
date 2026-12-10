# A side panel of the workstation. Collapsed, it hides until opened; unpinned, it also hides while a dock group is maximised.
class_name Rail
extends PanelContainer

var is_collapsed := false
var is_pinned := true
var is_dock_maximised := false:
	set(value):
		is_dock_maximised = value
		_update_visibility()

@onready var _header: RailHeader = $Column/Header


func _ready() -> void:
	_header.collapse_pressed.connect(_collapse)
	_header.pin_toggled.connect(_set_pinned)


func open() -> void:
	is_collapsed = false
	if is_dock_maximised and not is_pinned:
		is_pinned = true
		_header.show_pinned(true)
	_update_visibility()


func _collapse() -> void:
	is_collapsed = true
	_update_visibility()


func _set_pinned(pinned: bool) -> void:
	is_pinned = pinned
	_update_visibility()


func _update_visibility() -> void:
	visible = not is_collapsed and (is_pinned or not is_dock_maximised)
