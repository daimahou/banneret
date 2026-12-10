class_name JsonFile


static func write(path: String, data: Variant) -> Error:
	var temp_path := "%s.tmp-%d" % [path, OS.get_process_id()]
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	var stored := file.store_string(JSON.stringify(data, "\t", false, true))
	file.flush()
	var error := file.get_error() if stored else ERR_FILE_CANT_WRITE
	file.close()
	if error == OK:
		error = DirAccess.rename_absolute(temp_path, path)
	if error != OK:
		DirAccess.remove_absolute(temp_path)
	return error
