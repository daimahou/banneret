class_name RailHeader
extends PanelContainer

signal collapse_pressed
signal pin_toggled(is_pinned: bool)

@export var title: String
@export var collapse_text: String

@onready var _pin_button: Button = $Row/PinButton


func _ready() -> void:
	$Row/Title.text = title
	$Row/CollapseButton.text = collapse_text
	$Row/CollapseButton.pressed.connect(collapse_pressed.emit)
	_pin_button.toggled.connect(_toggle_pin)


func show_pinned(is_pinned: bool) -> void:
	_pin_button.set_pressed_no_signal(is_pinned)
	_show_pin_state(is_pinned)


func _toggle_pin(is_pinned: bool) -> void:
	_show_pin_state(is_pinned)
	pin_toggled.emit(is_pinned)


func _show_pin_state(is_pinned: bool) -> void:
	_pin_button.text = "◉" if is_pinned else "○"
	_pin_button.tooltip_text = "Unpin" if is_pinned else "Pin"
