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
	assert_int(layout.get_center_groups().size()).is_equal(1)
	var empty_group := layout.get_center_groups()[0]
	assert_array(empty_group.panel_names).is_empty()
	layout.open_panel(&"Shop", empty_group)
	assert_array(empty_group.panel_names).contains_exactly([&"Shop"])


func test_opening_an_inactive_tab_in_its_own_group_selects_it_without_duplicating_it() -> void:
	var layout := _create_layout()
	var tools := layout.find_group(&"Loadout")
	layout.open_panel(&"Shop", tools)
	assert_object(layout.find_group(&"Shop")).is_same(tools)
	assert_array(tools.panel_names).contains_exactly([&"Loadout", &"Shop"])
	assert_str(tools.panel_names[tools.current_tab]).is_equal("Shop")


func test_opening_a_tab_open_elsewhere_moves_it_into_the_group() -> void:
	var layout := _create_layout()
	var combat := layout.find_group(&"Combat")
	layout.open_panel(&"Shop", combat)
	assert_object(layout.find_group(&"Shop")).is_same(combat)
	assert_array(combat.panel_names).contains_exactly([&"Combat", &"Shop"])
	assert_str(combat.panel_names[combat.current_tab]).is_equal("Shop")
	assert_array(layout.find_group(&"Loadout").panel_names).contains_exactly([&"Loadout"])
	var right_rail := layout.get_rail_groups(SIDE_RIGHT)[0]
	layout.open_panel(&"Shop", right_rail)
	assert_object(layout.find_group(&"Shop")).is_same(right_rail)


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


func test_moving_a_tab_into_a_rail_takes_it_from_the_centre() -> void:
	var layout := _create_layout()
	var left_rail := layout.get_rail_groups(SIDE_LEFT)[0]
	layout.move_panel_into(&"Combat", left_rail, 0)
	assert_object(layout.find_group(&"Combat")).is_same(left_rail)
	assert_object(layout.root).is_same(layout.find_group(&"Loadout"))


func test_splitting_a_rail_tab_splits_that_rail_only() -> void:
	var layout := _create_layout()
	var left_rail := layout.get_rail_groups(SIDE_LEFT)[0]
	layout.move_panel_into(&"Combat", left_rail, 0)
	layout.move_panel_beside(&"Shop", left_rail, SIDE_BOTTOM)
	var rail_split := layout.rail_roots[SIDE_LEFT] as DockSplit
	assert_bool(rail_split.is_vertical).is_true()
	assert_array(rail_split.children).contains_exactly([left_rail, layout.find_group(&"Shop")])
	assert_object(layout.root).is_same(layout.find_group(&"Loadout"))


func test_closing_a_rail_s_last_tab_leaves_a_group_that_can_reopen_a_panel() -> void:
	var layout := _create_layout()
	layout.move_panel_into(&"Combat", layout.get_rail_groups(SIDE_RIGHT)[0], 0)
	layout.close_panel(&"Combat")
	var empty_rail := layout.get_rail_groups(SIDE_RIGHT)
	assert_int(empty_rail.size()).is_equal(1)
	assert_array(empty_rail[0].panel_names).is_empty()
	layout.open_panel(&"Combat", empty_rail[0])
	assert_object(layout.find_group(&"Combat")).is_same(empty_rail[0])


func test_rails_survive_a_round_trip_and_older_layouts_have_empty_rails() -> void:
	var layout := _create_layout()
	layout.move_panel_into(&"Shop", layout.get_rail_groups(SIDE_RIGHT)[0], 0)
	layout.toggle_maximised(layout.find_group(&"Loadout"))
	var copy := DockLayout.create_from_dictionary(layout.to_dictionary())
	assert_array(copy.get_rail_groups(SIDE_RIGHT)[0].panel_names).contains_exactly([&"Shop"])
	assert_array(copy.get_rail_groups(SIDE_LEFT)[0].panel_names).is_empty()
	assert_object(copy.maximised_group).is_same(copy.find_group(&"Loadout"))
	var older := DockLayout.create_from_dictionary({"root": {"panels": ["Combat"]}, "maximised": 0})
	assert_array(older.get_rail_groups(SIDE_LEFT)[0].panel_names).is_empty()
	assert_object(older.maximised_group).is_same(older.find_group(&"Combat"))


func test_removing_a_panel_from_the_registry_drops_it_from_its_rail() -> void:
	var layout := _create_layout()
	layout.move_panel_into(&"Shop", layout.get_rail_groups(SIDE_LEFT)[0], 0)
	layout.keep_panels([&"Combat", &"Loadout"])
	assert_array(layout.get_rail_groups(SIDE_LEFT)[0].panel_names).is_empty()


func test_only_the_first_rail_group_has_rail_buttons_and_none_can_maximise() -> void:
	var dock := _create_dock()
	var layout := _create_layout()
	var left_rail := layout.get_rail_groups(SIDE_LEFT)[0]
	layout.move_panel_into(&"Combat", left_rail, 0)
	layout.move_panel_beside(&"Shop", left_rail, SIDE_BOTTOM)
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
	var combat := dock.find_child("Combat", true, false) as Control
	var shop := dock.find_child("Shop", true, false) as Control
	var layout := _create_layout()
	var right_rail := layout.get_rail_groups(SIDE_RIGHT)[0]
	layout.move_panel_into(&"Combat", right_rail, 0)
	layout.move_panel_into(&"Shop", right_rail, 1)
	dock.apply_layout(layout)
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


func test_opening_a_panel_from_a_rail_menu_puts_it_in_the_rail() -> void:
	var dock := _create_dock()
	var library := LayoutLibrary.new(PANEL_NAMES)
	library.working = _create_layout()
	library.working.close_panel(&"Shop")
	library.save_as("Mine")
	dock.apply_layout(library.working)
	var change_count: Array[int] = [0]
	dock.layout_changed.connect(func() -> void: change_count[0] += 1)
	var popup := (_header_button(_find_group_views(dock.get_rail(SIDE_LEFT))[0], "OpenButton") as MenuButton).get_popup()
	for item_index in popup.item_count:
		if popup.get_item_text(item_index) == "Shop":
			popup.index_pressed.emit(item_index)
	assert_int(change_count[0]).is_equal(1)
	assert_object(library.working.find_group(&"Shop")).is_same(library.working.get_rail_groups(SIDE_LEFT)[0])
	assert_bool(library.is_modified()).is_true()
	assert_bool((dock.find_child("Shop", true, false) as Control).is_visible_in_tree()).is_true()


func test_rail_widths_survive_switching_layouts_and_relaunching() -> void:
	var temp_dir := DirAccess.create_temp("banneret-rail-widths")
	var path := temp_dir.get_current_dir().path_join("layouts.json")
	var dock := _create_dock()
	var library := LayoutLibrary.new(PANEL_NAMES)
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
	relaunched.apply_layout(LayoutLibrary.read_file(path, PANEL_NAMES).working)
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
	return dock.get_node("%Center").find_children("*", "SplitContainer", false, false)[0]


func _create_layout() -> DockLayout:
	return DockLayout.create_from_dictionary({
		"root": {"children": [{"panels": ["Combat"]}, {"panels": ["Loadout", "Shop"]}]},
	})


func _find_displayed_shop(dock: Dock) -> Control:
	for slot: DockPanelSlot in dock.find_children("*", "DockPanelSlot", true, false):
		if slot.panel and slot.panel.name == &"Shop":
			return slot.panel
	return null
