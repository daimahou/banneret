extends GdUnitTestSuite

var _dock: Dock
var _left: Rail
var _right: Rail
var _show_left: Button
var _show_right: Button
var _temp_dir: DirAccess


func before_test() -> void:
	_temp_dir = DirAccess.create_temp("banneret-rail-test")
	var main: Control = auto_free(preload("res://main.tscn").instantiate())
	main.set("layouts_path", _temp_dir.get_current_dir().path_join("layouts.json"))
	add_child(main)
	_dock = main.get_node("%Dock")
	_left = _dock.get_rail(SIDE_LEFT)
	_right = _dock.get_rail(SIDE_RIGHT)
	_show_left = main.get_node("%LeftRailButton")
	_show_right = main.get_node("%RightRailButton")


func test_each_rail_has_its_own_collapse_and_reopen_controls() -> void:
	assert_bool(_left.visible).is_true()
	assert_bool(_right.visible).is_true()
	assert_bool(_show_left.visible).is_false()
	assert_bool(_show_right.visible).is_false()
	_collapse(_left)
	assert_bool(_left.visible).is_false()
	assert_bool(_show_left.visible).is_true()
	assert_bool(_right.visible).is_true()
	assert_bool(_show_right.visible).is_false()
	_collapse(_right)
	assert_bool(_right.visible).is_false()
	assert_bool(_show_right.visible).is_true()
	_show_left.pressed.emit()
	assert_bool(_left.visible).is_true()
	assert_bool(_show_left.visible).is_false()
	assert_bool(_right.visible).is_false()
	_show_right.pressed.emit()
	assert_bool(_right.visible).is_true()
	assert_bool(_show_right.visible).is_false()


func test_maximise_hides_unpinned_rails_and_restore_keeps_collapsed_rails_closed() -> void:
	_pin_button(_left).button_pressed = false
	_toggle_maximise()
	assert_bool(_left.visible).is_false()
	assert_bool(_show_left.visible).is_true()
	assert_bool(_right.visible).is_true()
	_collapse(_right)
	_toggle_maximise()
	assert_bool(_left.visible).is_true()
	assert_bool(_show_left.visible).is_false()
	assert_bool(_right.visible).is_false()
	assert_bool(_show_right.visible).is_true()


func test_reopening_a_rail_during_maximise_pins_it() -> void:
	_pin_button(_left).button_pressed = false
	_toggle_maximise()
	_show_left.pressed.emit()
	assert_bool(_left.visible).is_true()
	assert_bool(_show_left.visible).is_false()
	assert_bool(_pin_button(_left).button_pressed).is_true()
	_toggle_maximise()
	_toggle_maximise()
	assert_bool(_left.visible).is_true()


func test_an_unpinned_rail_hides_its_panels_while_a_centre_group_is_maximised() -> void:
	var characters := _dock.find_child("CharactersPanel", true, false) as Control
	var target := DockDropTarget.new()
	target.group = _dock._layout.get_rail_groups(SIDE_LEFT)[0]
	_dock._drop_tab(&"Characters", target)
	assert_bool(characters.is_visible_in_tree()).is_true()
	_pin_button(_left).button_pressed = false
	_toggle_maximise()
	assert_bool(characters.is_visible_in_tree()).is_false()
	_toggle_maximise()
	assert_bool(characters.is_visible_in_tree()).is_true()


func _pin_button(rail: Rail) -> Button:
	return _first_group_view(rail).get_node("Column/Header/Row/PinButton")


func _collapse(rail: Rail) -> void:
	var button := _first_group_view(rail).get_node("Column/Header/Row/CollapseButton") as Button
	button.pressed.emit()


func _first_group_view(parent: Node) -> DockGroupView:
	return parent.find_children("*", "DockGroupView", true, false)[0]


func _toggle_maximise() -> void:
	_first_group_view(_dock.get_node("%Center")).maximise_toggled.emit()
