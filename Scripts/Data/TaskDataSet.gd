class_name TaskDataSet
extends RefCounted

enum Status { PENDING, COMPLETED, FAILED }
enum Difficulty { EASY, MEDIUM, HARD }

var id: String
var title: String
var created_at: float
var deadline: float
var status: Status = Status.PENDING
var difficulty: Difficulty = Difficulty.EASY
var scored: bool = false
var duration_minutes: float = 0.0
var parent_id: String = ""
var description: String = ""
var collapsed: bool = true
var notified_50: bool = false
var notified_80: bool = false

func write_dict() -> Dictionary:
	return {
		"id": id,
		"title": title,
		"created_at": created_at,
		"deadline": deadline,
		"status": status,
		"parent_id": parent_id,
		"description": description,
		"collapsed": collapsed,
		"difficulty": difficulty,
		"scored": scored,
		"duration_minutes": duration_minutes,
		"notified_50": notified_50,
		"notified_80": notified_80,
		
		 
	}

static func read_dict(d: Dictionary) -> TaskDataSet:
	var t := TaskDataSet.new()
	t.id = d.get("id", "")
	t.title = d.get("title", "")
	t.created_at = d.get("created_at", 0.0)
	t.deadline = d.get("deadline", 0.0)
	t.status = int(d.get("status", 0))
	t.parent_id = d.get("parent_id", "")
	t.description = d.get("description", "")
	t.collapsed = d.get("collapsed", true)
	t.difficulty = int(d.get("difficulty", 0))
	t.scored = d.get("scored", false)
	t.duration_minutes = d.get("duration_minutes", 0.0)
	
	t.notified_50 = d.get("notified_50", false)
	t.notified_80 = d.get("notified_80", false)
	
	return t
