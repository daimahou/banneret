extends GdUnitTestSuite

var _dock: Dock
var _stats: Rail
var _inspector: Rail
var _show_stats: Button
var _show_inspector: Button
var _temp_dir: DirAccess


func before_test() -> void:
	_temp_dir = DirAccess.create_temp("banneret-rail-test")
	var main: Control = auto_free(preload("res://main.tscn").instantiate())
	main.set("layouts_path", _temp_dir.get_current_dir().path_join("layouts.json"))
	add_child(main)
	_dock = main.get_node("%Dock")
	_stats = main.get_node("%StatsRail")
	_inspector = main.get_node("%InspectorRail")
	_show_stats = main.get_node("%StatsRailButton")
	_show_inspector = main.get_node("%InspectorRailButton")


func test_each_rail_has_its_own_collapse_and_reopen_controls() -> void:
	assert_bool(_stats.visible).is_true()
	assert_bool(_inspector.visible).is_true()
	assert_bool(_show_stats.visible).is_false()
	assert_bool(_show_inspector.visible).is_false()
	_collapse(_stats)
	assert_bool(_stats.visible).is_false()
	assert_bool(_show_stats.visible).is_true()
	assert_bool(_inspector.visible).is_true()
	assert_bool(_show_inspector.visible).is_false()
	_collapse(_inspector)
	assert_bool(_inspector.visible).is_false()
	assert_bool(_show_inspector.visible).is_true()
	_show_stats.pressed.emit()
	assert_bool(_stats.visible).is_true()
	assert_bool(_show_stats.visible).is_false()
	assert_bool(_inspector.visible).is_false()
	_show_inspector.pressed.emit()
	assert_bool(_inspector.visible).is_true()
	assert_bool(_show_inspector.visible).is_false()


func test_maximise_hides_unpinned_rails_and_restore_keeps_collapsed_rails_closed() -> void:
	_pin_button(_stats).button_pressed = false
	_toggle_maximise()
	assert_bool(_stats.visible).is_false()
	assert_bool(_show_stats.visible).is_true()
	assert_bool(_inspector.visible).is_true()
	_collapse(_inspector)
	_toggle_maximise()
	assert_bool(_stats.visible).is_true()
	assert_bool(_show_stats.visible).is_false()
	assert_bool(_inspector.visible).is_false()
	assert_bool(_show_inspector.visible).is_true()


func test_reopening_a_rail_during_maximise_pins_it() -> void:
	var pin := _pin_button(_stats)
	pin.button_pressed = false
	_toggle_maximise()
	_show_stats.pressed.emit()
	assert_bool(_stats.visible).is_true()
	assert_bool(_show_stats.visible).is_false()
	assert_bool(pin.button_pressed).is_true()
	_toggle_maximise()
	_toggle_maximise()
	assert_bool(_stats.visible).is_true()


func _pin_button(rail: Rail) -> Button:
	return rail.get_node("Column/Header/Row/PinButton")


func _collapse(rail: Rail) -> void:
	var button := rail.get_node("Column/Header/Row/CollapseButton") as Button
	button.pressed.emit()


func _toggle_maximise() -> void:
	var group: DockGroupView = _dock.find_children("*", "DockGroupView", true, false)[0]
	group.maximise_toggled.emit()
