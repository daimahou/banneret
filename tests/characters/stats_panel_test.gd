extends GdUnitTestSuite

var _characters: Characters
var _temp_dir: DirAccess
var _characters_path: String
var _layouts_path: String


func before_test() -> void:
	_characters = Characters.new()
	_temp_dir = DirAccess.create_temp("banneret-stats-panel")
	_characters_path = _temp_dir.get_current_dir().path_join("characters.json")
	_layouts_path = _temp_dir.get_current_dir().path_join("layouts.json")


func test_the_dropdown_lists_no_character_then_every_character_in_order() -> void:
	_create_character("Aldric")
	_create_character("Brenna")
	var panel := _add_stats_panel()
	assert_array(_get_item_texts(panel)).contains_exactly([StatsPanel.NO_CHARACTER, "Aldric", "Brenna"])
	assert_str(_get_button(panel).text).is_equal(StatsPanel.NO_CHARACTER)


func test_the_dropdown_follows_created_renamed_and_deleted_characters() -> void:
	var aldric := _create_character("Aldric")
	var panel := _add_stats_panel()
	_create_character("Brenna")
	_characters.rename(aldric, "Alda")
	assert_array(_get_item_texts(panel)).contains_exactly([StatsPanel.NO_CHARACTER, "Alda", "Brenna"])
	_characters.delete(aldric)
	assert_array(_get_item_texts(panel)).contains_exactly([StatsPanel.NO_CHARACTER, "Brenna"])


func test_deleting_a_character_above_the_chosen_one_keeps_it_chosen() -> void:
	var aldric := _create_character("Aldric")
	_create_character("Brenna")
	var cora := _create_character("Cora")
	var panel := _add_stats_panel()
	_pick(panel, cora)
	_characters.delete(aldric)
	var button := _get_button(panel)
	assert_object(button.get_item_metadata(button.selected)).is_same(cora)
	_characters.rename(cora, "Corin")
	assert_str(button.text).is_equal("Corin")


func test_deleting_the_chosen_character_shows_no_character_without_changing_settings() -> void:
	var aldric := _create_character("Aldric")
	var panel := _add_stats_panel()
	_pick(panel, aldric)
	var changes: Array[int] = [0]
	panel.settings_changed.connect(func() -> void: changes[0] += 1)
	_characters.delete(aldric)
	assert_str(_get_button(panel).text).is_equal(StatsPanel.NO_CHARACTER)
	assert_int(changes[0]).is_equal(0)


func test_picking_announces_the_chosen_character_s_uid_as_the_setting() -> void:
	var aldric := _create_character("Aldric")
	var panel := _add_stats_panel()
	var changes: Array[int] = [0]
	panel.settings_changed.connect(func() -> void: changes[0] += 1)
	_pick(panel, aldric)
	assert_int(changes[0]).is_equal(1)
	assert_dict(panel.get_settings()).is_equal({"character": ResourceUID.id_to_text(aldric.uid)})
	_pick(panel, null)
	assert_int(changes[0]).is_equal(2)
	assert_dict(panel.get_settings()).is_empty()


func test_settings_choose_their_character_or_no_character() -> void:
	var aldric := _create_character("Aldric")
	var unknown := ResourceUID.id_to_text(ResourceUID.create_id())
	assert_str(_get_button(_add_stats_panel({"character": ResourceUID.id_to_text(aldric.uid)})).text).is_equal("Aldric")
	for settings: Dictionary in [{}, {"character": unknown}, {"character": 5}]:
		assert_str(_get_button(_add_stats_panel(settings)).text).is_equal(StatsPanel.NO_CHARACTER)


func test_each_stats_tab_keeps_its_own_character_after_a_relaunch() -> void:
	_create_character("Aldric")
	_create_character("Brenna")
	assert_int(_characters.write_file(_characters_path)).is_equal(OK)
	var main := _open_workstation()
	var dock := main.get_node("%Dock") as Dock
	var group := dock._layout.get_groups()[0]
	dock._add_tab(&"Stats", group)
	dock._add_tab(&"Stats", group)
	var stats_panels := _get_stats_panels(dock)
	_pick_named(stats_panels[0], "Aldric")
	_pick_named(stats_panels[1], "Brenna")
	remove_child(main)

	var relaunched := _get_stats_panels(_open_workstation().get_node("%Dock"))
	var chosen_names := relaunched.map(func(panel: StatsPanel) -> String: return _get_button(panel).text)
	assert_array(chosen_names).contains_exactly(["Aldric", "Brenna"])


func _create_character(character_name: String) -> Character:
	var character := _characters.create()
	_characters.rename(character, character_name)
	return character


func _add_stats_panel(settings: Dictionary = {}) -> StatsPanel:
	var panel: StatsPanel = auto_free(StatsPanel.create(_characters))
	panel.apply_settings(settings)
	add_child(panel)
	return panel


func _get_button(panel: StatsPanel) -> OptionButton:
	return panel.get_node("%CharacterButton")


func _get_item_texts(panel: StatsPanel) -> Array[String]:
	var button := _get_button(panel)
	var texts: Array[String] = []
	for item_index in button.item_count:
		texts.append(button.get_item_text(item_index))
	return texts


# Null picks "No character".
func _pick(panel: StatsPanel, character: Character) -> void:
	var button := _get_button(panel)
	for item_index in button.item_count:
		if button.get_item_metadata(item_index) == character:
			button.select(item_index)
			button.item_selected.emit(item_index)
			return


func _pick_named(panel: StatsPanel, character_name: String) -> void:
	var button := _get_button(panel)
	for item_index in button.item_count:
		if button.get_item_text(item_index) == character_name:
			button.select(item_index)
			button.item_selected.emit(item_index)
			return


func _get_stats_panels(dock: Dock) -> Array:
	var stats_tabs := dock._layout.get_tabs().filter(func(tab: DockTab) -> bool: return tab.type == &"Stats")
	return stats_tabs.map(func(tab: DockTab) -> StatsPanel: return dock._panels[tab])


func _open_workstation() -> Control:
	var main: Control = auto_free(preload("res://main.tscn").instantiate())
	main.set("layouts_path", _layouts_path)
	main.set("characters_path", _characters_path)
	add_child(main)
	return main
