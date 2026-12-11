extends GdUnitTestSuite

var _characters: Characters
var _temp_dir: DirAccess
var _path: String


func before_test() -> void:
	_characters = Characters.new()
	_temp_dir = DirAccess.create_temp("banneret-characters")
	_path = _temp_dir.get_current_dir().path_join("characters.json")


func test_created_characters_share_the_new_name() -> void:
	_characters.create()
	_characters.create()
	assert_array(_get_names(_characters)).contains_exactly([Characters.NEW_NAME, Characters.NEW_NAME])


func test_delete_removes_only_that_character() -> void:
	var first := _characters.create()
	var second := _characters.create()
	_characters.rename(second, "Aldric")
	_characters.delete(first)
	assert_array(_get_names(_characters)).contains_exactly(["Aldric"])


func test_a_blank_name_keeps_the_old_one() -> void:
	var character := _characters.create()
	_characters.rename(character, "Aldric")
	_characters.rename(character, "  ")
	assert_str(character.name).is_equal("Aldric")


func test_every_change_is_announced() -> void:
	var changes: Array[int] = [0]
	_characters.changed.connect(func() -> void: changes[0] += 1)
	var character := _characters.create()
	_characters.rename(character, "Aldric")
	_characters.delete(character)
	assert_int(changes[0]).is_equal(3)


func test_each_change_announces_its_character() -> void:
	var announced: Array[Array] = []
	for announcement: Signal in [_characters.created, _characters.renamed, _characters.deleted]:
		announcement.connect(func(character: Character) -> void: announced.append([announcement.get_name(), character]))
	var character := _characters.create()
	_characters.rename(character, "Aldric")
	_characters.delete(character)
	assert_array(announced).is_equal([[&"created", character], [&"renamed", character], [&"deleted", character]])


func test_a_blank_name_or_an_unknown_character_announces_nothing() -> void:
	var character := _characters.create()
	var changes: Array[int] = [0]
	_characters.changed.connect(func() -> void: changes[0] += 1)
	_characters.renamed.connect(func(_character: Character) -> void: changes[0] += 1)
	_characters.deleted.connect(func(_character: Character) -> void: changes[0] += 1)
	_characters.rename(character, "  ")
	_characters.rename(Character.new(), "Aldric")
	_characters.delete(Character.new())
	_characters.delete(character)
	_characters.delete(character)
	assert_int(changes[0]).is_equal(2)


func test_reading_back_a_written_file_keeps_uids() -> void:
	_characters.create()
	_characters.create().uid = 0x7FFF_FFFF_FFFF_FFF0
	assert_int(_characters.write_file(_path)).is_equal(OK)
	assert_array(_get_uids(Characters.read_file(_path))).contains_exactly(_get_uids(_characters))


func test_reading_keeps_invalid_uids_as_they_are() -> void:
	_write_entries([{"name": "Aldric"}, {"name": "Brenna", "uid": "not a uid"}])
	var uids := _get_uids(Characters.read_file(_path))
	assert_array(uids).contains_exactly([ResourceUID.INVALID_ID, ResourceUID.INVALID_ID])


func test_invalid_uids_are_replaced_with_distinct_ones() -> void:
	_write_entries([{"name": "Aldric"}, {"name": "Brenna", "uid": "not a uid"}])
	var characters := Characters.read_file(_path)
	assert_bool(characters.replace_invalid_uids()).is_true()
	var uids := _get_uids(characters)
	assert_array(uids).not_contains([ResourceUID.INVALID_ID])
	assert_int(uids[0]).is_not_equal(uids[1])


func test_a_repeated_uid_is_replaced_after_its_first_use() -> void:
	var uid := ResourceUID.id_to_text(ResourceUID.create_id())
	_write_entries([{"name": "Aldric", "uid": uid}, {"name": "Brenna", "uid": uid}])
	var characters := Characters.read_file(_path)
	assert_bool(characters.replace_invalid_uids()).is_true()
	var uids := _get_uids(characters)
	assert_int(uids[0]).is_equal(ResourceUID.text_to_id(uid))
	assert_int(uids[1]).is_not_equal(uids[0])


func test_valid_uids_are_left_alone() -> void:
	_characters.create()
	_characters.create()
	var uids := _get_uids(_characters)
	assert_bool(_characters.replace_invalid_uids()).is_false()
	assert_array(_get_uids(_characters)).contains_exactly(uids)


func test_find_returns_the_character_with_that_uid_or_null() -> void:
	_characters.create()
	var second := _characters.create()
	assert_object(_characters.find(second.uid)).is_same(second)
	assert_object(_characters.find(ResourceUID.create_id())).is_null()
	assert_object(_characters.find(ResourceUID.INVALID_ID)).is_null()


func test_reading_back_a_written_file_keeps_names_and_order() -> void:
	_characters.rename(_characters.create(), "Aldric")
	_characters.rename(_characters.create(), "Brenna")
	_characters.create()
	assert_int(_characters.write_file(_path)).is_equal(OK)
	var read := Characters.read_file(_path)
	assert_array(_get_names(read)).contains_exactly(["Aldric", "Brenna", Characters.NEW_NAME])


func test_a_missing_file_reads_as_no_characters() -> void:
	assert_array(Characters.read_file(_path).get_all()).is_empty()


func test_a_corrupt_file_reads_as_no_characters() -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	assert_array(Characters.read_file(_path).get_all()).is_empty()


func test_entries_without_a_name_are_skipped() -> void:
	_write_entries([{"name": "Aldric"}, {"name": 3}, "Brenna", {}])
	assert_array(_get_names(Characters.read_file(_path))).contains_exactly(["Aldric"])


func _get_names(characters: Characters) -> Array:
	return characters.get_all().map(func(character: Character) -> String: return character.name)


func _get_uids(characters: Characters) -> Array:
	return characters.get_all().map(func(character: Character) -> int: return character.uid)


func _write_entries(entries: Array) -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"characters": entries}))
	file.close()
