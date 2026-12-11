extends GdUnitTestSuite

const PANEL_TYPES: Array[StringName] = [&"Combat", &"Loadout", &"Shop"]


class SettingsPanel extends DockPanel:
	var settings: Dictionary = {}
	var was_in_tree_when_given_settings := false

	func get_settings() -> Dictionary:
		return settings

	func apply_settings(given: Dictionary) -> void:
		settings = given
		was_in_tree_when_given_settings = is_inside_tree()


func test_moving_a_tab_into_a_group_selects_it_and_removes_the_empty_group() -> void:
	var layout := _create_layout()
	var combat := _find_tab(layout, &"Combat")
	var tools := layout.find_group(_find_tab(layout, &"Loadout"))
	layout.move_tab_into(combat, tools, 1)
	assert_object(layout.root).is_same(tools)
	assert_array(_get_types(tools)).contains_exactly([&"Loadout", &"Combat", &"Shop"])
	assert_object(tools.tabs[tools.current_tab]).is_same(combat)


func test_splitting_a_tab_creates_a_group_beside_the_drop_target() -> void:
	var layout := _create_layout()
	var shop := _find_tab(layout, &"Shop")
	var combat := layout.find_group(_find_tab(layout, &"Combat"))
	layout.move_tab_beside(shop, combat, SIDE_RIGHT)
	var columns := layout.root as DockSplit
	assert_array(columns.children).contains_exactly([
		combat, layout.find_group(shop), layout.find_group(_find_tab(layout, &"Loadout")),
	])
	assert_array(layout.find_group(shop).tabs).contains_exactly([shop])


func test_closing_every_tab_leaves_a_group_that_can_add_a_tab() -> void:
	var layout := _create_layout()
	for tab in layout.get_tabs():
		layout.close_tab(tab)
	assert_int(layout.get_center_groups().size()).is_equal(1)
	var empty_group := layout.get_center_groups()[0]
	assert_array(empty_group.tabs).is_empty()
	layout.add_tab(&"Shop", empty_group)
	assert_array(_get_types(empty_group)).contains_exactly([&"Shop"])


func test_adding_a_type_already_open_adds_another_tab_and_selects_it() -> void:
	var layout := _create_layout()
	var tools := layout.find_group(_find_tab(layout, &"Loadout"))
	layout.add_tab(&"Shop", tools)
	assert_array(_get_types(tools)).contains_exactly([&"Loadout", &"Shop", &"Shop"])
	assert_int(tools.current_tab).is_equal(2)
	assert_object(tools.tabs[2]).is_not_same(tools.tabs[1])


func test_the_add_menu_lists_every_panel_type() -> void:
	var dock := _create_dock()
	dock.apply_layout(_create_layout())
	var popup := (_header_button(_find_group_views(dock)[0], "OpenButton") as MenuButton).get_popup()
	var item_texts: Array[String] = []
	for item_index in popup.item_count:
		item_texts.append(popup.get_item_text(item_index))
	assert_array(item_texts).contains_exactly(["Combat", "Loadout", "Shop"])


func test_each_tab_of_a_type_gets_its_own_panel_and_closing_one_frees_only_it() -> void:
	var dock := _create_dock()
	var layout := DockLayout.create_from_dictionary({"root": {"panels": ["Shop"]}})
	dock.apply_layout(layout)
	var group := layout.get_center_groups()[0]
	dock._add_tab(&"Shop", group)
	var first := dock._panels[group.tabs[0]]
	var second := dock._panels[group.tabs[1]]
	assert_object(first).is_not_same(second)
	dock._close_tab(group.tabs[0])
	await get_tree().process_frame
	assert_bool(is_instance_valid(first)).is_false()
	assert_bool(second.is_visible_in_tree()).is_true()


func test_a_type_s_factory_is_called_once_per_new_tab() -> void:
	var dock: Dock = auto_free(preload("res://workstation/dock.tscn").instantiate())
	add_child(dock)
	var created: Array[DockPanel] = []
	var create_shop := func() -> DockPanel:
		created.append(SettingsPanel.new())
		return created.back()
	dock.initialize({&"Shop": create_shop})
	var layout := DockLayout.create_from_dictionary({"root": {"panels": ["Shop"]}})
	dock.apply_layout(layout)
	var group := layout.get_center_groups()[0]
	dock._add_tab(&"Shop", group)
	assert_int(created.size()).is_equal(2)
	assert_array(created).contains_exactly([dock._panels[group.tabs[0]], dock._panels[group.tabs[1]]])
	layout.move_tab_beside(group.tabs[0], group, SIDE_RIGHT)
	dock.apply_layout(layout)
	assert_int(created.size()).is_equal(2)


func test_moving_maximising_or_switching_a_tab_keeps_its_panel() -> void:
	var dock := _create_dock()
	var layout := _create_layout()
	dock.apply_layout(layout)
	var shop_tab := _find_tab(layout, &"Shop")
	var shop := dock._panels[shop_tab]
	assert_bool(shop.is_visible_in_tree()).is_false()
	var combat := layout.find_group(_find_tab(layout, &"Combat"))
	layout.move_tab_beside(shop_tab, combat, SIDE_RIGHT)
	dock.apply_layout(layout)
	assert_object(dock._panels[shop_tab]).is_same(shop)
	assert_bool(shop.is_visible_in_tree()).is_true()
	layout.toggle_maximised(combat)
	dock.apply_layout(layout)
	assert_bool(shop.is_visible_in_tree()).is_false()
	layout.toggle_maximised(combat)
	dock.apply_layout(layout)
	assert_bool(shop.is_visible_in_tree()).is_true()
	layout.move_tab_into(shop_tab, layout.find_group(_find_tab(layout, &"Loadout")), 0)
	dock.apply_layout(layout)
	assert_object(dock._panels[shop_tab]).is_same(shop)
	assert_bool(shop.is_visible_in_tree()).is_true()


func test_dragging_a_tab_between_the_centre_and_a_rail_keeps_its_panel() -> void:
	var dock := _create_dock()
	var layout := _create_layout()
	dock.apply_layout(layout)
	var combat_tab := _find_tab(layout, &"Combat")
	var combat := dock._panels[combat_tab]
	var into_rail := DockDropTarget.new()
	into_rail.group = layout.get_rail_groups(SIDE_LEFT)[0]
	dock._drop_tab(combat_tab, into_rail)
	assert_object(layout.find_group(combat_tab)).is_same(layout.get_rail_groups(SIDE_LEFT)[0])
	assert_object(dock._panels[combat_tab]).is_same(combat)
	assert_bool(combat.is_visible_in_tree()).is_true()
	var into_centre := DockDropTarget.new()
	into_centre.group = layout.find_group(_find_tab(layout, &"Loadout"))
	dock._drop_tab(combat_tab, into_centre)
	assert_object(dock._panels[combat_tab]).is_same(combat)
	assert_bool(combat.is_visible_in_tree()).is_true()


func test_a_new_panel_is_given_its_tab_s_settings_before_it_enters_the_tree() -> void:
	var dock := _create_dock()
	var shop_entry := {"type": "Shop", "settings": {"item": "Sword"}}
	var layout := DockLayout.create_from_dictionary({"root": {"panels": [shop_entry]}})
	dock.apply_layout(layout)
	var panel := dock._panels[layout.get_tabs()[0]] as SettingsPanel
	assert_dict(panel.settings).is_equal({"item": "Sword"})
	assert_bool(panel.was_in_tree_when_given_settings).is_false()


func test_a_panel_s_changed_settings_are_stored_in_its_tab_and_change_the_layout() -> void:
	var dock := _create_dock()
	var layout := _create_layout()
	dock.apply_layout(layout)
	var change_count: Array[int] = [0]
	dock.layout_changed.connect(func() -> void: change_count[0] += 1)
	var shop := _find_tab(layout, &"Shop")
	_change_settings(dock._panels[shop], {"item": "Bow"})
	assert_dict(shop.settings).is_equal({"item": "Bow"})
	assert_int(change_count[0]).is_equal(1)


func test_tabs_of_one_type_keep_their_own_settings_through_a_move_and_a_relaunch() -> void:
	var dock := _create_dock()
	var layout := DockLayout.create_from_dictionary({"root": {"panels": ["Shop", "Shop"]}})
	dock.apply_layout(layout)
	var first := layout.get_tabs()[0]
	_change_settings(dock._panels[first], {"item": "Sword"})
	_change_settings(dock._panels[layout.get_tabs()[1]], {"item": "Bow"})
	var into_rail := DockDropTarget.new()
	into_rail.group = layout.get_rail_groups(SIDE_LEFT)[0]
	dock._drop_tab(first, into_rail)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(layout.to_dictionary()))
	var relaunched_layout := DockLayout.create_from_dictionary(saved)
	var relaunched := _create_dock()
	relaunched.apply_layout(relaunched_layout)
	var rail_tab := relaunched_layout.get_rail_groups(SIDE_LEFT)[0].tabs[0]
	var centre_tab := relaunched_layout.get_center_groups()[0].tabs[0]
	assert_dict((relaunched._panels[rail_tab] as SettingsPanel).settings).is_equal({"item": "Sword"})
	assert_dict((relaunched._panels[centre_tab] as SettingsPanel).settings).is_equal({"item": "Bow"})


func test_choosing_another_layout_replaces_every_panel() -> void:
	var dock := _create_dock()
	dock.apply_layout(_create_layout())
	var old_panels: Array = dock._panels.values()
	dock.apply_layout(_create_layout())
	await get_tree().process_frame
	assert_bool(old_panels.any(is_instance_valid)).is_false()
	assert_int(dock._panels.size()).is_equal(3)


func test_divider_offsets_survive_switching_layouts_and_relaunching() -> void:
	var temp_dir := DirAccess.create_temp("banneret-dock-offsets")
	var path := temp_dir.get_current_dir().path_join("layouts.json")
	var dock := _create_dock()
	var library := LayoutLibrary.new(PANEL_TYPES)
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
	relaunched.apply_layout(LayoutLibrary.read_file(path, PANEL_TYPES).working)
	assert_int(_split(relaunched).split_offsets[0]).is_equal(120)


func test_moving_a_tab_into_a_rail_takes_it_from_the_centre() -> void:
	var layout := _create_layout()
	var left_rail := layout.get_rail_groups(SIDE_LEFT)[0]
	var combat := _find_tab(layout, &"Combat")
	layout.move_tab_into(combat, left_rail, 0)
	assert_object(layout.find_group(combat)).is_same(left_rail)
	assert_object(layout.root).is_same(layout.find_group(_find_tab(layout, &"Loadout")))


func test_splitting_a_rail_tab_splits_that_rail_only() -> void:
	var layout := _create_layout()
	var left_rail := layout.get_rail_groups(SIDE_LEFT)[0]
	var shop := _find_tab(layout, &"Shop")
	layout.move_tab_into(_find_tab(layout, &"Combat"), left_rail, 0)
	layout.move_tab_beside(shop, left_rail, SIDE_BOTTOM)
	var rail_split := layout.rail_roots[SIDE_LEFT] as DockSplit
	assert_bool(rail_split.is_vertical).is_true()
	assert_array(rail_split.children).contains_exactly([left_rail, layout.find_group(shop)])
	assert_object(layout.root).is_same(layout.find_group(_find_tab(layout, &"Loadout")))


func test_closing_a_rail_s_last_tab_leaves_a_group_that_can_add_a_tab() -> void:
	var layout := _create_layout()
	var combat := _find_tab(layout, &"Combat")
	layout.move_tab_into(combat, layout.get_rail_groups(SIDE_RIGHT)[0], 0)
	layout.close_tab(combat)
	var empty_rail := layout.get_rail_groups(SIDE_RIGHT)
	assert_int(empty_rail.size()).is_equal(1)
	assert_array(empty_rail[0].tabs).is_empty()
	layout.add_tab(&"Combat", empty_rail[0])
	assert_array(_get_types(empty_rail[0])).contains_exactly([&"Combat"])


func test_rails_survive_a_round_trip_and_older_layouts_have_empty_rails() -> void:
	var layout := _create_layout()
	layout.move_tab_into(_find_tab(layout, &"Shop"), layout.get_rail_groups(SIDE_RIGHT)[0], 0)
	layout.toggle_maximised(layout.find_group(_find_tab(layout, &"Loadout")))
	var copy := DockLayout.create_from_dictionary(layout.to_dictionary())
	assert_array(_get_types(copy.get_rail_groups(SIDE_RIGHT)[0])).contains_exactly([&"Shop"])
	assert_array(copy.get_rail_groups(SIDE_LEFT)[0].tabs).is_empty()
	assert_object(copy.maximised_group).is_same(copy.find_group(_find_tab(copy, &"Loadout")))
	var older := DockLayout.create_from_dictionary({"root": {"panels": ["Combat"]}, "maximised": 0})
	assert_array(older.get_rail_groups(SIDE_LEFT)[0].tabs).is_empty()
	assert_object(older.maximised_group).is_same(older.find_group(_find_tab(older, &"Combat")))


func test_removing_a_panel_type_drops_its_tabs_from_the_rails() -> void:
	var layout := _create_layout()
	layout.move_tab_into(_find_tab(layout, &"Shop"), layout.get_rail_groups(SIDE_LEFT)[0], 0)
	layout.keep_types([&"Combat", &"Loadout"])
	assert_array(layout.get_rail_groups(SIDE_LEFT)[0].tabs).is_empty()


func test_only_the_first_rail_group_has_rail_buttons_and_none_can_maximise() -> void:
	var dock := _create_dock()
	var layout := _create_layout()
	var left_rail := layout.get_rail_groups(SIDE_LEFT)[0]
	layout.move_tab_into(_find_tab(layout, &"Combat"), left_rail, 0)
	layout.move_tab_beside(_find_tab(layout, &"Shop"), left_rail, SIDE_BOTTOM)
	dock.apply_layout(layout)
	var rail_views := _find_group_views(dock.get_rail(SIDE_LEFT))
	assert_int(rail_views.size()).is_equal(2)
	assert_bool(_header_button(rail_views[0], "CollapseButton").visible).is_true()
	assert_bool(_header_button(rail_views[1], "CollapseButton").visible).is_false()
	for rail_view in rail_views:
		assert_bool(_header_button(rail_view, "MaximiseButton").visible).is_false()
	var center_view := _find_group_views(dock.get_node("%Center"))[0]
	assert_bool(_header_button(center_view, "MaximiseButton").visible).is_true()
	assert_bool(_header_button(center_view, "CollapseButton").visible).is_false()


func test_a_collapsed_rail_keeps_its_panels_hidden_through_a_rebuild() -> void:
	var dock := _create_dock()
	var layout := _create_layout()
	var right_rail := layout.get_rail_groups(SIDE_RIGHT)[0]
	layout.move_tab_into(_find_tab(layout, &"Combat"), right_rail, 0)
	layout.move_tab_into(_find_tab(layout, &"Shop"), right_rail, 1)
	dock.apply_layout(layout)
	var combat := dock._panels[_find_tab(layout, &"Combat")]
	var shop := dock._panels[_find_tab(layout, &"Shop")]
	assert_bool(shop.is_visible_in_tree()).is_true()
	assert_bool(combat.is_visible_in_tree()).is_false()
	var rail := dock.get_rail(SIDE_RIGHT)
	_header_button(_find_group_views(rail)[0], "CollapseButton").pressed.emit()
	assert_bool(shop.is_visible_in_tree()).is_false()
	dock.apply_layout(layout)
	assert_bool(shop.is_visible_in_tree()).is_false()
	rail.open()
	assert_bool(shop.is_visible_in_tree()).is_true()
	assert_bool(combat.is_visible_in_tree()).is_false()


func test_choosing_a_type_from_a_rail_menu_adds_its_tab_to_the_rail() -> void:
	var dock := _create_dock()
	var library := LayoutLibrary.new(PANEL_TYPES)
	library.working = _create_layout()
	library.save_as("Mine")
	dock.apply_layout(library.working)
	var change_count: Array[int] = [0]
	dock.layout_changed.connect(func() -> void: change_count[0] += 1)
	var popup := (_header_button(_find_group_views(dock.get_rail(SIDE_LEFT))[0], "OpenButton") as MenuButton).get_popup()
	for item_index in popup.item_count:
		if popup.get_item_text(item_index) == "Shop":
			popup.index_pressed.emit(item_index)
	assert_int(change_count[0]).is_equal(1)
	var rail_group := library.working.get_rail_groups(SIDE_LEFT)[0]
	assert_array(_get_types(rail_group)).contains_exactly([&"Shop"])
	assert_object(_find_tab(library.working, &"Shop")).is_not_same(rail_group.tabs[0])
	assert_bool(library.is_modified()).is_true()
	assert_bool(dock._panels[rail_group.tabs[0]].is_visible_in_tree()).is_true()


func test_rail_widths_survive_switching_layouts_and_relaunching() -> void:
	var temp_dir := DirAccess.create_temp("banneret-rail-widths")
	var path := temp_dir.get_current_dir().path_join("layouts.json")
	var dock := _create_dock()
	var library := LayoutLibrary.new(PANEL_TYPES)
	dock.apply_layout(library.working)
	var change_count: Array[int] = [0]
	dock.layout_changed.connect(func() -> void: change_count[0] += 1)
	_resize_rail(dock, SIDE_LEFT, 240)
	_resize_rail(dock, SIDE_RIGHT, -300)
	assert_int(change_count[0]).is_equal(2)
	assert_int(library.working.rail_widths[SIDE_LEFT]).is_equal(240)
	assert_int(library.working.rail_widths[SIDE_RIGHT]).is_equal(300)
	assert_bool(library.is_modified()).is_true()
	library.save_as("Wide rails")
	library.choose(DockPresets.DEFAULT_NAME)
	dock.apply_layout(library.working)
	assert_int(_rail_split(dock, SIDE_LEFT).split_offsets[0]).is_equal(0)
	library.choose("Wide rails")
	dock.apply_layout(library.working)
	assert_int(_rail_split(dock, SIDE_LEFT).split_offsets[0]).is_equal(240)
	assert_int(_rail_split(dock, SIDE_RIGHT).split_offsets[0]).is_equal(-300)
	assert_int(library.write_file(path)).is_equal(OK)

	var relaunched := _create_dock()
	relaunched.apply_layout(LayoutLibrary.read_file(path, PANEL_TYPES).working)
	assert_int(_rail_split(relaunched, SIDE_LEFT).split_offsets[0]).is_equal(240)
	assert_int(_rail_split(relaunched, SIDE_RIGHT).split_offsets[0]).is_equal(-300)


func _resize_rail(dock: Dock, side: Side, offset: int) -> void:
	var split := _rail_split(dock, side)
	split.split_offsets = PackedInt32Array([offset])
	split.drag_ended.emit()


func _rail_split(dock: Dock, side: Side) -> SplitContainer:
	return dock.get_node("%LeftRailSplit" if side == SIDE_LEFT else "%RightRailSplit")


func _find_group_views(parent: Node) -> Array[DockGroupView]:
	var group_views: Array[DockGroupView] = []
	group_views.assign(parent.find_children("*", "DockGroupView", true, false))
	return group_views


func _header_button(group_view: DockGroupView, button_name: String) -> Button:
	return group_view.get_node("Column/Header/Row/" + button_name)


func _create_dock() -> Dock:
	var dock: Dock = auto_free(preload("res://workstation/dock.tscn").instantiate())
	add_child(dock)
	var factories: Dictionary[StringName, Callable] = {}
	for type in PANEL_TYPES:
		factories[type] = SettingsPanel.new
	dock.initialize(factories)
	return dock


func _resize_split(dock: Dock, offset: int) -> void:
	var split := _split(dock)
	split.split_offsets = PackedInt32Array([offset])
	split.drag_ended.emit()


func _split(dock: Dock) -> SplitContainer:
	return dock.get_node("%Center").find_children("*", "SplitContainer", false, false)[0]


func _create_layout() -> DockLayout:
	return DockLayout.create_from_dictionary({
		"root": {"children": [{"panels": ["Combat"]}, {"panels": ["Loadout", "Shop"]}]},
	})


# Null for a type with no tab in the layout.
func _find_tab(layout: DockLayout, type: StringName) -> DockTab:
	for tab in layout.get_tabs():
		if tab.type == type:
			return tab
	return null


func _get_types(group: DockGroup) -> Array:
	return group.tabs.map(func(tab: DockTab) -> StringName: return tab.type)


func _change_settings(panel: DockPanel, settings: Dictionary) -> void:
	(panel as SettingsPanel).settings = settings
	panel.settings_changed.emit()
