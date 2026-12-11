extends GdUnitTestSuite

const PANEL_TYPES: Array[StringName] = [&"Characters", &"Loadout", &"Shop"]

var _library: LayoutLibrary
var _temp_dir: DirAccess
var _path: String


func before_test() -> void:
	_library = LayoutLibrary.new(PANEL_TYPES)
	_temp_dir = DirAccess.create_temp("banneret-layout-library")
	_path = _temp_dir.get_current_dir().path_join("layouts.json")


func test_a_new_library_uses_an_unmodified_default() -> void:
	assert_str(_library.current_name).is_equal(DockPresets.DEFAULT_NAME)
	assert_array(_library.get_names()).contains_exactly([DockPresets.DEFAULT_NAME])
	assert_bool(_library.is_modified()).is_false()
	assert_int(_library.write_file(_path)).is_equal(OK)
	assert_bool(LayoutLibrary.read_file(_path, PANEL_TYPES).is_modified()).is_false()


func test_adding_a_tab_modifies_the_layout() -> void:
	_library.working.add_tab(&"Shop", _library.working.get_groups()[0])
	assert_bool(_library.is_modified()).is_true()


func test_a_layout_with_a_repeated_type_survives_a_file_round_trip() -> void:
	_library.working.add_tab(&"Characters", _library.working.get_groups()[0])
	_library.save_as("Twice")
	assert_int(_library.write_file(_path)).is_equal(OK)
	var read := LayoutLibrary.read_file(_path, PANEL_TYPES)
	assert_array(_get_types(read.working.get_groups()[0])).contains_exactly([&"Characters", &"Characters"])
	assert_bool(read.is_modified()).is_false()


func test_tab_settings_survive_a_file_round_trip_and_never_modify_the_layout() -> void:
	var tab := _library.working.get_tabs()[0]
	tab.settings = {"character": "uid://abc"}
	_library.save_as("Mine")
	tab.settings = {"character": "uid://xyz"}
	assert_bool(_library.is_modified()).is_false()
	assert_int(_library.write_file(_path)).is_equal(OK)
	var read := LayoutLibrary.read_file(_path, PANEL_TYPES)
	assert_dict(read.working.get_tabs()[0].settings).is_equal({"character": "uid://xyz"})
	read.choose("Mine")
	assert_dict(read.working.get_tabs()[0].settings).is_equal({"character": "uid://abc"})
	assert_bool(read.is_modified()).is_false()


func test_switching_tabs_or_maximising_does_not_modify_the_layout() -> void:
	var group := _library.working.get_groups()[0]
	_library.working.add_tab(&"Shop", group)
	_library.save_as("Mine")
	group.current_tab = 0
	_library.working.toggle_maximised(group)
	assert_bool(_library.is_modified()).is_false()


func test_choosing_a_layout_drops_unsaved_changes() -> void:
	_close_type(_library.working, &"Characters")
	_library.choose(DockPresets.DEFAULT_NAME)
	assert_object(_find_tab(_library.working, &"Characters")).is_not_null()


func test_a_preset_cannot_be_saved_over_or_deleted() -> void:
	_close_type(_library.working, &"Characters")
	_library.save()
	_library.delete_layout(DockPresets.DEFAULT_NAME)
	_library.choose(DockPresets.DEFAULT_NAME)
	assert_object(_find_tab(_library.working, &"Characters")).is_not_null()
	assert_array(_library.get_names()).contains_exactly([DockPresets.DEFAULT_NAME])


func test_save_as_keeps_the_changes_under_a_new_current_name() -> void:
	_close_type(_library.working, &"Characters")
	_library.save_as("Mine")
	assert_str(_library.current_name).is_equal("Mine")
	assert_bool(_library.is_modified()).is_false()
	_library.choose("Mine")
	assert_object(_find_tab(_library.working, &"Characters")).is_null()


func test_save_stores_the_changes_in_the_current_layout() -> void:
	_library.save_as("Mine")
	_close_type(_library.working, &"Characters")
	_library.save()
	_library.choose(DockPresets.DEFAULT_NAME)
	_library.choose("Mine")
	assert_object(_find_tab(_library.working, &"Characters")).is_null()


func test_duplicates_get_unused_copy_names() -> void:
	assert_str(_library.duplicate_layout(DockPresets.DEFAULT_NAME)).is_equal("Default copy")
	assert_str(_library.duplicate_layout(DockPresets.DEFAULT_NAME)).is_equal("Default copy 2")
	assert_array(_library.get_names()).contains_exactly([DockPresets.DEFAULT_NAME, "Default copy", "Default copy 2"])


func test_renaming_keeps_the_layout_its_place_and_its_current_use() -> void:
	_library.save_as("Mine")
	_library.duplicate_layout("Mine")
	_library.rename_layout("Mine", "Ours")
	assert_array(_library.get_names()).contains_exactly([DockPresets.DEFAULT_NAME, "Ours", "Mine copy"])
	assert_str(_library.current_name).is_equal("Ours")


func test_a_preset_cannot_be_renamed_and_a_taken_name_is_refused() -> void:
	_library.save_as("Mine")
	_library.rename_layout(DockPresets.DEFAULT_NAME, "Other")
	_library.rename_layout("Mine", DockPresets.DEFAULT_NAME)
	assert_array(_library.get_names()).contains_exactly([DockPresets.DEFAULT_NAME, "Mine"])


func test_deleting_the_current_layout_returns_to_default() -> void:
	_library.save_as("Mine")
	_library.delete_layout("Mine")
	assert_str(_library.current_name).is_equal(DockPresets.DEFAULT_NAME)
	assert_bool(_library.has_layout("Mine")).is_false()


func test_saved_layouts_and_the_working_state_survive_a_file_round_trip() -> void:
	var characters := _library.working.get_groups()[0]
	_library.working.add_tab(&"Loadout", characters)
	_library.working.add_tab(&"Shop", characters)
	characters.current_tab = 1
	_library.save_as("Mine")
	_library.working.move_tab_beside(_find_tab(_library.working, &"Shop"), characters, SIDE_TOP)
	_library.working.toggle_maximised(characters)
	assert_int(_library.write_file(_path)).is_equal(OK)
	var read := LayoutLibrary.read_file(_path, PANEL_TYPES)
	assert_array(read.get_names()).contains_exactly([DockPresets.DEFAULT_NAME, "Mine"])
	assert_str(read.current_name).is_equal("Mine")
	assert_dict(read.working.to_dictionary()).is_equal(_library.working.to_dictionary())
	assert_bool(read.is_modified()).is_true()


func test_a_missing_or_broken_file_gives_the_default() -> void:
	assert_str(LayoutLibrary.read_file(_path, PANEL_TYPES).current_name).is_equal(DockPresets.DEFAULT_NAME)
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	assert_str(LayoutLibrary.read_file(_path, PANEL_TYPES).current_name).is_equal(DockPresets.DEFAULT_NAME)


func test_loading_keeps_valid_layouts_and_uses_the_selected_baseline_when_working_is_invalid() -> void:
	var valid := {"root": {"panels": ["Shop"]}}
	var malformed_child := {"root": {"children": [{"panels": ["Characters"]}, "invalid"]}}
	var invalid_tab := {"root": {"panels": ["Shop"], "current_tab": 4}}
	var repeated := {"root": {"children": [{"panels": ["Shop"]}, {"panels": ["Shop"]}]}}
	var empty_type := {"root": {"panels": [""]}}
	var not_a_type := {"root": {"panels": [3]}}
	var with_settings := {"root": {"panels": [{"type": "Shop", "settings": {"item": "Bow"}}]}}
	var entry_without_type := {"root": {"panels": [{"settings": {}}]}}
	var entry_with_empty_type := {"root": {"panels": [{"type": ""}]}}
	var settings_not_a_dictionary := {"root": {"panels": [{"type": "Shop", "settings": "Bow"}]}}
	_write_data({
		"saved": {
			"Mine": valid,
			"Malformed": malformed_child,
			"Invalid tab": invalid_tab,
			"Repeated": repeated,
			"Empty type": empty_type,
			"Not a type": not_a_type,
			"With settings": with_settings,
			"Entry without type": entry_without_type,
			"Entry with empty type": entry_with_empty_type,
			"Settings not a dictionary": settings_not_a_dictionary,
		},
		"current": "Mine",
		"working": invalid_tab,
	})
	var read := LayoutLibrary.read_file(_path, PANEL_TYPES)
	var loaded := [DockPresets.DEFAULT_NAME, "Mine", "Repeated", "With settings"]
	assert_array(read.get_names()).contains_exactly_in_any_order(loaded)
	assert_str(read.current_name).is_equal("Mine")
	assert_object(_find_tab(read.working, &"Shop")).is_not_null()
	assert_bool(read.is_modified()).is_false()


func test_unknown_selection_uses_the_default_layout() -> void:
	_write_data({"current": "Missing", "working": {"root": {"panels": ["Shop"]}}})
	var read := LayoutLibrary.read_file(_path, PANEL_TYPES)
	assert_str(read.current_name).is_equal(DockPresets.DEFAULT_NAME)
	assert_object(_find_tab(read.working, &"Characters")).is_not_null()
	assert_bool(read.is_modified()).is_false()


func test_an_empty_working_layout_survives_relaunch() -> void:
	_close_type(_library.working, &"Characters")
	assert_int(_library.write_file(_path)).is_equal(OK)
	var read := LayoutLibrary.read_file(_path, PANEL_TYPES)
	assert_array((read.working.root as DockGroup).tabs).is_empty()
	assert_bool(read.is_modified()).is_true()


func test_selecting_a_saved_layout_with_a_removed_panel_is_clean() -> void:
	_write_data({"saved": {"Mine": {"root": {"panels": ["Shop", "Removed"], "current_tab": 1}}}, "current": "Mine"})
	var read := LayoutLibrary.read_file(_path, PANEL_TYPES)
	assert_array(_get_types(read.working.root as DockGroup)).contains_exactly([&"Shop"])
	assert_bool(read.is_modified()).is_false()


func test_failed_staging_preserves_the_previous_layout_file() -> void:
	_library.save_as("Original")
	assert_int(_library.write_file(_path)).is_equal(OK)
	var original := FileAccess.get_file_as_bytes(_path)
	assert_int(DirAccess.make_dir_absolute("%s.tmp-%d" % [_path, OS.get_process_id()])).is_equal(OK)
	_library.save_as("Unsaved")
	assert_int(_library.write_file(_path)).is_not_equal(OK)
	assert_object(FileAccess.get_file_as_bytes(_path)).is_equal(original)
	var read := LayoutLibrary.read_file(_path, PANEL_TYPES)
	assert_str(read.current_name).is_equal("Original")
	assert_bool(read.has_layout("Unsaved")).is_false()


func test_moving_a_tab_into_a_rail_modifies_the_layout() -> void:
	var left_rail := _library.working.get_rail_groups(SIDE_LEFT)[0]
	_library.working.move_tab_into(_find_tab(_library.working, &"Characters"), left_rail, 0)
	assert_bool(_library.is_modified()).is_true()


func test_rails_survive_relaunch_whether_empty_or_holding_tabs() -> void:
	_library.save_as("Empty rails")
	_library.working.add_tab(&"Shop", _library.working.get_rail_groups(SIDE_RIGHT)[0])
	_library.save_as("Shop rail")
	assert_int(_library.write_file(_path)).is_equal(OK)
	var read := LayoutLibrary.read_file(_path, PANEL_TYPES)
	assert_array(read.get_names()).contains_exactly([DockPresets.DEFAULT_NAME, "Empty rails", "Shop rail"])
	var shop_group := read.working.find_group(_find_tab(read.working, &"Shop"))
	assert_object(shop_group).is_same(read.working.get_rail_groups(SIDE_RIGHT)[0])
	assert_bool(read.is_modified()).is_false()


func test_loading_refuses_invalid_rails() -> void:
	var root := {"panels": ["Characters"]}
	_write_data({"saved": {
		"Valid": {"root": root, "rails": {"left": {"panels": []}, "right": {"panels": ["Shop"]}}, "rail_widths": {"left": 240}},
		"Not a dictionary": {"root": root, "rails": "Shop"},
		"Unknown side": {"root": root, "rails": {"top": {"panels": ["Shop"]}}},
		"Invalid area": {"root": root, "rails": {"left": {"panels": "Shop"}}},
		"In the centre and a rail": {"root": root, "rails": {"left": {"panels": ["Characters"]}}},
		"In both rails": {"root": root, "rails": {"left": {"panels": ["Shop"]}, "right": {"panels": ["Shop"]}}},
		"Widths not a dictionary": {"root": root, "rail_widths": 200},
		"Width of an unknown side": {"root": root, "rail_widths": {"top": 200}},
		"Negative width": {"root": root, "rail_widths": {"left": -10}},
		"Fractional width": {"root": root, "rail_widths": {"right": 200.5}},
	}})
	var read := LayoutLibrary.read_file(_path, PANEL_TYPES)
	var loaded := [DockPresets.DEFAULT_NAME, "Valid", "In the centre and a rail", "In both rails"]
	assert_array(read.get_names()).contains_exactly_in_any_order(loaded)


func test_a_removed_rail_panel_leaves_its_rail_clean() -> void:
	var layout := {"root": {"panels": ["Shop"]}, "rails": {"left": {"panels": ["Removed"]}}}
	_write_data({"saved": {"Mine": layout}, "current": "Mine"})
	var read := LayoutLibrary.read_file(_path, PANEL_TYPES)
	assert_array(read.working.get_rail_groups(SIDE_LEFT)[0].tabs).is_empty()
	assert_bool(read.is_modified()).is_false()


func _write_data(data: Dictionary) -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


# Null for a type with no tab in the layout.
func _find_tab(layout: DockLayout, type: StringName) -> DockTab:
	for tab in layout.get_tabs():
		if tab.type == type:
			return tab
	return null


func _close_type(layout: DockLayout, type: StringName) -> void:
	layout.close_tab(_find_tab(layout, type))


func _get_types(group: DockGroup) -> Array:
	return group.tabs.map(func(tab: DockTab) -> StringName: return tab.type)
