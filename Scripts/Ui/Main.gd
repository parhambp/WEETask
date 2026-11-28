extends Control

const TASK_ITEM := preload("res://Scenes/TaskItem.tscn")
const R := "RightBg/Root/"
const THEME_ANIMATOR := preload("res://Scripts/Ui/ThemeAnimator.gd")
const SETTINGS_UI := preload("res://Scripts/Ui/SettingsDialog.gd")
const WAVE_SHADER := preload("res://Shaders/wave_bar.gdshader")
const BAR_BASE := Color(0.545, 0.859, 0.075, 1.0)
const BAR_UP := Color(0.35, 0.7, 1.0)
const BAR_DOWN := Color(1.0, 0.35, 0.3)
const BAR_TIME := 2.5
const STAT_KEYS := ["stat_done", "stat_failed", "stat_pending"]
const STAT_COLORS := [Color(0.45, 0.72, 1.0), Color(1.0, 0.4, 0.35), Color(1.0, 0.75, 0.3)]
const STAT_RATE_COLOR := Color(0.55, 0.9, 0.5)
const WAVE_IDLE := 0.015
const WAVE_BURST := 0.03

@onready var rank_icon: TextureRect = get_node(R + "RankPanel/LeftBg/MarginContainerLeft/VBoxContainer/RankIcon")

@onready var title_edit: LineEdit = get_node(R + "MarginContainer/VBoxContainer/CreateForm/HBoxContainer/TitleEdit")
@onready var create_button: Button = get_node(R + "MarginContainer/VBoxContainer/CreateForm/HBoxContainer/CreateButton")
@onready var desc_edit: TextEdit = get_node(R + "MarginContainer/VBoxContainer/CreateForm/DescriptionText")
@onready var task_list: VBoxContainer = get_node(R + "MarginContainer/VBoxContainer/ScrollContainer/TaskList")

@onready var rank_name_label: Label = get_node(R + "RankPanel/LeftBg/MarginContainerLeft/VBoxContainer/RankName")
@onready var rank_progress: ProgressBar = get_node(R + "RankPanel/LeftBg/MarginContainerLeft/VBoxContainer/RankProgressBar")
@onready var xp_label: Label = get_node(R + "RankPanel/LeftBg/MarginContainerLeft/VBoxContainer/XPLable")
@onready var left_bg: TextureRect = get_node(R + "RankPanel/LeftBg")
@onready var right_bg: TextureRect = $RightBg

@onready var alert_dialog: AcceptDialog = $AlertDialog
@onready var alert_label: Label = $AlertDialog/AlertLabel
@onready var text_choice_dialog: ConfirmationDialog = $TextChoiceDialog

@onready var duration_dialog: ConfirmationDialog = $TimeSetDialog
@onready var years_box: SpinBox = $TimeSetDialog/GridContainer/YearsBox
@onready var months_box: SpinBox = $TimeSetDialog/GridContainer/MonthsBox
@onready var days_box: SpinBox = $TimeSetDialog/GridContainer/DaysBox
@onready var hours_box: SpinBox = $TimeSetDialog/GridContainer/HoursBox
@onready var mins_box: SpinBox = $TimeSetDialog/GridContainer/MinutsBox

@onready var diff_dialog: ConfirmationDialog = $DifficultyDialog
@onready var diff_label: Label = $DifficultyDialog/VBoxContainer/DifficulttyLable
@onready var easy_btn: Button = $DifficultyDialog/VBoxContainer/HBoxContainer/EasyButton
@onready var medium_btn: Button = $DifficultyDialog/VBoxContainer/HBoxContainer/MediumButton
@onready var hard_btn: Button = $DifficultyDialog/VBoxContainer/HBoxContainer/HardButton

@onready var settings_button: Button = get_node(R + "RankPanel/LeftBg/MarginContainerLeft/VBoxContainer/SettingButton")

var _bar_fill: StyleBoxFlat
var _col_tw: Tween
var pending_title: String = ""
var pending_desc: String = ""
var pending_minutes: float = 0.0
var selected_diff: int = TaskDataSet.Difficulty.EASY
var title_labels := {}
var rank_up_dialog: AcceptDialog
var rank_up_title: Label
var rank_up_icon: TextureRect
var rank_up_name: Label
var last_rank: int = 1
var range_labels: Array = []
var alert_icon: TextureRect
var alert_head: Label
var alert_task: Label
var left_anim: Control
var right_anim: Control
var _bar_tw: Tween
var _bar_target: float = 0.0
var _bar_rank: int = 0
var _jelly_tw: Tween
var _wave_mat: ShaderMaterial
var _amp_tw: Tween
var stats_name_labels: Array = []
var stats_value_labels: Array = []
var stats_rate_value: Label
var stats_rate_caption: Label
var stats_segments: Array = []

var fx_layer: Control
var _fx_n: int = 0
var settings_ui: Node

func _ready() -> void:
	left_anim = _make_animator(left_bg)
	right_anim = _make_animator(right_bg)
	settings_ui = SETTINGS_UI.new()
	add_child(settings_ui)
	settings_ui.build()
	settings_ui.data_changed.connect(func(): last_rank = RankManager.get_rank())
	diff_dialog.title = ""
	duration_dialog.title = ""
	for n in ["title_edit", "create_button", "desc_edit", "task_list", "rank_name_label", "rank_progress", "xp_label", "left_bg", "right_bg", "text_choice_dialog"]:
		if get(n) == null:
			push_error("NULL: " + n)
	ThemeManager.theme_changed.connect(_apply_theme)
	ThemeManager.ask_text_choice.connect(_on_ask_text_choice)
	text_choice_dialog.confirmed.connect(func(): ThemeManager.set_text_choice(true))
	text_choice_dialog.canceled.connect(func(): ThemeManager.set_text_choice(false))
	LangManager.language_changed.connect(_apply_texts)
	settings_button.pressed.connect(func(): settings_ui.open())
	_wrap_alert_dialog()
	_build_rank_up_dialog()
	_ensure_default_theme()
	settings_ui.fill_theme_picker()
	settings_ui.fill_lang_picker()
	
	
	last_rank = RankManager.get_rank()
	_apply_theme()
	easy_btn.pressed.connect(func(): _select_diff(TaskDataSet.Difficulty.EASY))
	medium_btn.pressed.connect(func(): _select_diff(TaskDataSet.Difficulty.MEDIUM))
	hard_btn.pressed.connect(func(): _select_diff(TaskDataSet.Difficulty.HARD))
	_select_diff(TaskDataSet.Difficulty.EASY)
	TaskDataManager.progress_alert.connect(_on_progress_alert)
	diff_dialog.confirmed.connect(_on_difficulty_confirmed)
	duration_dialog.confirmed.connect(_on_duration_confirmed)
	create_button.pressed.connect(_on_create_pressed)
	TaskDataManager.tasks_changed.connect(_rebuild_list)
	TaskDataManager.task_overdue.connect(_on_task_overdue)
	RankManager.xp_changed.connect(_update_rank_panel)
	RankManager.rank_changed.connect(_on_rank_changed)
	_bar_fill = StyleBoxFlat.new()
	_bar_fill.bg_color = BAR_BASE
	_setup_wave_bar()
	fx_layer = Control.new()
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fx_layer)
	RankManager.xp_delta.connect(_on_xp_delta)
	alert_dialog.exclusive = false
	var grid := years_box.get_parent() as GridContainer
	var spins := [years_box, months_box, days_box, hours_box, mins_box]
	var names := ["Year", "Month", "Day", "Hour", "Minutes"]
	var labels: Array = []
	for s in spins:
		labels.append(grid.get_child(s.get_index() - 1) as Label)
	range_labels = labels

	grid.columns = 5
	for i in 5:
		grid.move_child(labels[i], i)
	for i in 5:
		grid.move_child(spins[i], 5 + i)

	for i in 5:
		labels[i].text = names[i]
		labels[i].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		spins[i].custom_minimum_size.x = 100

	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER	


	_wrap_with_title(duration_dialog, "Duration")
	_wrap_with_title(diff_dialog, "Difficulty")
	ThemeManager.theme_changed.connect(_apply_texts)
	_build_stats()
	TaskDataManager.tasks_changed.connect(_update_stats)
	_apply_texts()
	_update_rank_panel()
	_rebuild_list()

func _on_create_pressed() -> void:
	var title := title_edit.text.strip_edges()
	if title == "":
		return
	pending_title = title
	pending_desc = desc_edit.text.strip_edges()
	for b in [years_box, months_box, days_box, hours_box, mins_box]:
		b.value = 0
	mins_box.value = 1
	duration_dialog.popup_centered(ThemeManager.dialog_size)

func _on_duration_confirmed() -> void:
	var minutes := years_box.value * 518400.0 \
	+ months_box.value * 43200.0 \
	+ days_box.value * 1440.0 \
	+ hours_box.value * 60.0 \
	+ mins_box.value
	if minutes <= 0:
		return
	pending_minutes = minutes
	_select_diff(TaskDataSet.Difficulty.EASY)
	diff_dialog.popup_centered(ThemeManager.dialog_size)

func _on_difficulty_confirmed() -> void:
	TaskDataManager.create_task(pending_title, pending_minutes, pending_desc, "", selected_diff)
	title_edit.clear()
	desc_edit.clear()

var _rebuild_queued: bool = false
var _list_sig: String = ""

func _rebuild_list() -> void:
	if _rebuild_queued:
		return
	_rebuild_queued = true
	_do_rebuild.call_deferred()

func _collect_sig(t: TaskDataSet, out: Array) -> void:
	out.append("%s:%d:%s:%d:%s" % [t.id, t.status, t.title, t.description.hash(), str(t.deadline)])
	for c in TaskDataManager.get_children_of(t.id):
		_collect_sig(c, out)

func _do_rebuild() -> void:
	_rebuild_queued = false
	var sig: Array = []
	for t in TaskDataManager.get_root_tasks():
		_collect_sig(t, sig)
	var s := "|".join(sig)
	if s == _list_sig and task_list.get_child_count() > 0:
		_apply_collapse()
		return
	_list_sig = s
	for child in task_list.get_children():
		task_list.remove_child(child)
		child.queue_free()
	for t in TaskDataManager.get_root_tasks():
		_add_task_recursive(t, 0)
	_apply_collapse()

func _apply_collapse() -> void:
	var by_id := {}
	var hid := {}
	for w in task_list.get_children():
		var t: TaskDataSet = w.get_child(0).task
		by_id[t.id] = t
		var h := false
		if t.parent_id != "" and by_id.has(t.parent_id):
			h = hid.get(t.parent_id, false) or by_id[t.parent_id].collapsed
		hid[t.id] = h
		w.visible = not h

func _add_task_recursive(t: TaskDataSet, depth: int) -> void:
	var wrapper := MarginContainer.new()
	wrapper.add_theme_constant_override("margin_left", depth * 40)
	task_list.add_child(wrapper)
	var item := TASK_ITEM.instantiate()
	wrapper.add_child(item)
	item.setup(t, depth)
	for child in TaskDataManager.get_children_of(t.id):
		_add_task_recursive(child, depth + 1)

func _on_task_overdue(t: TaskDataSet) -> void:
	var c := TaskDataManager.count_tree(t.id)
	if t.parent_id != "":
		return
	if not SettingsManager.notify_timeup:
		return
	_set_alert_icon("res://Icons/timeup.png")
	alert_head.text = ThemeManager.t("time_up")
	alert_task.text = t.title
	alert_label.text = ThemeManager.t("deadline_passed") % c.x
	alert_dialog.popup_centered(ThemeManager.dialog_size)

func _select_diff(d: int) -> void:
	selected_diff = d
	var buttons := [easy_btn, medium_btn, hard_btn]
	for i in buttons.size():
		var b: Button = buttons[i]
		var on := (i == d)
		b.set_pressed_no_signal(on)
		b.modulate = Color(1, 1, 1) if on else Color(0.65, 0.65, 0.65)
		b.custom_minimum_size.y = 92 if on else 70

func _update_rank_panel() -> void:
	var r := RankManager.get_rank()
	rank_name_label.text = RankManager.get_rank_name()
	rank_icon.texture = load("res://Icons/rank_%d.png" % r)
	_set_bar(RankManager.get_progress(), r)
	if r >= RankManager.MAX_RANK:
		xp_label.text = ThemeManager.t("xp_max") % RankManager.xp
	else:
		xp_label.text = ThemeManager.t("xp_fmt") % [RankManager.xp, RankManager.xp_for_rank(r + 1)]


func _on_progress_alert(t: TaskDataSet, percent: int, remaining: int, total: int) -> void:
	if not SettingsManager.notify_progress:
		return
	var left := int(max(TaskDataManager.get_time_left(t), 0.0))
	alert_head.text = ThemeManager.t("time_used") % percent
	_set_alert_icon("res://Icons/progress_%d.png" % percent)
	alert_task.text = t.title
	alert_label.text = ThemeManager.t("progress_body") % [remaining, total, TaskDataManager.format_time(left)]
	alert_dialog.popup_centered(ThemeManager.dialog_size)
	
	
const DEFAULT_THEME := "res://Themes/desert/"

func _ensure_default_theme() -> void:
	var themes: Array = ThemeManager.list_themes()
	if themes.size() > 0 and ThemeManager.current_path == "":
		var pick: String = DEFAULT_THEME if themes.has(DEFAULT_THEME) else themes[0]
		ThemeManager.apply(pick, false)


func _apply_theme() -> void:
	left_bg.texture = ThemeManager.left_tex
	right_bg.texture = ThemeManager.right_tex
	theme = ThemeManager.ui_theme
	for d in [alert_dialog, text_choice_dialog, rank_up_dialog, duration_dialog, diff_dialog]:
		if d == null:
			continue
		d.theme = ThemeManager.ui_theme
		ThemeManager.make_dialog_transparent(d)
	settings_ui.apply_theme()
	left_anim.build(ThemeManager.animations_for("left_panel"))
	right_anim.build(ThemeManager.animations_for("right_area"))
		
		
func _on_ask_text_choice() -> void:
	text_choice_dialog.title = ThemeManager.t("theme_text_title")
	text_choice_dialog.dialog_text = ThemeManager.t("theme_text_ask")
	text_choice_dialog.popup_centered(ThemeManager.dialog_size)


func _wrap_with_title(d: AcceptDialog, text: String) -> void:
	var box := VBoxContainer.new()
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(lbl)
	for c in d.get_children():
		if c is Control:
			d.remove_child(c)
			box.add_child(c)
	d.add_child(box)
	title_labels[d] = lbl
	



func _apply_texts() -> void:
	var t := ThemeManager.t
	settings_button.text = t.call("tooltip_settings")
	rank_up_title.text = ThemeManager.t("rank_up")
	create_button.text = t.call("create")
	title_edit.placeholder_text = t.call("task_name")
	desc_edit.placeholder_text = t.call("task_desc")
	easy_btn.text = t.call("easy")
	medium_btn.text = t.call("medium")
	hard_btn.text = t.call("hard")
	for d in [alert_dialog, text_choice_dialog, duration_dialog, rank_up_dialog, diff_dialog]:
		d.ok_button_text = t.call("ok")
		if d is ConfirmationDialog:
			d.cancel_button_text = t.call("cancel")
	if title_labels.has(duration_dialog):
		title_labels[duration_dialog].text = t.call("duration")
	if title_labels.has(diff_dialog):
		title_labels[diff_dialog].text = t.call("difficulty")
	var names := ["year", "month", "day", "hour", "minute"]
	for i in 5:
		range_labels[i].text = t.call(names[i])
	settings_ui.apply_texts()
	_update_stats()
	_update_rank_panel()


func _build_rank_up_dialog() -> void:
	rank_up_dialog = AcceptDialog.new()
	rank_up_dialog.exclusive = false
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	rank_up_title = Label.new()
	rank_up_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rank_up_icon = TextureRect.new()
	rank_up_icon.custom_minimum_size = Vector2(128, 128)
	rank_up_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rank_up_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rank_up_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rank_up_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rank_up_name = Label.new()
	rank_up_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(rank_up_title)
	box.add_child(rank_up_icon)
	box.add_child(rank_up_name)
	rank_up_dialog.add_child(box)
	add_child(rank_up_dialog)

func _on_rank_changed(new_rank: int) -> void:
	var up := new_rank > last_rank
	last_rank = new_rank
	if not up or not SettingsManager.notify_rankup:
		return
	rank_up_icon.texture = load("res://Icons/rank_%d.png" % new_rank)
	rank_up_name.text = RankManager.get_rank_name()
	rank_up_dialog.popup_centered(ThemeManager.dialog_size)


func _wrap_alert_dialog() -> void:
	var box := HBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 28)
	alert_icon = TextureRect.new()
	alert_icon.custom_minimum_size = Vector2(128, 128)
	alert_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	alert_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	alert_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	alert_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var text_box := VBoxContainer.new()
	text_box.add_theme_constant_override("separation", 8)
	text_box.custom_minimum_size.x = 320
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	alert_head = Label.new()
	alert_head.add_theme_font_size_override("font_size", 30)
	alert_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alert_task = Label.new()
	alert_task.add_theme_font_size_override("font_size", 22)
	alert_task.modulate = Color(1, 1, 1, 0.8)
	alert_task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alert_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	alert_head.custom_minimum_size.x = 380
	alert_task.custom_minimum_size.x = 380
	alert_label.custom_minimum_size.x = 380
	alert_dialog.remove_child(alert_label)
	text_box.add_child(alert_head)
	text_box.add_child(alert_task)
	text_box.add_child(alert_label)
	box.add_child(alert_icon)
	box.add_child(text_box)
	alert_dialog.add_child(box)

func _set_alert_icon(path: String) -> void:
	alert_icon.texture = load(path) if ResourceLoader.exists(path) else null
	alert_icon.visible = alert_icon.texture != null

func _stat_box(color: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	return sb

func _build_stats() -> void:
	var parent: Node = xp_label.get_parent()
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cs := _stat_box(Color(0, 0, 0, 0.35), 10)
	cs.set_border_width_all(1)
	cs.border_color = Color(1, 1, 1, 0.1)
	cs.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", cs)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	stats_rate_value = Label.new()
	stats_rate_value.add_theme_font_size_override("font_size", 28)
	stats_rate_value.modulate = STAT_RATE_COLOR
	stats_rate_caption = Label.new()
	stats_rate_caption.add_theme_font_size_override("font_size", 13)
	stats_rate_caption.modulate = Color(1, 1, 1, 0.75)
	stats_rate_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_rate_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_rate_caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(stats_rate_value)
	head.add_child(stats_rate_caption)
	col.add_child(head)

	var track := PanelContainer.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_theme_stylebox_override("panel", _stat_box(Color(1, 1, 1, 0.12), 4))
	var seg := HBoxContainer.new()
	seg.custom_minimum_size.y = 8
	seg.add_theme_constant_override("separation", 2)
	for i in STAT_KEYS.size():
		var p := Panel.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", _stat_box(STAT_COLORS[i], 4))
		seg.add_child(p)
		stats_segments.append(p)
	track.add_child(seg)
	col.add_child(track)

	for i in STAT_KEYS.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.add_theme_stylebox_override("panel", _stat_box(STAT_COLORS[i], 5))
		var n := Label.new()
		n.add_theme_font_size_override("font_size", 15)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.modulate = Color(1, 1, 1, 0.85)
		var v := Label.new()
		v.add_theme_font_size_override("font_size", 15)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(dot)
		row.add_child(n)
		row.add_child(v)
		col.add_child(row)
		stats_name_labels.append(n)
		stats_value_labels.append(v)
	parent.add_child(card)
	parent.move_child(card, xp_label.get_index() + 1)

func _update_stats() -> void:
	if stats_name_labels.is_empty():
		return
	var s: Dictionary = TaskDataManager.get_stats()
	var counts := [int(s["done"]), int(s["failed"]), int(s["pending"])]
	var finished: int = counts[0] + counts[1]
	stats_rate_value.text = "—" if finished == 0 else "%d%%" % int(round(100.0 * counts[0] / finished))
	stats_rate_caption.text = ThemeManager.t("stat_rate")
	for i in STAT_KEYS.size():
		stats_name_labels[i].text = ThemeManager.t(STAT_KEYS[i])
		stats_value_labels[i].text = str(counts[i])
		stats_segments[i].visible = counts[i] > 0
		stats_segments[i].size_flags_stretch_ratio = maxf(counts[i], 0.001)

func _make_animator(parent: Control) -> Control:
	var a: Control = THEME_ANIMATOR.new()
	parent.add_child(a)
	parent.move_child(a, 0)
	return a

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		SettingsManager.set_fullscreen(not SettingsManager.fullscreen)



func _find_row(id: String) -> Control:
	for w in task_list.get_children():
		var item: Control = w.get_child(0)
		if w.visible and item.task.id == id:
			return item
	return null



func _pulse_bar(good: bool) -> void:
	rank_progress.modulate = Color(0.7, 1.0, 0.7) if good else Color(1.0, 0.6, 0.6)
	create_tween().tween_property(rank_progress, "modulate", Color.WHITE, 0.35)
	
	
	
func _make_orb(good: bool, scale_f: float) -> TextureRect:
	var path := "res://Icons/xp_blue.png" if good else "res://Icons/xp_red.png"
	if not ResourceLoader.exists(path):
		path = "res://Icons/xp_blue.png"
		
	var orb := TextureRect.new()
	orb.texture = load(path)
	orb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	orb.stretch_mode = TextureRect.STRETCH_SCALE
	orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	orb.size = orb.texture.get_size() * scale_f
	orb.pivot_offset = orb.size / 2.0
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return orb

func _on_xp_delta(t: TaskDataSet, amount: int) -> void:
	if amount == 0:
		return
	var good := amount > 0
	var count := clampi(4 + int(absi(amount) / 3.0), 3, 31)
	var start: Vector2 = task_list.get_global_rect().get_center()
	var row := _find_row(t.id)
	if row != null:
		start = row.get_global_rect().get_center()
	var end: Vector2 = rank_progress.get_global_rect().get_center()
	var base_delay := 0.15 * mini(_fx_n, 6)
	_fx_n += 1
	for i in count:
		var orb := _make_orb(good, randf_range(0.8, 1.2))
		fx_layer.add_child(orb)
		orb.scale = Vector2.ZERO
		orb.global_position = start - orb.size / 2.0
		var burst := start + Vector2(randf_range(-70.0, 70.0), randf_range(-45.0, 25.0)) - orb.size / 2.0
		var dest := end + Vector2(randf_range(-20.0, 20.0), randf_range(-4.0, 4.0)) - orb.size / 2.0
		var tw := create_tween()
		tw.tween_interval(base_delay + i * 0.05)
		tw.tween_property(orb, "scale", Vector2.ONE, 0.12)
		tw.parallel().tween_property(orb, "global_position", burst, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.12)
		tw.tween_property(orb, "global_position", dest, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(orb, "scale", Vector2(0.4, 0.4), 0.6)
		var last := (i == count - 1)
		tw.tween_callback(func():
			orb.queue_free()
			_jelly_hit(good)
			if last:
				_pulse_bar(good)
				_fx_n = maxi(_fx_n - 1, 0))


func _set_bar(target: float, r: int) -> void:
	if _bar_rank == 0:
		rank_progress.value = target
		_bar_target = target
		_bar_rank = r
		return
	if r == _bar_rank and is_equal_approx(target, _bar_target):
		return
	var up := r > _bar_rank or (r == _bar_rank and target > _bar_target)
	var total := BAR_TIME
	if _bar_tw:
		_bar_tw.kill()
	_bar_tw = create_tween()
	if r > _bar_rank:
		_bar_tw.tween_property(rank_progress, "value", 1.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_bar_tw.tween_callback(func(): rank_progress.value = 0.0)
		total += 0.35
	elif r < _bar_rank:
		_bar_tw.tween_property(rank_progress, "value", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_bar_tw.tween_callback(func(): rank_progress.value = 1.0)
		total += 0.35
	_bar_tw.tween_property(rank_progress, "value", target, BAR_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _col_tw:
		_col_tw.kill()
	_col_tw = create_tween()
	_col_tw.tween_property(_bar_fill, "bg_color", BAR_UP if up else BAR_DOWN, 0.3)
	_col_tw.tween_interval(maxf(total - 0.3, 0.0))
	_col_tw.tween_property(_bar_fill, "bg_color", BAR_BASE, 0.8)
	if _amp_tw:
		_amp_tw.kill()
	_amp_tw = create_tween()
	_amp_tw.tween_property(_wave_mat, "shader_parameter/amp", WAVE_BURST, 0.3)
	_amp_tw.tween_interval(maxf(total - 0.3, 0.0))
	_amp_tw.tween_property(_wave_mat, "shader_parameter/amp", WAVE_IDLE, 1.0)
	_bar_target = target
	_bar_rank = r


func _jelly_hit(good: bool) -> void:
	rank_progress.pivot_offset = rank_progress.size / 2.0
	rank_progress.scale = Vector2(1.03, 0.78) if good else Vector2(0.98, 0.7)
	if _jelly_tw:
		_jelly_tw.kill()
	_jelly_tw = create_tween()
	_jelly_tw.tween_property(rank_progress, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _setup_wave_bar() -> void:
	rank_progress.min_value = 0.0
	rank_progress.max_value = 1.0
	rank_progress.step = 0.0
	rank_progress.add_theme_stylebox_override("fill", StyleBoxEmpty.new())
	rank_progress.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_wave_mat = ShaderMaterial.new()
	_wave_mat.shader = WAVE_SHADER
	_wave_mat.set_shader_parameter("value", rank_progress.value)
	_wave_mat.set_shader_parameter("amp", WAVE_IDLE)
	_wave_mat.set_shader_parameter("fill_color", BAR_BASE)
	var rect := ColorRect.new()
	rect.color = Color.WHITE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.material = _wave_mat
	rank_progress.add_child(rect)
	rect.resized.connect(func(): _wave_mat.set_shader_parameter("size_px", rect.size))
	rank_progress.value_changed.connect(func(v: float): _wave_mat.set_shader_parameter("value", v))
	_bar_fill.changed.connect(func(): _wave_mat.set_shader_parameter("fill_color", _bar_fill.bg_color))
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
