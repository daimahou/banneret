extends GdUnitTestSuite

const PANEL_NAMES: Array[StringName] = [&"Combat", &"Loadout", &"Shop"]


func test_moving_a_tab_into_a_group_selects_it_and_removes_the_empty_group() -> void:
	var layout := _create_layout()
	var tools := layout.find_group(&"Loadout")
	layout.move_panel_into(&"Combat", tools, 1)
	assert_object(layout.root).is_same(tools)
	assert_array(tools.panel_names).contains_exactly([&"Loadout", &"Combat", &"Shop"])
	assert_str(tools.panel_names[tools.current_tab]).is_equal("Combat")


func test_splitting_a_tab_creates_a_group_beside_the_drop_target() -> void:
	var layout := _create_layout()
	var combat := layout.find_group(&"Combat")
	layout.move_panel_beside(&"Shop", combat, SIDE_RIGHT)
	var columns := layout.root as DockSplit
	assert_array(columns.children).contains_exactly([
		combat, layout.find_group(&"Shop"), layout.find_group(&"Loadout"),
	])
	assert_array(layout.find_group(&"Shop").panel_names).contains_exactly([&"Shop"])


func test_closing_every_panel_leaves_a_group_that_can_reopen_a_panel() -> void:
	var layout := _create_layout()
	for panel_name: StringName in [&"Combat", &"Loadout", &"Shop"]:
		layout.close_panel(panel_name)
	assert_int(layout.get_groups().size()).is_equal(1)
	var empty_group := layout.get_groups()[0]
	assert_array(empty_group.panel_names).is_empty()
	layout.open_panel(&"Shop", empty_group)
	assert_array(empty_group.panel_names).contains_exactly([&"Shop"])


func test_opening_an_inactive_tab_selects_it_without_duplicating_it() -> void:
	var layout := _create_layout()
	var tools := layout.find_group(&"Loadout")
	layout.open_panel(&"Shop", layout.find_group(&"Combat"))
	assert_object(layout.find_group(&"Shop")).is_same(tools)
	assert_array(tools.panel_names).contains_exactly([&"Loadout", &"Shop"])
	assert_str(tools.panel_names[tools.current_tab]).is_equal("Shop")


func test_rebuilding_the_dock_keeps_the_registered_panel() -> void:
	var dock := _create_dock()
	var shop := dock.find_child("Shop", true, false) as Control
	dock.apply_layout(DockLayout.create_from_dictionary({"root": {"panels": ["Combat"]}}))
	assert_bool(shop.is_visible_in_tree()).is_false()
	var layout := _create_layout()
	var combat := layout.find_group(&"Combat")
	layout.move_panel_beside(&"Shop", combat, SIDE_RIGHT)
	dock.apply_layout(layout)
	assert_object(_find_displayed_shop(dock)).is_same(shop)
	assert_bool(shop.is_visible_in_tree()).is_true()
	layout.toggle_maximised(combat)
	dock.apply_layout(layout)
	assert_bool(shop.is_visible_in_tree()).is_false()
	layout.toggle_maximised(combat)
	dock.apply_layout(layout)
	assert_object(_find_displayed_shop(dock)).is_same(shop)
	assert_bool(shop.is_visible_in_tree()).is_true()
	layout.close_panel(&"Shop")
	dock.apply_layout(layout)
	assert_object(_find_displayed_shop(dock)).is_null()
	assert_bool(shop.is_visible_in_tree()).is_false()
	layout.open_panel(&"Shop", layout.find_group(&"Loadout"))
	dock.apply_layout(layout)
	assert_object(_find_displayed_shop(dock)).is_same(shop)
	assert_bool(shop.is_visible_in_tree()).is_true()


func test_divider_offsets_survive_switching_layouts_and_relaunching() -> void:
	var temp_dir := DirAccess.create_temp("banneret-dock-offsets")
	var path := temp_dir.get_current_dir().path_join("layouts.json")
	var dock := _create_dock()
	var library := LayoutLibrary.new(PANEL_NAMES)
	library.working = _create_layout()
	dock.apply_layout(library.working)
	_resize_split(dock, 80)
	library.save_as("Wide")
	_resize_split(dock, 120)
	library.choose(DockPresets.DEFAULT_NAME)
	dock.apply_layout(library.working)
	library.choose("Wide")
	dock.apply_layout(library.working)
	assert_int(_split(dock).split_offsets[0]).is_equal(80)
	_resize_split(dock, 120)
	assert_int(library.write_file(path)).is_equal(OK)

	var relaunched := _create_dock()
	relaunched.apply_layout(LayoutLibrary.read_file(path, PANEL_NAMES).working)
	assert_int(_split(relaunched).split_offsets[0]).is_equal(120)


func _create_dock() -> Dock:
	var dock: Dock = auto_free(Dock.new())
	add_child(dock)
	var panels: Dictionary[StringName, Control] = {}
	for panel_name in PANEL_NAMES:
		var panel := Label.new()
		panel.name = panel_name
		panels[panel_name] = panel
	dock.initialize_panels(panels)
	return dock


func _resize_split(dock: Dock, offset: int) -> void:
	var split := _split(dock)
	split.split_offsets = PackedInt32Array([offset])
	split.drag_ended.emit()


func _split(dock: Dock) -> SplitContainer:
	return dock.find_children("*", "SplitContainer", false, false)[0]


func _create_layout() -> DockLayout:
	return DockLayout.create_from_dictionary({
		"root": {"children": [{"panels": ["Combat"]}, {"panels": ["Loadout", "Shop"]}]},
	})


func _find_displayed_shop(dock: Dock) -> Control:
	for slot: DockPanelSlot in dock.find_children("*", "DockPanelSlot", true, false):
		if slot.panel and slot.panel.name == &"Shop":
			return slot.panel
	return null
