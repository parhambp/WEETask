extends Node

const SAVE_PATH := "user://tasks.json"

func save_tasks(tasks: Array) -> void:
	var data: Array = []
	for t in tasks:
		data.append(t.write_dict())
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))

func load_tasks() -> Array:
	var result: Array = []
	if not FileAccess.file_exists(SAVE_PATH):
		return result
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Array:
		for d in parsed:
			result.append(TaskDataSet.read_dict(d))
	return result
