extends Node

signal language_changed

const LANG_DIR := "res://Lang/"
const SAVE_PATH := "user://language.json"
const LANGUAGES := {
	"en": "English", "fa": "فارسی", "ru": "Русский", "ar": "العربية", "tr": "Türkçe",
	"de": "Deutsch", "ja": "日本語", "zh": "中文", "hi": "हिन्दी",
}

var lang: String = "en"
var strings: Dictionary = {}

func _ready() -> void:
	set_language(_load_saved(), false)

func get_text(key: String) -> Variant:
	return strings.get(key)

func set_language(code: String, notify: bool = true) -> void:
	lang = code
	strings = {}
	var p := LANG_DIR + code + ".json"
	if code != "en" and FileAccess.file_exists(p):
		var f := FileAccess.open(p, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			strings = d
	if notify:
		_save()
		language_changed.emit()

func _load_saved() -> String:
	if not FileAccess.file_exists(SAVE_PATH):
		return "en"
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	return str(d.get("lang", "en")) if d is Dictionary else "en"

func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"lang": lang}))
