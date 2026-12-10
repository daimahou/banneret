extends GdUnitTestSuite


func test_switching_and_relaunching_restore_saved_and_working_layouts() -> void:
	var temp_dir := DirAccess.create_temp("banneret-layout-selector")
	var path := temp_dir.get_current_dir().path_join("layouts.json")
	var main := _open_workstation(path)
	var dock := main.get_node("%Dock") as Dock
	var selector := main.get_node("%LayoutSelector") as LayoutSelector
	dock._close_tab(dock._layout.get_tabs()[0])
	assert_bool(selector.has_theme_color_override(&"font_color")).is_true()
	selector._name_dialog_action = LayoutSelector.Action.SAVE_AS
	selector.get_node("NameDialog/NameEdit").text = "Empty"
	selector._apply_name()
	assert_bool(selector.has_theme_color_override(&"font_color")).is_false()
	selector._choose(DockPresets.DEFAULT_NAME)
	var characters := _get_panel(dock)
	assert_bool(characters.is_visible_in_tree()).is_true()
	selector._choose("Empty")
	assert_array(dock._layout.get_tabs()).is_empty()
	await get_tree().process_frame
	assert_bool(is_instance_valid(characters)).is_false()
	dock._add_tab(&"Characters", dock._layout.get_groups()[0])
	remove_child(main)

	var relaunched := _open_workstation(path)
	var restored_selector := relaunched.get_node("%LayoutSelector") as LayoutSelector
	assert_str(restored_selector.text).starts_with("Empty")
	assert_bool(restored_selector.has_theme_color_override(&"font_color")).is_true()
	assert_bool(_get_panel(relaunched.get_node("%Dock")).is_visible_in_tree()).is_true()


func _open_workstation(path: String) -> Control:
	var main: Control = auto_free(preload("res://main.tscn").instantiate())
	main.set("layouts_path", path)
	main.set("characters_path", path.get_base_dir().path_join("characters.json"))
	add_child(main)
	return main


func _get_panel(dock: Dock) -> Control:
	return dock._panels[dock._layout.get_tabs()[0]]
