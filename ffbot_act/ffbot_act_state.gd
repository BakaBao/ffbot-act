extends Node
## FFBot ACT: fight state for the damage meter (floor, party, HP, turns, dots), written twice a second to live/state.json.
## READ ONLY: it never changes the game, the fights or the save files, and it sends nothing over the network.
## FFBot is a game by Elbody: https://www.patreon.com/elbody
const EVERY := 0.5
const SLOTS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 100, 101, 102]
const ACTOR := ["name", "unit", "hp", "maxhp", "staggeramount"]
var path := ""
var tracker = null
var t := 0.0

func _ready() -> void:
	# override.cfg loads this file by two paths (relative and absolute): only one copy stays
	if Engine.has_meta("ffbot_act_state"):
		queue_free()
		return
	Engine.set_meta("ffbot_act_state", true)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dir := OS.get_executable_path().get_base_dir().path_join("ffbot_act/live")
	DirAccess.make_dir_recursive_absolute(dir)
	path = dir.path_join("state.json")

func _process(delta: float) -> void:
	t += delta
	if t < EVERY:
		return
	t = 0.0
	if tracker == null or not is_instance_valid(tracker):
		tracker = get_tree().root.find_child("tiertracker", true, false)
	var tb = tracker.get("table") if tracker != null else null
	if tb == null:
		return
	var s := {"t": Time.get_unix_time_from_system(), "stage": _num(tracker.get("stage")), "cycle": _num(tracker.get("cycle")), "stages": 0, "hp": {}, "actors": {}, "turns": {}, "dots": {}}
	var ed = tracker.get("enemydatabase")
	var list = ed.get("enemylist") if ed != null else null
	if list is Dictionary and list.get("meta") is Dictionary:
		s.stages = _num(list["meta"].get("stages"))
	for k in ["battle_ongoing", "game_over_active"]:
		s[k] = tb.get(k) == true
	for k in ["playeramount", "enemyamount"]:
		s[k] = _num(tb.get(k))
	var actors = tb.get("actorlist_ready")
	var dots = tb.get("dots")
	var at = tracker.get("attack_scripts")
	var turns = at.get("turn_amount") if at != null else null
	for i in SLOTS:
		var id := str(i)
		s.hp[id] = _num(tb.get("hp%d" % i))
		if turns is Dictionary and turns.has(i):
			s.turns[id] = _num(turns[i])
		var d = dots.get(i) if dots is Dictionary else null
		if d is Dictionary:
			s.dots[id] = {"type": str(d.get("type")), "amount": _num(d.get("amount"))}
		var a = actors.get(i) if actors is Dictionary else null
		if a is Dictionary:
			s.actors[id] = {}
			for k in ACTOR:
				if a.get(k) != null:
					s.actors[id][k] = str(a[k]) if k in ["name", "unit"] else _num(a[k])
	var text := JSON.stringify(s)
	_save(path, text)
	_save(path.trim_suffix("on"), "ACT_FILE(\"state.json\"," + text + ")") # the same data as a script, for a web browser without OBS

func _save(to: String, text: String) -> void:
	var f := FileAccess.open(to + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(text)
	f.close()
	if DirAccess.rename_absolute(to + ".tmp", to) != OK:
		DirAccess.remove_absolute(to)
		DirAccess.rename_absolute(to + ".tmp", to)

func _num(v):
	return v if v is int or (v is float and is_finite(v)) else 0
