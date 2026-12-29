extends Node
## FFBot ACT: fight state for the damage meter (floor, party, HP, turns, dots), and the only script that writes files, in live:
##   battlelog.json (from ffbot_act_log.gd) and state.json: at most twice a second, only when something changed
##   battlelog.js and state.js: the same data, for a web browser without OBS      battles.log: one line per action
##   runs.js: one line per finished run, for the page runs.html
## The disk work is done in another thread: the game never waits for it.
## READ ONLY: it never changes the game, the fights or the save files, and it sends nothing over the network.
## FFBot is a game by Elbody: https://www.patreon.com/elbody
const EVERY := 0.5
const SLOTS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 100, 101, 102]
const ACTOR := ["name", "unit", "hp", "maxhp", "staggeramount", "spe", "atk", "mag", "spi", "def"]
var dir := ""
var sent := {} # last text written to each file, and when
var job := -1
var tracker = null
var t := 0.0
var win = null # the meter in its own window (ffbot_act_window.gd)

func _ready() -> void:
	# override.cfg loads this file by two paths (relative and absolute): only one copy stays
	if Engine.has_meta("ffbot_act_state"):
		queue_free()
		return
	Engine.set_meta("ffbot_act_state", true)
	process_mode = Node.PROCESS_MODE_ALWAYS
	dir = OS.get_executable_path().get_base_dir().path_join("ffbot_act/live")
	DirAccess.make_dir_recursive_absolute(dir)
	var w: String = get_script().resource_path.get_base_dir().path_join("ffbot_act_window.gd")
	if FileAccess.file_exists(w):
		win = load(w).new()
		win.dir = dir.get_base_dir()
		add_child(win)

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
			if i < 100 and a.get("sub") is Dictionary: # Echo, Critical, Burst...: for the bonuses of the floor
				s.actors[id].sub = {}
				for k in a["sub"]:
					s.actors[id].sub[str(k)] = _num(a["sub"][k])
			if i < 100 and a.get("passives") is Array: # equipped materia, awakening and talent: where a bonus comes from
				s.actors[id].passives = a["passives"].map(func(p): return str(p))
	var text := JSON.stringify(s)
	var acts = get_node_or_null("/root/FFBotActLog")
	if acts == null:
		acts = get_node_or_null("/root/FFBotActLogAbs")
	if win != null:
		win.feed(s, acts, Time.get_ticks_msec() / 1000.0)
	_write(s, acts)

func _write(s: Dictionary, acts) -> void:
	if job >= 0:
		if not WorkerThreadPool.is_task_completed(job):
			return # slow disk: next time
		WorkerThreadPool.wait_for_task_completion(job)
		job = -1
	var all := {"state": s}
	var lines := []
	if acts != null and is_instance_valid(acts.tt):
		all["battlelog"] = acts.data()
		lines = acts.lines
		acts.lines = []
	var todo := {}
	for f in all:
		var now: float = all[f].t
		all[f].erase("t")
		var text := JSON.stringify(all[f])
		if sent.has(f) and sent[f][0] == text and now - sent[f][1] < 2: # nothing new: only a sign of life
			continue
		sent[f] = [text, now]
		todo[f] = "{\"t\":%.3f,%s" % [now, text.substr(1)]
	var runs := []
	if win != null:
		runs = win.runs
		win.runs = []
	if not todo.is_empty() or not lines.is_empty() or not runs.is_empty():
		job = WorkerThreadPool.add_task(_disk.bind(todo, lines, runs))

func _exit_tree() -> void:
	if job >= 0:
		WorkerThreadPool.wait_for_task_completion(job)
		job = -1

func _disk(todo: Dictionary, lines: Array, runs: Array) -> void:
	for f in todo:
		_save(dir.path_join(f + ".json"), todo[f])
		_save(dir.path_join(f + ".js"), "ACT_FILE(\"%s.json\",%s)" % [f, todo[f]])
	_append("battles.log", lines)
	_keep(runs)

# The last 200 runs. The whole file is replaced at once: a line cut by a crash would make all the others unreadable
func _keep(runs: Array) -> void:
	if runs.is_empty():
		return
	var to := dir.path_join("runs.js")
	var old := FileAccess.get_file_as_string(to) if FileAccess.file_exists(to) else ""
	if old == "" and FileAccess.file_exists(to): # busy: never replace what could not be read
		_append("runs.js", runs)
		return
	var all := Array(old.split("\n", false)) + runs
	_save(to, "\n".join(all.slice(-200)) + "\n")

func _append(name_: String, lines: Array) -> void:
	if lines.is_empty():
		return
	var to := dir.path_join(name_)
	var old := to.get_basename() + ".old." + to.get_extension()
	var f := FileAccess.open(to, FileAccess.READ_WRITE if FileAccess.file_exists(to) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	for l in lines:
		f.store_line(l)
	var big := f.get_length() > 5000000
	f.close()
	if big:
		DirAccess.remove_absolute(old)
		DirAccess.rename_absolute(to, old)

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
