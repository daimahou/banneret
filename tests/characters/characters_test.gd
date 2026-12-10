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
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"characters": [{"name": "Aldric"}, {"name": 3}, "Brenna", {}]}))
	file.close()
	assert_array(_get_names(Characters.read_file(_path))).contains_exactly(["Aldric"])


func _get_names(characters: Characters) -> Array:
	return characters.get_all().map(func(character: Character) -> String: return character.name)
