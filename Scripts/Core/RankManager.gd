extends Node


signal xp_delta(task: TaskDataSet, amount: int)
signal xp_changed
signal rank_changed(new_rank: int)





const Rank_Name = ["Human", "Warrior", "Knight", "captain", "Cat Commander", "Dog Champion", "General", "Cat WarLord", "Legend", "Grandmaster", "Cat SwordMaster"]
const SAVE_PATH := "user://rank.json"
const BASE_XP := 100
const MAX_RANK := 11
const MULTIPLIERS := [1.0, 1.5, 2.0]
const FAIL_RATIO := 0.5
const SPEED_BONUS := 0.2

var xp: int = 0

func _ready() -> void:
	_load()

func xp_for_rank(rank: int) -> int:
	if rank <= 1:
		return 0
	return BASE_XP * int(pow(2, rank - 2))

func get_rank() -> int:
	var r := 1
	for i in range(2, MAX_RANK + 1):
		if xp >= xp_for_rank(i):
			r = i
	return r

func get_progress() -> float:
	var r := get_rank()
	if r >= MAX_RANK:
		return 1.0
	var low := xp_for_rank(r)
	var high := xp_for_rank(r + 1)
	return float(xp - low) / float(high - low)

func get_base_reward(t: TaskDataSet) -> float:
	var minutes: float = max(t.duration_minutes, 0.0)
	var base: float = minutes
	if minutes > 120.0:
		base = 120.0 + 60.0 * log(minutes / 120.0) / log(2.0)
	return base * MULTIPLIERS[t.difficulty]

func reward_complete(t: TaskDataSet) -> void:
	if t.scored:
		return
	t.scored = true
	var amount := get_base_reward(t)
	var total := t.deadline - t.created_at
	var used := Time.get_unix_time_from_system() - t.created_at
	if total > 0 and used < total * 0.5:
		amount *= 1.0 + SPEED_BONUS
	var before := xp
	_apply(int(round(amount)))
	xp_delta.emit(t, xp - before)

func penalize_fail(t: TaskDataSet) -> void:
	if t.scored:
		return
	t.scored = true
	var before := xp
	_apply(-int(round(get_base_reward(t) * FAIL_RATIO)))
	xp_delta.emit(t, xp - before)
	

func _apply(delta: int) -> void:
	var old_rank := get_rank()
	xp = max(xp + delta, 0)
	var new_rank := get_rank()
	print("XP: ", xp, " | rank: ", new_rank, " | change: ", delta)
	_save()
	xp_changed.emit()
	if new_rank != old_rank:
		rank_changed.emit(new_rank)

func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"xp": xp}))

func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		xp = int(parsed.get("xp", 0))
		
	
	
func set_xp(v: int) -> void:
	xp = max(v, 0)
	_save()
	xp_changed.emit()
 
func reset_xp() -> void:
	set_xp(0)


func get_rank_name() -> String:
	return Rank_Name[get_rank() - 1]
