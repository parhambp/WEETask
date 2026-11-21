extends Node

signal theme_changed
signal ask_text_choice

const MAX_ANIMATIONS := 12
const BUILTIN_DIR := "res://Themes/"
const USER_DIR := "user://themes/"
const SETTINGS_PATH := "user://settings.json"
const IMPORT_EXT := ["json", "png", "jpg", "jpeg", "webp", "ttf", "otf"]
const DEFAULT_STRINGS := {
	"theme_guide_sizes": "Image sizes:\n- button / task_row: any size (e.g. 32x32 to 64x64). Edges stay fixed; set margin a bit larger than the frame thickness.\n- left_panel / right_area: any size. Use a similar shape to the area to avoid stretching; test it in the app.\n- dialog: the dialog size equals the image size after crop. crop = [x, y, width, height], scale enlarges it (3 is typical), content = text padding.\n- sprite animation: one horizontal strip of equal frames (frames = number of frames).\nTip: copy a built-in theme folder and edit it.",
	"import_hint": "A theme is a folder with a theme.json file and an Image folder. Press Import and choose that folder.",
	"theme_guide_btn": "How to make a theme",
	"theme_guide_title": "How to make a theme",
	"theme_guide_top": "1. Create a folder with any name (e.g. MyTheme).\n2. Inside it, create a folder named Image and put your PNG pictures there.\n3. In the same folder, create a text file named theme.json like this:",
	"theme_guide_bottom": "Every part is optional - use only what you want.\nThen press Import and choose the theme folder itself (not the Image folder). Your theme will appear in the list.",
	
	#task menu
	"display": "Display", "notifications": "Notifications", "ui_scale": "Interface scale", "notify_progress": "50% / 80% time warnings", "notify_timeup": "Time-up alerts", "notify_rankup": "Rank-up alerts",
	"import_theme": "Import theme", "import_ok": "Theme imported: %s", "import_fail": "This folder is not a valid theme",
	"confirm_change": "Are you sure you want to change the settings?",
	"tooltip_settings": "Setting",
	"change": "Change",
	"settings": "Settings", "language": "Language", "theme_label": "Theme", "close": "Close",
	"description": "Description", "add_sub": "Add subtask",
	"complete": "Complete", "fail": "Fail", "delete": "Delete",
	"done_label": "done", "failed_label": "failed",
	"subtask_title": "Subtask: %s",
	#main form
	"create": "Create", "task_name": "Task name", "task_desc": "Description",
	#dialog
	
	
	"rank_up": "Rank Up!",
	"ok": "OK", "cancel": "Cancel",
	"duration": "Duration", "difficulty": "Difficulty", "select_difficulty": "Select Difficulty",
	"easy": "Easy", "medium": "Medium", "hard": "Hard",
	"year": "Year", "month": "Month", "day": "Day", "hour": "Hour", "minute": "Minutes",
	"time_up": "Time is up!",
	"deadline_passed": "The deadline has passed.\nTasks failed: %d",
	"time_used": "%d%% of time used",
	"progress_body": "Tasks left: %d of %d\nTime left: %s",
	"theme_text_title": "Theme text",
	"theme_text_ask": "This theme has its own texts. Change the texts too?",
	# stats / data / window
	"stat_done": "Completed",
	"stat_failed": "Failed",
	"stat_pending": "Active",
	"stat_rate": "Success rate",
	"data": "Data",
	"export_backup": "Create backup",
	"import_backup": "Restore from backup",
	"reset_xp": "Reset XP",
	"backup_saved": "Backup saved.",
	"backup_failed": "Could not save the backup.",
	"restore_ok": "Backup restored.",
	"restore_fail": "Invalid backup file. Nothing was changed.",
	"confirm_restore": "All current tasks and XP will be replaced by the backup. Continue?",
	"confirm_reset": "XP will go back to 0 and your rank to the first one. Continue?",
	"reset_done": "XP has been reset.",
	"window_mode": "Window mode",
	"windowed": "Windowed",
	"fullscreen": "Fullscreen",
	# پنل رنک
	"xp_max": "%d XP (MAX)", "xp_fmt": "%d / %d XP",
}

var animations: Array = []

var current_path: String = ""
var colors: Dictionary = {}
var left_tex: Texture2D
var right_tex: Texture2D
var font: Font
var theme_strings: Dictionary = {}
var use_theme_strings: bool = false
var row_style: StyleBoxTexture
var button_normal: StyleBoxTexture
var button_hover: StyleBoxTexture
var dialog_style: StyleBoxTexture
var ui_theme: Theme
var dialog_size := Vector2i(480, 320)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(USER_DIR)
	var s := _load_settings()
	if s.has("theme"):
		use_theme_strings = bool(s.get("use_theme_strings", false))
		apply(str(s["theme"]), false)

func t(key: String) -> String:
	if use_theme_strings and LangManager.lang == "en" and theme_strings.has(key):
		return str(theme_strings[key])
	var s = LangManager.get_text(key)
	if s != null:
		return str(s)
	return str(DEFAULT_STRINGS.get(key, key))

func list_themes() -> Array:
	var out: Array = []
	for base in [BUILTIN_DIR, USER_DIR]:
		var d := DirAccess.open(base)
		if d == null:
			continue
		for sub in d.get_directories():
			if FileAccess.file_exists(base + sub + "/theme.json"):
				out.append(base + sub + "/")
	return out

func theme_display_name(path: String) -> String:
	var f := FileAccess.open(path + "theme.json", FileAccess.READ)
	if f != null:
		var p = JSON.parse_string(f.get_as_text())
		if p is Dictionary and p.has("name"):
			return str(p["name"])
	return path.trim_suffix("/").get_file()


func import_theme(src: String) -> String:
	var json_path := src.path_join("theme.json")
	if not FileAccess.file_exists(json_path):
		return ""
	var data = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not (data is Dictionary):
		return ""
	var base := src.trim_suffix("/").get_file()
	var dst := USER_DIR + base
	var n := 2
	while DirAccess.dir_exists_absolute(dst):
		dst = USER_DIR + base + "_" + str(n)
		n += 1
	_copy_theme_dir(src, dst)
	return dst + "/"

func _copy_theme_dir(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f in DirAccess.get_files_at(src):
		if f.get_extension().to_lower() in IMPORT_EXT:
			DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for d in DirAccess.get_directories_at(src):
		_copy_theme_dir(src.path_join(d), dst.path_join(d))

func apply(path: String, ask: bool = true) -> void:
	var f := FileAccess.open(path + "theme.json", FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	if not (data is Dictionary):
		return
	current_path = path
	colors = {}
	for k in data.get("colors", {}):
		colors[k] = Color(str(data["colors"][k]))
	var slots: Dictionary = data.get("slots", {})
	left_tex = _slot_tex(path, slots, "left_panel")
	right_tex = _slot_tex(path, slots, "right_area")
	row_style = _slot_style(path, slots, "task_row")
	button_normal = _style_from(path, slots.get("button", {}), "normal")
	button_hover = _style_from(path, slots.get("button", {}), "hover")
	dialog_style = _make_dialog_style(path, slots.get("dialog", {}))
	ui_theme = _build_ui_theme()
	font = _load_font(path, data.get("font", {}))
	animations = _load_animations(path, data.get("animations", []))
	theme_strings = data.get("strings", {})
	if theme_strings.is_empty():
		use_theme_strings = false
		_save_settings()
		theme_changed.emit()
	elif ask:
		theme_changed.emit()
		ask_text_choice.emit()
	else:
		theme_changed.emit()

func set_text_choice(yes: bool) -> void:
	use_theme_strings = yes
	_save_settings()
	theme_changed.emit()

func _slot_tex(base: String, slots: Dictionary, key: String) -> Texture2D:
	if not slots.has(key):
		return null
	var tex := _load_tex(base + str(slots[key].get("image", "")))
	var c = slots[key].get("crop", null)
	if tex != null and c is Array and c.size() == 4:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(float(c[0]), float(c[1]), float(c[2]), float(c[3]))
		return at
	return tex

func _load_tex(p: String) -> Texture2D:
	if p.ends_with("/"):
		return null
	if p.begins_with("res://"):
		return load(p) as Texture2D if ResourceLoader.exists(p) else null
	if not FileAccess.file_exists(p):
		return null
	var img := Image.load_from_file(p)
	return ImageTexture.create_from_image(img) if img != null else null
	
	
func _load_font(base: String, info: Dictionary) -> Font:
	if not info.has("file"):
		return null
	var p: String = base + str(info["file"])
	if not FileAccess.file_exists(p):
		return null
	var ff := FontFile.new()
	ff.data = FileAccess.get_file_as_bytes(p)
	return ff

func _load_settings() -> Dictionary:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return {}
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	var p = JSON.parse_string(f.get_as_text())
	return p if p is Dictionary else {}

func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"theme": current_path, "use_theme_strings": use_theme_strings}))

func _slot_style(base: String, slots: Dictionary, key: String) -> StyleBoxTexture:
	if not slots.has(key):
		return null
	var tex := _load_tex(base + str(slots[key].get("image", "")))
	if tex == null:
		return null
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	var m := float(slots[key].get("margin", 8))
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	return sb


func _style_from(base: String, info: Dictionary, key: String) -> StyleBoxTexture:
	if not info.has(key):
		return null
	var tex := _load_tex(base + str(info[key]))
	if tex == null:
		return null
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	var m := float(info.get("margin", 12))
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	
	sb.content_margin_top = m * 0.9
	sb.content_margin_bottom = m * 0.9
	return sb


func _build_ui_theme() -> Theme:
	var th := Theme.new()
	if button_normal != null:
		var hover: StyleBoxTexture = button_hover if button_hover != null else button_normal
		for cls in ["Button", "MenuButton", "OptionButton"]:
			th.set_stylebox("normal", cls, button_normal)
			th.set_stylebox("hover", cls, hover)
			th.set_stylebox("pressed", cls, hover)
			th.set_stylebox("focus", cls, StyleBoxEmpty.new())

	if dialog_style != null:
		for cls in ["AcceptDialog", "ConfirmationDialog", "PopupPanel"]:
			th.set_stylebox("panel", cls, dialog_style)
		th.set_stylebox("panel", "Window", StyleBoxEmpty.new())
		th.set_stylebox("embedded_border", "Window", StyleBoxEmpty.new())
		th.set_stylebox("embedded_unfocused_border", "Window", StyleBoxEmpty.new())
		th.set_constant("title_height", "Window", 0)

	var text_col: Color = colors.get("text", Color.WHITE)
	for cls in ["Label", "Button", "MenuButton", "OptionButton", "CheckBox"]:
		th.set_color("font_color", cls, text_col)
	if font != null:
		th.default_font = font

	var menu_bg := StyleBoxFlat.new()
	menu_bg.bg_color = colors.get("panel", Color("5a2a52"))
	menu_bg.border_color = colors.get("accent", Color("b05a9b"))
	menu_bg.set_border_width_all(2)
	menu_bg.set_content_margin_all(6)
	th.set_stylebox("panel", "PopupMenu", menu_bg)

	var menu_hover := StyleBoxFlat.new()
	menu_hover.bg_color = colors.get("accent", Color("b05a9b"))
	th.set_stylebox("hover", "PopupMenu", menu_hover)

	th.set_color("font_color", "PopupMenu", text_col)
	th.set_color("font_hover_color", "PopupMenu", text_col)
	th.set_color("font_disabled_color", "PopupMenu", text_col.darkened(0.5))
	return th
	
	
	
func make_dialog_transparent(d: Window) -> void:
	var on := dialog_style != null
	d.transparent = on
	d.transparent_bg = on
	d.borderless = on
	d.unresizable = on
	d.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	if on:
		d.min_size = dialog_size
	if d is AcceptDialog:
		var hb := d.get_ok_button().get_parent() as HBoxContainer
		if hb != null:
			for c in hb.get_children():
				if not c is Button:
					c.size_flags_horizontal = Control.SIZE_FILL
					c.custom_minimum_size = Vector2.ZERO
			hb.alignment = BoxContainer.ALIGNMENT_CENTER
			hb.add_theme_constant_override("separation", 48)
			
			
			
	if d is ConfirmationDialog:
		d.get_cancel_button().custom_minimum_size = Vector2(120, 44)
	make_dialog_draggable(d)	
func _make_dialog_style(base: String, info: Dictionary) -> StyleBoxTexture:
	var tex := _load_tex(base + str(info.get("image", "")))
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	var c: Array = info.get("crop", [0, 0, img.get_width(), img.get_height()])
	img = img.get_region(Rect2i(int(c[0]), int(c[1]), int(c[2]), int(c[3])))
	var s := int(info.get("scale", 3))
	img.resize(img.get_width() * s, img.get_height() * s, Image.INTERPOLATE_NEAREST)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	var m := 30.0 * s
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	var ct: Dictionary = info.get("content", {})
	sb.content_margin_left = float(ct.get("left", 20)) * s
	sb.content_margin_top = float(ct.get("top", 25)) * s
	sb.content_margin_right = float(ct.get("right", 20)) * s
	sb.content_margin_bottom = float(ct.get("bottom", 17)) * s
	dialog_size = Vector2i(img.get_width(), img.get_height())
	return sb
	
	
	









	
func make_dialog_draggable(d: Window) -> void:
	if d.has_meta("drag_ready"):
		return
	d.set_meta("drag_ready", true)
	var state := {"drag": false, "grab": Vector2.ZERO}
	d.window_input.connect(func(e: InputEvent) -> void:
		var root_vp: Viewport = d.get_parent().get_viewport()
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and e.position.y < 75.0:
				# e.position نسبت به خود پنجره است؛ فقط برای تشخیص نوار بالا
				state.drag = true
				state.grab = root_vp.get_mouse_position() - Vector2(d.position)
			else:
				state.drag = false
		elif e is InputEventMouseMotion and state.drag:
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				state.drag = false
				return
			var screen: Vector2 = root_vp.get_visible_rect().size
			var p: Vector2 = root_vp.get_mouse_position() - state.grab
			p.x = clampf(p.x, 0.0, maxf(screen.x - d.size.x, 0.0))
			p.y = clampf(p.y, 0.0, maxf(screen.y - d.size.y, 0.0))
			d.position = Vector2i(p)
	)
	
func animations_for(target: String) -> Array:
	var out: Array = []
	for a in animations:
		if str(a.get("target", "right_area")) == target:
			out.append(a)
	return out

func _load_animations(base: String, list) -> Array:
	var out: Array = []
	if not (list is Array):
		return out
	for a in list:
		if not (a is Dictionary) or out.size() >= MAX_ANIMATIONS:
			continue
		var item: Dictionary = a.duplicate()
		var kind := str(a.get("type", ""))
		if kind == "sprite" or (kind == "scene" and a.has("image")):
			var tex := _load_tex(base + str(a.get("image", "")))
			if tex == null:
				continue
			item["tex"] = tex
		elif kind == "scene" and a.get("images") is Array:
			var texs: Array = []
			for p in a["images"]:
				var t := _load_tex(base + str(p))
				if t != null:
					texs.append(t)
			if texs.is_empty():
				continue
			item["texs"] = texs
		out.append(item)
	return out
	
	
	
	
	
	
