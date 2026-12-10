extends GdUnitTestSuite


func test_switching_and_relaunching_restore_saved_and_working_divider_offsets() -> void:
	var temp_dir := DirAccess.create_temp("banneret-layout-selector")
	var path := temp_dir.get_current_dir().path_join("layouts.json")
	var main := _open_workstation(path)
	var dock := main.get_node("%Dock") as Dock
	var selector := main.get_node("%LayoutSelector") as LayoutSelector
	var combat := dock.find_child("Combat", true, false) as Control
	_resize_split(dock, 80)
	assert_bool(selector.has_theme_color_override(&"font_color")).is_true()
	selector._name_dialog_action = LayoutSelector.Action.SAVE_AS
	selector.get_node("NameDialog/NameEdit").text = "Wide"
	selector._apply_name()
	assert_bool(selector.has_theme_color_override(&"font_color")).is_false()
	_resize_split(dock, 120)
	selector._choose(DockPresets.DEFAULT_NAME)
	selector._choose("Wide")
	assert_int(_split(dock).split_offsets[0]).is_equal(80)
	assert_object(dock.find_child("Combat", true, false)).is_same(combat)
	_resize_split(dock, 120)
	remove_child(main)

	var relaunched := _open_workstation(path)
	var restored_dock := relaunched.get_node("%Dock") as Dock
	var restored_selector := relaunched.get_node("%LayoutSelector") as LayoutSelector
	assert_str(restored_selector.text).starts_with("Wide")
	assert_bool(restored_selector.has_theme_color_override(&"font_color")).is_true()
	assert_int(_split(restored_dock).split_offsets[0]).is_equal(120)


func _open_workstation(path: String) -> Control:
	var main: Control = auto_free(preload("res://main.tscn").instantiate())
	main.set("layouts_path", path)
	add_child(main)
	return main


func _resize_split(dock: Dock, offset: int) -> void:
	var split := _split(dock)
	split.split_offsets = PackedInt32Array([offset])
	split.drag_ended.emit()


func _split(dock: Dock) -> SplitContainer:
	return dock.find_children("*", "SplitContainer", false, false)[0]
