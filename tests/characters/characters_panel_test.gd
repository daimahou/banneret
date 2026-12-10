extends GdUnitTestSuite

var _temp_dir: DirAccess
var _layouts_path: String
var _characters_path: String


func before_test() -> void:
	_temp_dir = DirAccess.create_temp("banneret-characters-panel")
	_layouts_path = _temp_dir.get_current_dir().path_join("layouts.json")
	_characters_path = _temp_dir.get_current_dir().path_join("characters.json")


func test_created_and_renamed_characters_come_back_after_a_relaunch() -> void:
	var panel := _open_characters_panel()
	_press(panel, "%CreateButton")
	_rename_selected(panel, "Aldric")
	_press(panel, "%CreateButton")
	_rename_selected(panel, "Brenna")
	_press(panel, "%CreateButton")
	_close_workstation(panel)

	var relaunched := _open_characters_panel()
	assert_array(_get_row_names(relaunched)).contains_exactly(["Aldric", "Brenna", Characters.NEW_NAME])


func test_characters_saved_without_uids_keep_the_uids_they_are_given() -> void:
	var file := FileAccess.open(_characters_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"characters": [{"name": "Aldric"}, {"name": "Brenna"}]}))
	file.close()
	_close_workstation(_open_characters_panel())
	var uids := _get_row_uids(_open_characters_panel())
	assert_array(uids).not_contains([ResourceUID.INVALID_ID])
	assert_array(_get_row_uids(_open_characters_panel())).contains_exactly(uids)


func test_a_blank_name_puts_the_old_one_back() -> void:
	var panel := _open_characters_panel()
	_press(panel, "%CreateButton")
	_rename_selected(panel, "Aldric")
	_rename_selected(panel, "")
	assert_array(_get_row_names(panel)).contains_exactly(["Aldric"])
	assert_array(_get_saved_names()).contains_exactly(["Aldric"])


func test_delete_removes_the_character_only_once_confirmed() -> void:
	var panel := _open_characters_panel()
	var delete_button := panel.get_node("%DeleteButton") as Button
	var dialog := panel.get_node("%DeleteDialog") as ConfirmationDialog
	assert_bool(delete_button.disabled).is_true()
	_press(panel, "%CreateButton")
	_rename_selected(panel, "Aldric")
	_get_rows(panel)[0].select(0)
	assert_bool(delete_button.disabled).is_false()

	delete_button.pressed.emit()
	assert_bool(dialog.visible).is_true()
	dialog.get_cancel_button().pressed.emit()
	assert_array(_get_saved_names()).contains_exactly(["Aldric"])

	delete_button.pressed.emit()
	dialog.get_ok_button().pressed.emit()
	assert_array(_get_row_names(panel)).is_empty()
	assert_array(_get_saved_names()).is_empty()
	assert_bool(delete_button.disabled).is_true()


func test_create_opens_the_name_editor_on_the_new_row_once_it_is_drawn() -> void:
	var panel := _open_characters_panel()
	_press(panel, "%CreateButton")
	_press(panel, "%CreateButton")
	await (panel.get_node("%Tree") as Tree).draw
	await get_tree().process_frame
	var tree := panel.get_node("%Tree") as Tree
	assert_object(tree.get_selected()).is_same(_get_rows(panel)[1])
	assert_bool(_is_name_editor_open(tree)).is_true()


func test_every_click_on_create_opens_the_name_editor_over_the_new_row() -> void:
	var panel := _open_characters_panel()
	var tree := panel.get_node("%Tree") as Tree
	for i in 3:
		await get_tree().process_frame
	for created_count in range(1, 4):
		_click(panel.get_node("%CreateButton"))
		for i in 4:
			await get_tree().process_frame
		assert_int(_get_rows(panel).size()).is_equal(created_count)
		var editor := _find_name_editor(tree)
		var row_position := tree.get_global_rect().position + tree.get_item_area_rect(tree.get_selected(), 0).position
		assert_vector(Vector2(editor.position)).is_equal_approx(row_position, Vector2(4, 4))
		editor.hide()


func test_activating_a_row_opens_the_name_editor() -> void:
	var panel := _open_characters_panel()
	_press(panel, "%CreateButton")
	_rename_selected(panel, "Aldric")
	var tree := panel.get_node("%Tree") as Tree
	assert_bool(_is_name_editor_open(tree)).is_false()
	tree.item_activated.emit()
	assert_bool(_is_name_editor_open(tree)).is_true()


func test_closing_the_panel_before_its_name_editor_opens_keeps_the_new_character() -> void:
	var panel := _open_characters_panel()
	_press(panel, "%CreateButton")
	_close_workstation(panel)
	await get_tree().process_frame
	assert_array(_get_saved_names()).contains_exactly([Characters.NEW_NAME])


func test_two_characters_tabs_in_the_workstation_stay_in_step() -> void:
	var dock := _open_workstation()
	dock._add_tab(&"Characters", dock._layout.get_groups()[0])
	var panels: Array = dock._panels.values()
	_press(panels[1], "%CreateButton")
	_rename_selected(panels[1], "Aldric")
	assert_array(_get_row_names(panels[0])).contains_exactly(["Aldric"])
	assert_array(_get_saved_names()).contains_exactly(["Aldric"])


func test_two_panels_on_the_same_characters_stay_in_step() -> void:
	var characters := Characters.new()
	var first := _show_characters_panel(characters)
	var second := _show_characters_panel(characters)
	_press(first, "%CreateButton")
	_press(second, "%CreateButton")
	_rename_selected(first, "Aldric")
	assert_array(_get_row_names(second)).contains_exactly(["Aldric", Characters.NEW_NAME])

	_get_rows(second)[1].select(0)
	_press(second, "%DeleteButton")
	(second.get_node("%DeleteDialog") as ConfirmationDialog).get_ok_button().pressed.emit()
	assert_array(_get_row_names(first)).contains_exactly(["Aldric"])
	assert_array(_get_row_names(second)).contains_exactly(["Aldric"])
	assert_bool((first.get_node("%DeleteButton") as Button).disabled).is_false()
	assert_bool((second.get_node("%DeleteButton") as Button).disabled).is_true()


func test_only_the_panel_that_pressed_create_opens_the_name_editor() -> void:
	var characters := Characters.new()
	var creating := _show_characters_panel(characters)
	var other := _show_characters_panel(characters)
	_press(creating, "%CreateButton")
	for i in 4:
		await get_tree().process_frame
	assert_bool(_is_name_editor_open(creating.get_node("%Tree"))).is_true()
	assert_bool(_is_name_editor_open(other.get_node("%Tree"))).is_false()
	assert_object((other.get_node("%Tree") as Tree).get_selected()).is_null()


func test_confirming_the_delete_of_a_character_already_deleted_changes_nothing() -> void:
	var characters := Characters.new()
	var panel := _show_characters_panel(characters)
	_press(panel, "%CreateButton")
	_press(panel, "%CreateButton")
	_get_rows(panel)[0].select(0)
	_press(panel, "%DeleteButton")
	characters.delete(characters.get_all()[0])
	(panel.get_node("%DeleteDialog") as ConfirmationDialog).get_ok_button().pressed.emit()
	assert_int(characters.get_all().size()).is_equal(1)
	assert_int(_get_rows(panel).size()).is_equal(1)
	assert_bool((panel.get_node("%DeleteButton") as Button).disabled).is_true()


func _show_characters_panel(characters: Characters) -> CharactersPanel:
	var panel: CharactersPanel = auto_free(preload("res://characters/characters_panel.tscn").instantiate())
	panel.size = Vector2(300, 300)
	add_child(panel)
	panel.show_characters(characters)
	panel.create_requested.connect(characters.create)
	panel.rename_requested.connect(characters.rename)
	panel.delete_requested.connect(characters.delete)
	return panel


func _open_characters_panel() -> CharactersPanel:
	var dock := _open_workstation()
	return dock._panels[dock._layout.get_tabs()[0]]


func _open_workstation() -> Dock:
	var main: Control = auto_free(preload("res://main.tscn").instantiate())
	main.set("layouts_path", _layouts_path)
	main.set("characters_path", _characters_path)
	add_child(main)
	return main.get_node("%Dock")


func _close_workstation(panel: CharactersPanel) -> void:
	var main := panel.get_parent()
	while main.get_parent() != self:
		main = main.get_parent()
	remove_child(main)


func _press(panel: CharactersPanel, button_path: String) -> void:
	(panel.get_node(button_path) as Button).pressed.emit()


func _rename_selected(panel: CharactersPanel, new_name: String) -> void:
	var tree := panel.get_node("%Tree") as Tree
	tree.edit_selected(true)
	var editor := _find_line_edit(tree)
	editor.text = new_name
	editor.text_submitted.emit(new_name)


func _is_name_editor_open(tree: Tree) -> bool:
	var editor := _find_line_edit(tree)
	return editor != null and editor.get_window().visible


func _find_line_edit(node: Node) -> LineEdit:
	for child in node.get_children(true):
		var line_edit := child as LineEdit if child is LineEdit else _find_line_edit(child)
		if line_edit:
			return line_edit
	return null


func _get_rows(panel: CharactersPanel) -> Array[TreeItem]:
	return (panel.get_node("%Tree") as Tree).get_root().get_children()


func _get_row_names(panel: CharactersPanel) -> Array:
	return _get_rows(panel).map(func(row: TreeItem) -> String: return row.get_text(0))


func _get_row_uids(panel: CharactersPanel) -> Array:
	return _get_rows(panel).map(func(row: TreeItem) -> int: return (row.get_metadata(0) as Character).uid)


func _get_saved_names() -> Array:
	return Characters.read_file(_characters_path).get_all().map(func(character: Character) -> String: return character.name)


func _click(control: Control) -> void:
	var at := control.get_viewport().get_final_transform() * control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		Input.parse_input_event(event)


func _find_name_editor(tree: Tree) -> Popup:
	for child in tree.get_children(true):
		if child is Popup:
			return child
	return null
