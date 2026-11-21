extends Node

signal tasks_changed
signal task_overdue(task: TaskDataSet)
signal progress_alert(task: TaskDataSet, percent: int, remaining: int, total: int)

var tasks: Array = []

func _ready() -> void:
	tasks = TaskDB.load_tasks()

func create_task(title: String, minutes: float, description: String, parent_id: String = "", difficulty: int = 0) -> TaskDataSet:
	var now := Time.get_unix_time_from_system()
	var t := TaskDataSet.new()
	t.id = str(Time.get_ticks_usec()) + str(randi())
	t.title = title
	t.description = description
	t.parent_id = parent_id
	t.created_at = now
	t.difficulty = difficulty
	t.duration_minutes = minutes
	t.deadline = now + minutes * 60.0
	if parent_id != "":
		var parent := find_task(parent_id)
		if parent != null:
			t.deadline = parent.deadline
			t.duration_minutes = max((parent.deadline - now) / 60.0, 0.0)
			t.difficulty = parent.difficulty
	tasks.append(t)
	_save()
	tasks_changed.emit()
	return t
	
func delete_task(id: String) -> void:
	for child in get_children_of(id):
		delete_task(child.id)
	var t := find_task(id)
	if t != null:
		tasks.erase(t)
	_save()
	tasks_changed.emit()
		
	

func get_time_left(t: TaskDataSet) -> float:
	return t.deadline - Time.get_unix_time_from_system()

func _process(_delta: float) -> void:
	_check_progress_alerts()
	for t in tasks:
		if t.status == TaskDataSet.Status.PENDING and get_time_left(t) <= 0:
			t.status = TaskDataSet.Status.FAILED
			RankManager.penalize_fail(t)
			_fail_descendants(t.id)
			_save()
			task_overdue.emit(t)
			tasks_changed.emit()

func _save() -> void:
	TaskDB.save_tasks(tasks)
	
	
func find_task(id: String) -> TaskDataSet:
	for t in tasks:
		if t.id == id:
			return t
	return null

func complete_task(id: String) -> void:
	var t := find_task(id)
	if t != null and t.status == TaskDataSet.Status.PENDING:
		t.status = TaskDataSet.Status.COMPLETED
		RankManager.reward_complete(t)
		_check_parent_completion(t)
		_save()
		tasks_changed.emit()

func fail_task(id: String) -> void:
	var t := find_task(id)
	if t != null and t.status == TaskDataSet.Status.PENDING:
		t.status = TaskDataSet.Status.FAILED
		RankManager.penalize_fail(t)
		_fail_descendants(t.id)
		_save()
		tasks_changed.emit()
		
func set_description(id: String, text: String) -> void:
	var t := find_task(id)
	if t != null:
		t.description = text
		_save()

func get_stats() -> Dictionary:
	var done := 0
	var failed := 0
	var pending := 0
	for t in tasks:
		if t.status == TaskDataSet.Status.PENDING:
			print("PENDING: ", t.title, " | left_sec=", get_time_left(t), " | formatted=", format_time(int(max(get_time_left(t), 0.0))))
		match t.status:
			TaskDataSet.Status.COMPLETED:
				done += 1
			TaskDataSet.Status.FAILED:
				failed += 1
			_:
				pending += 1
	return {"done": done, "failed": failed, "pending": pending}

func get_root_tasks() -> Array:
	var result: Array = []
	for t in tasks:
		if t.parent_id == "":
			result.append(t)
	return result

func get_children_of(id: String) -> Array:
	var result: Array = []
	for t in tasks:
		if t.parent_id == id:
			result.append(t)
	return result

func toggle_collapsed(id: String) -> void:
	var t := find_task(id)
	if t != null:
		t.collapsed = not t.collapsed
		_save()
		tasks_changed.emit()

func _check_parent_completion(child: TaskDataSet) -> void:
	if child.parent_id == "":
		return
	var parent := find_task(child.parent_id)
	if parent == null or parent.status != TaskDataSet.Status.PENDING:
		return
	for sibling in get_children_of(parent.id):
		if sibling.status != TaskDataSet.Status.COMPLETED:
			return
	parent.status = TaskDataSet.Status.COMPLETED
	_check_parent_completion(parent)



func _fail_descendants(id: String) -> void:
	for child in get_children_of(id):
		if child.status == TaskDataSet.Status.PENDING:
			child.status = TaskDataSet.Status.FAILED
			RankManager.penalize_fail(child)
		_fail_descendants(child.id)
		
func count_tree(id: String) -> Vector2i:
	var t := find_task(id)
	var total := 1
	var remaining := 1 if (t != null and t.status == TaskDataSet.Status.PENDING) else 0
	for child in get_children_of(id):
		var c := count_tree(child.id)
		total += c.x
		remaining += c.y
	return Vector2i(total, remaining)

func _check_progress_alerts() -> void:
	for t in tasks:
		if t.parent_id != "" or t.status != TaskDataSet.Status.PENDING:
			continue
		var total_time: float = max(t.deadline - t.created_at, 1.0)
		var used: float = Time.get_unix_time_from_system() - t.created_at
		var ratio := used / total_time
		var pct := 0
		if ratio >= 0.8 and not t.notified_80:
			t.notified_80 = true
			t.notified_50 = true
			pct = 80
		elif ratio >= 0.5 and not t.notified_50:
			t.notified_50 = true
			pct = 50
		if pct > 0:
			var c := count_tree(t.id)
			_save()
			progress_alert.emit(t, pct, c.y, c.x)
			
func format_time(total_secs: int) -> String:
	var years := total_secs / 31104000
	var rest := total_secs % 31104000
	var months := rest / 2592000
	rest = rest % 2592000
	var days := rest / 86400
	rest = rest % 86400
	var hours := rest / 3600
	rest = rest % 3600
	var mins := rest / 60
	var secs := rest % 60
	var units := [[years, "y"], [months, "m"], [days, "d"], [hours, "h"], [mins, "min"], [secs, "s"]]
	var parts: Array = []
	for u in units:
		if u[0] > 0:
			parts.append("%d%s" % [u[0], u[1]])
			if parts.size() == 2:
				break
	if parts.is_empty():
		return "0s"
	return " ".join(parts)

func replace_all(new_tasks: Array) -> void:
	tasks = new_tasks
	_save()
	tasks_changed.emit()
	
	
	
