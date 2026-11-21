extends PanelContainer

enum Menu { DESCRIPTION, ADD_SUB, COMPLETE, FAIL, DELETE}

const COL_OK := Color(0.55, 0.85, 0.6)
const COL_WARN := Color(1.0, 0.75, 0.3)
const COL_DANGER := Color(1.0, 0.4, 0.35)
const COL_DONE := Color(0.5, 0.7, 1.0)
const COL_FAIL := Color(0.6, 0.6, 0.6)

var task: TaskDataSet
var depth: int = 0
var has_children: bool = false
var _acc: float = 1.0

@onready var margin: MarginContainer = $MarginContainer
@onready var title_label: Label = $MarginContainer/HBoxContainer/TitleLable
@onready var more_menu: MenuButton = $MarginContainer/HBoxContainer/MoreMenu
@onready var time_label: Label = $MarginContainer/HBoxContainer/TimeBadge/TimeLable
@onready var desc_dialog: AcceptDialog = $DescriptionDialog
@onready var desc_edit: TextEdit = $DescriptionDialog/Description
@onready var sub_dialog: ConfirmationDialog = $SubDialog
@onready var sub_title_edit: LineEdit = $SubDialog/VBoxContainer/SubTitleEdit
@onready var sub_desc_edit: TextEdit = $SubDialog/VBoxContainer/SubDescriptionEdite
@onready var toggle_button: Button = $MarginContainer/HBoxContainer/ToggleButton

func setup(t: TaskDataSet, d: int = 0) -> void:
	task = t
	depth = d
	has_children = not TaskDataManager.get_children_of(t.id).is_empty()
	LangManager.language_changed.connect(_apply_texts)
	title_label.text = t.title
	margin.add_theme_constant_override("margin_left", 12)
	var popup := more_menu.get_popup()
	popup.id_pressed.connect(_on_menu_selected)
	desc_dialog.confirmed.connect(_on_desc_confirmed)
	sub_dialog.confirmed.connect(_on_sub_confirmed)
	toggle_button.pressed.connect(_on_toggle_pressed)
	desc_dialog.title = t.title
	_apply_theme()
	ThemeManager.theme_changed.connect(_apply_theme)
	_apply_texts()
	ThemeManager.theme_changed.connect(_apply_texts)
	_refresh()

func _apply_texts() -> void:
	var popup := more_menu.get_popup()
	popup.clear()
	popup.add_item(ThemeManager.t("description"), Menu.DESCRIPTION)
	popup.add_item(ThemeManager.t("add_sub"), Menu.ADD_SUB)
	popup.add_separator()
	popup.add_item(ThemeManager.t("complete"), Menu.COMPLETE)
	popup.add_item(ThemeManager.t("fail"), Menu.FAIL)
	popup.add_item(ThemeManager.t("delete"), Menu.DELETE)
	sub_dialog.title = ThemeManager.t("subtask_title") % task.title
	for d in [desc_dialog, sub_dialog]:
		d.ok_button_text = ThemeManager.t("ok")
	sub_dialog.cancel_button_text = ThemeManager.t("cancel")
	_refresh()

func _on_add_sub_pressed() -> void:
	sub_title_edit.clear()
	sub_desc_edit.clear()
	sub_dialog.popup_centered()

func _on_sub_confirmed() -> void:
	var title := sub_title_edit.text.strip_edges()
	if title == "":
		return
	TaskDataManager.create_task(title, 0.0, sub_desc_edit.text.strip_edges(), task.id)

func _on_more_pressed() -> void:
	desc_edit.text = task.description
	desc_dialog.popup_centered()

func _on_desc_confirmed() -> void:
	TaskDataManager.set_description(task.id, desc_edit.text)

func _on_complete_pressed() -> void:
	TaskDataManager.complete_task(task.id)

func _on_fail_pressed() -> void:
	TaskDataManager.fail_task(task.id)

func _on_toggle_pressed() -> void:
	TaskDataManager.toggle_collapsed(task.id)
	_refresh()

func _on_delete_pressed() -> void:
	TaskDataManager.delete_task(task.id)


func _process(delta: float) -> void:
	if task == null:
		return
	_acc += delta
	if _acc >= 1.0:
		_acc = 0.0
		_refresh()
		

func _refresh() -> void:
	var pending := task.status == TaskDataSet.Status.PENDING
	var popup := more_menu.get_popup()
	popup.set_item_disabled(popup.get_item_index(Menu.ADD_SUB), not pending)
	popup.set_item_disabled(popup.get_item_index(Menu.COMPLETE), not pending)
	popup.set_item_disabled(popup.get_item_index(Menu.FAIL), not pending)
	toggle_button.disabled = not has_children
	toggle_button.modulate.a = 1.0 if has_children else 0.0
	toggle_button.text = "▶" if task.collapsed else "▼"
	if task.status == TaskDataSet.Status.COMPLETED:
		time_label.text = "✓ " + ThemeManager.t("done_label")
		time_label.modulate = COL_DONE
	elif task.status == TaskDataSet.Status.FAILED:
		time_label.text = "✕ " + ThemeManager.t("failed_label")
		time_label.modulate = COL_FAIL
	else:
		var left: float = max(TaskDataManager.get_time_left(task), 0.0)
		var total: float = max(task.deadline - task.created_at, 1.0)
		var ratio := left / total
		time_label.text = TaskDataManager.format_time(int(left))
		if ratio < 0.1:
			time_label.modulate = COL_DANGER
		elif ratio < 0.25:
			time_label.modulate = COL_WARN
		else:
			time_label.modulate = COL_OK
			
func _on_menu_selected(id: int) -> void:
	match id:
		Menu.DESCRIPTION:
			_on_more_pressed()
		Menu.ADD_SUB:
			_on_add_sub_pressed()
		Menu.COMPLETE:
			_on_complete_pressed()
		Menu.FAIL:
			_on_fail_pressed()
		Menu.DELETE:
			_on_delete_pressed()


func _apply_theme() -> void:
	if ThemeManager.row_style != null:
		add_theme_stylebox_override("panel", ThemeManager.row_style)
	else:
		remove_theme_stylebox_override("panel")
	for d in [desc_dialog, sub_dialog]:
		d.theme = ThemeManager.ui_theme
		ThemeManager.make_dialog_transparent(d)
