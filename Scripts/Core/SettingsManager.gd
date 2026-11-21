extends Node

signal changed

const SAVE_PATH := "user://prefs.json"
const SCALES := [0.8, 0.9, 1.0, 1.1, 1.25, 1.5]
const BACKUP_FORMAT := "weetask-backup"
const SAFETY_COPY := "user://backup_before_restore.json"

var ui_scale: float = 1.0
var notify_progress: bool = true
var notify_timeup: bool = true
var notify_rankup: bool = true
var fullscreen: bool = false

var _base_size := Vector2i(1152, 648)

func _ready() -> void:
	_base_size = Vector2i(
		int(ProjectSettings.get_setting("display/window/size/viewport_width", 1152)),
		int(ProjectSettings.get_setting("display/window/size/viewport_height", 648)))
	_load()
	if ui_scale != 1.0 or fullscreen:
		_apply_scale()

func set_ui_scale(v: float) -> void:
	ui_scale = v
	_apply_scale()
	_save()
	changed.emit()

func set_notifications(progress: bool, timeup: bool, rankup: bool) -> void:
	notify_progress = progress
	notify_timeup = timeup
	notify_rankup = rankup
	_save()
	changed.emit()

func export_backup(path: String) -> bool:
	var list: Array = []
	for t in TaskDataManager.tasks:
		list.append(t.write_dict())
	var data := {
		"format": BACKUP_FORMAT,
		"version": 1,
		"saved_at": Time.get_datetime_string_from_system(),
		"xp": RankManager.xp,
		"tasks": list,
		"prefs": {
			"ui_scale": ui_scale,
			"notify_progress": notify_progress,
			"notify_timeup": notify_timeup,
			"notify_rankup": notify_rankup,
		},
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	return true

func import_backup(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary) or str(d.get("format", "")) != BACKUP_FORMAT:
		return false
	var raw = d.get("tasks")
	if not (raw is Array):
		return false
	var new_tasks: Array = []
	for item in raw:
		if not (item is Dictionary) or not item.has("id"):
			return false
		new_tasks.append(TaskDataSet.read_dict(item))
	export_backup(SAFETY_COPY)
	TaskDataManager.replace_all(new_tasks)
	RankManager.set_xp(int(d.get("xp", 0)))
	var p = d.get("prefs")
	if p is Dictionary:
		set_notifications(bool(p.get("notify_progress", notify_progress)), bool(p.get("notify_timeup", notify_timeup)), bool(p.get("notify_rankup", notify_rankup)))
		var sc := float(p.get("ui_scale", ui_scale))
		if SCALES.has(sc) and sc != ui_scale:
			set_ui_scale(sc)
	return true

func _apply_scale() -> void:
	var win := get_window()
	if fullscreen:
		var scr := DisplayServer.screen_get_size(win.current_screen)
		win.mode = Window.MODE_FULLSCREEN
		win.content_scale_factor = ui_scale
		
		return
	if win.mode != Window.MODE_WINDOWED:
		win.mode = Window.MODE_WINDOWED
	var area := DisplayServer.screen_get_usable_rect(win.current_screen)
	var f := minf(ui_scale, minf(area.size.x / float(_base_size.x), area.size.y / float(_base_size.y)))
	win.content_scale_factor = f
	var target := Vector2i((Vector2(_base_size) * f).round())
	win.size = target
	win.position = area.position + (area.size - target) / 2

func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		return
	fullscreen = bool(d.get("fullscreen", false))
	
	var s := float(d.get("ui_scale", 1.0))
	ui_scale = s if SCALES.has(s) else 1.0
	notify_progress = bool(d.get("notify_progress", true))
	notify_timeup = bool(d.get("notify_timeup", true))
	notify_rankup = bool(d.get("notify_rankup", true))

func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({
			"ui_scale": ui_scale,
			"notify_progress": notify_progress,
			"notify_timeup": notify_timeup,
			"notify_rankup": notify_rankup,
			"fullscreen": fullscreen,
		}))


func set_fullscreen(v: bool) -> void:
	fullscreen = v
	_apply_scale()
	_save()
	changed.emit()
