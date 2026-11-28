extends Node

signal data_changed

var dialog: ConfirmationDialog
var title_label: Label
var side: VBoxContainer
var pages_box: VBoxContainer
var tabs: Array = []
var pages: Array = []
var keys: Array = []
var theme_paths: Array = []
var theme_picker: OptionButton
var lang_picker: OptionButton
var lang_codes: Array = []
var confirm_dialog: ConfirmationDialog
var confirm_label: Label
var import_button: Button
var import_dialog: FileDialog
var import_status: Label
var import_hint: Label
var guide_button: Button
var guide_dialog: AcceptDialog
var guide_top: Label
var guide_code: Label
var guide_bottom: Label
var guide_sizes: Label
const GUIDE_JSON := """{
  "name": "My Theme",
  "colors": { "text": "e8e8ec" },
  "slots": {
	"left_panel": { "image": "Image/left.png" },
	"right_area": { "image": "Image/right.png" },
	"button": { "normal": "Image/btn.png", "hover": "Image/btn_hover.png", "margin": 12 },
	"task_row": { "image": "Image/row.png", "margin": 12 }
  }
}"""
var scale_label: Label
var mode_label: Label
var mode_picker: OptionButton
var scale_picker: OptionButton
var notify_progress_check: CheckBox
var notify_timeup_check: CheckBox
var notify_rankup_check: CheckBox
var data_confirm: ConfirmationDialog
var data_confirm_label: Label
var data_status: Label
var data_export_btn: Button
var data_import_btn: Button
var data_reset_btn: Button
var export_dialog: FileDialog
var restore_dialog: FileDialog
var data_action: String = ""
var data_path: String = ""


# ---------- public ----------

func build() -> void:
	var host: Node = get_parent()
	dialog = ConfirmationDialog.new()
	dialog.title = ""
	dialog.exclusive = false
	dialog.dialog_hide_on_ok = false
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side = VBoxContainer.new()
	side.custom_minimum_size.x = 170
	side.add_theme_constant_override("separation", 8)
	pages_box = VBoxContainer.new()
	pages_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	row.add_child(pages_box)
	outer.add_child(title_label)
	outer.add_child(row)
	dialog.add_child(outer)
	host.add_child(dialog)

	var theme_box := VBoxContainer.new()
	theme_box.add_theme_constant_override("separation", 12)
	theme_picker = OptionButton.new()
	import_button = Button.new()
	import_status = Label.new()
	theme_box.add_child(theme_picker)
	theme_box.add_child(import_button)
	import_hint = Label.new()
	import_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	import_hint.custom_minimum_size.x = 380
	import_hint.modulate = Color(1, 1, 1, 0.75)
	theme_box.add_child(import_hint)
	guide_button = Button.new()
	theme_box.add_child(guide_button)
	_build_guide_dialog(host)
	guide_button.pressed.connect(func(): guide_dialog.popup_centered(Vector2i(640, 520)))
	theme_box.add_child(import_status)
	import_dialog = FileDialog.new()
	import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	import_dialog.use_native_dialog = true
	import_dialog.dir_selected.connect(_on_theme_folder_selected)
	host.add_child(import_dialog)
	import_button.pressed.connect(func(): import_dialog.popup_centered_ratio(0.7))
	lang_picker = OptionButton.new()
	_add_page("theme_label", theme_box)
	_add_page("language", lang_picker)

	var display_box := VBoxContainer.new()
	display_box.add_theme_constant_override("separation", 12)
	mode_label = Label.new()
	mode_picker = OptionButton.new()
	mode_picker.add_item("")
	mode_picker.add_item("")
	display_box.add_child(mode_label)
	display_box.add_child(mode_picker)
	scale_label = Label.new()
	scale_picker = OptionButton.new()
	for s in SettingsManager.SCALES:
		scale_picker.add_item("%d%%" % int(round(s * 100.0)))
	display_box.add_child(scale_label)
	display_box.add_child(scale_picker)

	var notify_box := VBoxContainer.new()
	notify_box.add_theme_constant_override("separation", 12)
	notify_progress_check = CheckBox.new()
	notify_timeup_check = CheckBox.new()
	notify_rankup_check = CheckBox.new()
	notify_box.add_child(notify_progress_check)
	notify_box.add_child(notify_timeup_check)
	notify_box.add_child(notify_rankup_check)
	_add_page("display", display_box)
	_add_page("notifications", notify_box)
	_add_page("data", _build_data_page(host))
	_show_page(0)
	dialog.confirmed.connect(_on_apply)
	_build_confirm_dialog(host)

func open() -> void:
	theme_picker.select(max(theme_paths.find(ThemeManager.current_path), 0))
	lang_picker.select(max(lang_codes.find(LangManager.lang), 0))
	scale_picker.select(max(SettingsManager.SCALES.find(SettingsManager.ui_scale), 0))
	mode_picker.select(1 if SettingsManager.fullscreen else 0)
	
	
	notify_progress_check.button_pressed = SettingsManager.notify_progress
	notify_timeup_check.button_pressed = SettingsManager.notify_timeup
	notify_rankup_check.button_pressed = SettingsManager.notify_rankup
	_show_page(0)
	import_status.text = ""
	data_status.text = ""
	dialog.popup_centered(ThemeManager.dialog_size)

func fill_theme_picker() -> void:
	theme_picker.clear()
	theme_paths = ThemeManager.list_themes()
	for p in theme_paths:
		theme_picker.add_item(ThemeManager.theme_display_name(p))
	if theme_paths.size() > 0:
		theme_picker.select(max(theme_paths.find(ThemeManager.current_path), 0))

func fill_lang_picker() -> void:
	lang_picker.clear()
	lang_codes = LangManager.LANGUAGES.keys()
	for c in lang_codes:
		lang_picker.add_item(LangManager.LANGUAGES[c])
	lang_picker.select(lang_codes.find(LangManager.lang))

func apply_theme() -> void:
	for d in [dialog, confirm_dialog, data_confirm, guide_dialog]:
		d.theme = ThemeManager.ui_theme
		ThemeManager.make_dialog_transparent(d)

func apply_texts() -> void:
	var t := ThemeManager.t
	title_label.text = t.call("settings")
	for i in tabs.size():
		tabs[i].text = ThemeManager.t(keys[i])
	import_button.text = t.call("import_theme")
	import_hint.text = t.call("import_hint")
	guide_button.text = t.call("theme_guide_btn")
	guide_dialog.title = ""
	guide_dialog.ok_button_text = t.call("ok")
	guide_top.text = t.call("theme_guide_top")
	guide_sizes.text = t.call("theme_guide_sizes")
	guide_bottom.text = t.call("theme_guide_bottom")
	scale_label.text = t.call("ui_scale")
	notify_progress_check.text = t.call("notify_progress")
	notify_timeup_check.text = t.call("notify_timeup")
	notify_rankup_check.text = t.call("notify_rankup")
	data_export_btn.text = ThemeManager.t("export_backup")
	data_import_btn.text = ThemeManager.t("import_backup")
	data_reset_btn.text = ThemeManager.t("reset_xp")
	dialog.ok_button_text = t.call("change")
	dialog.cancel_button_text = t.call("close")
	confirm_label.text = t.call("confirm_change")
	mode_label.text = ThemeManager.t("window_mode")
	mode_picker.set_item_text(0, ThemeManager.t("windowed"))
	mode_picker.set_item_text(1, ThemeManager.t("fullscreen"))
	for d in [confirm_dialog, data_confirm]:
		d.ok_button_text = t.call("ok")
		d.cancel_button_text = t.call("cancel")


# ---------- pages ----------

func _add_page(key: String, content: Control) -> void:
	var tab := Button.new()
	tab.toggle_mode = true
	tab.custom_minimum_size.y = 44
	tab.pressed.connect(_show_page.bind(tabs.size()))
	side.add_child(tab)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(content)
	pages_box.add_child(page)
	tabs.append(tab)
	pages.append(page)
	keys.append(key)

func _show_page(i: int) -> void:
	for j in pages.size():
		pages[j].visible = (j == i)
		tabs[j].set_pressed_no_signal(j == i)

func _build_guide_dialog(host: Node) -> void:
	guide_dialog = AcceptDialog.new()
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(600, 440)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_top = Label.new()
	guide_code = Label.new()
	guide_code.text = GUIDE_JSON
	guide_code.modulate = Color(0.75, 1.0, 0.8)
	guide_bottom = Label.new()
	guide_sizes = Label.new()
	for l in [guide_top, guide_sizes, guide_bottom]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 580
	box.add_child(guide_top)
	box.add_child(guide_code)
	box.add_child(guide_sizes)
	box.add_child(guide_bottom)
	scroll.add_child(box)
	guide_dialog.add_child(scroll)
	host.add_child(guide_dialog)

func _build_confirm_dialog(host: Node) -> void:
	confirm_dialog = ConfirmationDialog.new()
	confirm_dialog.title = ""
	confirm_label = Label.new()
	confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	confirm_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_label.custom_minimum_size.x = 380
	confirm_dialog.add_child(confirm_label)
	host.add_child(confirm_dialog)
	confirm_dialog.confirmed.connect(_apply_changes)


# ---------- theme / language / display / notifications ----------

func _on_theme_folder_selected(dir: String) -> void:
	var path: String = ThemeManager.import_theme(dir)
	if path == "":
		import_status.text = ThemeManager.t("import_fail")
		return
	fill_theme_picker()
	theme_picker.select(max(theme_paths.find(path), 0))
	import_status.text = ThemeManager.t("import_ok") % ThemeManager.theme_display_name(path)

func _on_apply() -> void:
	var changed: bool = lang_codes[lang_picker.selected] != LangManager.lang or theme_paths[theme_picker.selected] != ThemeManager.current_path or _prefs_changed()
	if not changed:
		return
	confirm_dialog.popup_centered(ThemeManager.dialog_size)

func _prefs_changed() -> bool:
	return (mode_picker.selected == 1) != SettingsManager.fullscreen \
	or SettingsManager.SCALES[scale_picker.selected] != SettingsManager.ui_scale \
	or notify_progress_check.button_pressed != SettingsManager.notify_progress \
	or notify_timeup_check.button_pressed != SettingsManager.notify_timeup \
	or notify_rankup_check.button_pressed != SettingsManager.notify_rankup

func _apply_changes() -> void:
	var code: String = lang_codes[lang_picker.selected]
	if code != LangManager.lang:
		LangManager.set_language(code)
	var path: String = theme_paths[theme_picker.selected]
	if path != ThemeManager.current_path:
		ThemeManager.apply(path)
	if (mode_picker.selected == 1) != SettingsManager.fullscreen:
		SettingsManager.set_fullscreen(mode_picker.selected == 1)
	var sc: float = SettingsManager.SCALES[scale_picker.selected]
	if sc != SettingsManager.ui_scale:
		SettingsManager.set_ui_scale(sc)
	SettingsManager.set_notifications(notify_progress_check.button_pressed, notify_timeup_check.button_pressed, notify_rankup_check.button_pressed)


# ---------- data (backup / restore / reset xp) ----------

func _build_data_page(host: Node) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	data_export_btn = Button.new()
	data_import_btn = Button.new()
	data_reset_btn = Button.new()
	data_status = Label.new()
	data_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(data_export_btn)
	box.add_child(data_import_btn)
	box.add_child(data_reset_btn)
	box.add_child(data_status)
	export_dialog = FileDialog.new()
	export_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	export_dialog.access = FileDialog.ACCESS_FILESYSTEM
	export_dialog.use_native_dialog = true
	export_dialog.filters = PackedStringArray(["*.json ; WEETask backup"])
	export_dialog.file_selected.connect(_on_export_path)
	host.add_child(export_dialog)
	restore_dialog = FileDialog.new()
	restore_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	restore_dialog.access = FileDialog.ACCESS_FILESYSTEM
	restore_dialog.use_native_dialog = true
	restore_dialog.filters = PackedStringArray(["*.json ; WEETask backup"])
	restore_dialog.file_selected.connect(_on_restore_path)
	host.add_child(restore_dialog)
	data_confirm = ConfirmationDialog.new()
	data_confirm.title = ""
	data_confirm_label = Label.new()
	data_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	data_confirm_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	data_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	data_confirm_label.custom_minimum_size.x = 380
	data_confirm.add_child(data_confirm_label)
	data_confirm.confirmed.connect(_on_data_confirmed)
	host.add_child(data_confirm)
	data_export_btn.pressed.connect(func():
		export_dialog.current_file = "weetask_backup_%s.json" % Time.get_date_string_from_system()
		export_dialog.popup_centered_ratio(0.7))
	data_import_btn.pressed.connect(func(): restore_dialog.popup_centered_ratio(0.7))
	data_reset_btn.pressed.connect(func():
		data_action = "reset"
		data_confirm_label.text = ThemeManager.t("confirm_reset")
		data_confirm.popup_centered(ThemeManager.dialog_size))
	return box

func _on_export_path(path: String) -> void:
	if not path.to_lower().ends_with(".json"):
		path += ".json"
	data_status.text = ThemeManager.t("backup_saved") if SettingsManager.export_backup(path) else ThemeManager.t("backup_failed")

func _on_restore_path(path: String) -> void:
	data_action = "restore"
	data_path = path
	data_confirm_label.text = ThemeManager.t("confirm_restore")
	data_confirm.popup_centered(ThemeManager.dialog_size)

func _on_data_confirmed() -> void:
	if data_action == "reset":
		RankManager.reset_xp()
		data_changed.emit()
		data_status.text = ThemeManager.t("reset_done")
	elif data_action == "restore":
		if SettingsManager.import_backup(data_path):
			data_changed.emit()
			data_status.text = ThemeManager.t("restore_ok")
		else:
			data_status.text = ThemeManager.t("restore_fail")
	data_action = ""
	
	
	
	
	
	
	
	
	
	
	
	
	
