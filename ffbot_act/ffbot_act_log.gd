extends Node
## FFBot ACT 1.3: damage meter overlay for FFBot, by BakaBaoTV (https://www.twitch.tv/bakabaotv, tips: https://ko-fi.com/bakabaotv).
## FFBot is a free game by Elbody: play it at https://elbody.itch.io/ffbot, support its developer at https://www.patreon.com/elbody
## READ ONLY: it never changes the game, the fights or the save files, and it sends nothing over the network.
## Every number shown by the game goes through the damage_display node: it is read when it appears and grouped by action.
##   live/battlelog.json  last 12 actions, for the overlay      live/battles.log  one line per action (5 MB at most, then battles.old.log)
const PLAYERS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
const FOES := [100, 101, 102]
const IDLE := 0.7
const EATS := ["Cook", "Poach"]
const UNITS := {"k": 1e3, "M": 1e6, "B": 1e9, "t": 1e12, "qd": 1e15, "qn": 1e18}
const PROCS := ["Unsung Hero", "Twisted Hero", "Sacrifice", "Affinity", "Mist Sanctum", "Supportive", "Synergist", "Rescue", "Comeback"]
var procs := {}
var walls := {}
var raises := {}
var boosts := {}
var wall_was := {}
var stat_was := {}
var boost := {}
var rest_turn := -1
var boost_turn := -1
var proc_at := -1e9
var out_dir := ""
var tt = null
var display = null
var group = null
var events := []
var next_id := 1
var prev_hp := {}
var was_fighting := false
var taken := {}
const ON_FOES := ["paralysis", "petrify", "sleep", "stop", "oil"]
var dot_dmg := {}
var dot_share := {}
var dot_was := {}
var foe_hp := {}
var numbered := false
var marks := {}
var prev_lb := {}
var prev_turns := {}
var lb_fired := {}
var actor := 0
var msg_text := ""
var msg_shown := false
var name_text := ""
var name_turn := -1
var lb_name := ""
var lb_turn := -1
var t_write := 0.0
var t_find := 0.0
var tags := RegEx.create_from_string("\\[[^\\]]*\\]")
var digits := RegEx.create_from_string("\\d+")

func _ready() -> void:
	if Engine.has_meta("ffbot_battlelog"):
		queue_free()
		return
	Engine.set_meta("ffbot_battlelog", true)
	process_mode = Node.PROCESS_MODE_ALWAYS
	out_dir = OS.get_executable_path().get_base_dir().path_join("ffbot_act/live")
	if OS.has_environment("FFBOT_LOG_DIR"):
		out_dir = OS.get_environment("FFBOT_LOG_DIR")
	DirAccess.make_dir_recursive_absolute(out_dir)

func _process(delta: float) -> void:
	t_write += delta
	t_find += delta
	if tt == null or not is_instance_valid(tt) or display == null or not is_instance_valid(display):
		if t_find >= 1.0:
			t_find = 0.0
			_find()
		return
	_watch_turns()
	_watch_label()
	_watch_dots()
	_watch_status()
	_watch_team()
	_watch_hp()
	if group != null and Time.get_ticks_msec() / 1000.0 - group.at > IDLE:
		_close()
	if t_write >= 0.5:
		t_write = 0.0
		_write()

func _find() -> void:
	tt = get_tree().root.find_child("tiertracker", true, false)
	if tt == null or tt.get("attack_scripts") == null:
		return
	var d = tt.get("attack_scripts").get("damage_display_node")
	if d is Node:
		display = d
		if not display.child_entered_tree.is_connected(_on_number):
			display.child_entered_tree.connect(_on_number)
func _watch_turns() -> void:
	var tb = tt.get("table")
	var at = tt.get("attack_scripts")
	if tb == null or at == null:
		return
	var turns = at.get("turn_amount")
	if turns is Dictionary:
		for s in turns:
			if prev_turns.has(s) and int(turns[s]) > int(prev_turns[s]):
				actor = int(s)
			prev_turns[s] = turns[s]
	for s in PLAYERS + FOES:
		var need = tb.get("lbcharge%d" % s)
		var lb = tb.get("lb%d" % s)
		if lb != null and need != null and float(need) > 0:
			if prev_lb.has(s) and prev_lb[s] >= float(need) and float(lb) < prev_lb[s]:
				lb_fired[s] = Time.get_ticks_msec()
			prev_lb[s] = float(lb)
func _watch_label() -> void:
	var at = tt.get("attack_scripts")
	var label = at.get_node_or_null("../messagebox/message") if at != null else null
	if label == null:
		return
	var text := str(label.text)
	var shown: bool = label.visible
	if text != "" and (text != msg_text or (shown and not msg_shown)):
		_named(text)
	msg_text = text
	msg_shown = shown

func _named(text: String) -> void:
	var turn := _turn()
	name_text = text
	name_turn = turn
	if group != null and group.turn == turn and group.skill == "":
		group.skill = text

func _turn() -> int:
	var tb = tt.get("table")
	return int(tb.get("turn_in_a_row_counter")) if tb != null else -1

func _watch_hp() -> void:
	var tb = tt.get("table")
	if tb == null:
		return
	var fighting: bool = tb.get("battle_ongoing") == true
	for s in PLAYERS + FOES:
		var hp = tb.get("hp%d" % s)
		if hp == null:
			continue
		if fighting and s >= 100 and prev_hp.get(s, 0.0) > 0 and float(hp) <= 0 and msg_text in EATS and _author() != "" and _present(tb, s) and (group == null or group.turn != _turn()):
			_close()
			_push({"who": _author(), "skill": msg_text, "foe": false, "kind": "dmg", "total": float(prev_hp[s]), "hits": 1, "targets": 1, "crit": false, "burst": false, "cap": false,
				"weak": false, "wk": [], "el": "", "ko": 1, "lb": false, "types": {"o": float(prev_hp[s])}, "eat": true})
		elif group != null and prev_hp.get(s, 0.0) > 0 and float(hp) <= 0 and (s >= 100) != group.foe and _present(tb, s):
			group.ko += 1
		if fighting and was_fighting and s < 100 and prev_hp.get(s, 1.0) <= 0 and float(hp) > 0 and _present(tb, s):
			_add(raises, _author(), 1)
		if fighting and s < 100 and _present(tb, s):
			var lost: float = float(prev_hp.get(s, 0.0)) - maxf(float(hp), 0.0)
			if lost > 0.0:
				var who := _name(tb, s)
				taken[who] = float(taken.get(who, 0.0)) + lost
		prev_hp[s] = float(hp)
	was_fighting = fighting

func _add(to: Dictionary, who: String, n: int) -> void:
	to[who] = int(to.get(who, 0)) + n

func _boosted(who: String) -> void:
	if who != "" and _turn() != rest_turn and _turn() != boost_turn:
		boost_turn = _turn()
		boost = {"who": who, "at": Time.get_ticks_msec() / 1000.0}

func _watch_team() -> void:
	var tb = tt.get("table")
	if tb == null or tb.get("battle_ongoing") != true:
		wall_was.clear()
		stat_was.clear()
		boost = {}
		rest_turn = _turn()
		return
	var wall = tb.get("wall")
	var al = tb.get("actorlist_ready")
	var who := _author() if _turn() != rest_turn else ""
	var now := Time.get_ticks_msec() / 1000.0
	for s in PLAYERS:
		var a = al.get(s) if al is Dictionary and _present(tb, s) else null
		if not (a is Dictionary):
			continue
		var w = wall.get(s) if wall is Dictionary else null
		var n := int(w.get("amount", 0)) if w is Dictionary else 0
		if n > int(wall_was.get(s, 0)) and (s != actor or who == ""):
			_add(walls, who, n - int(wall_was.get(s, 0)))
		wall_was[s] = n
		var sum := 0.0
		for k in ["atk", "mag", "spi"]:
			sum += float(a.get(k, 0))
		if sum > float(stat_was.get(s, sum)) and s != actor:
			_boosted(who)
		stat_was[s] = sum
	if not boost.is_empty() and now - boost.at > 0.3:
		if absf(proc_at - boost.at) > 0.3:
			_add(boosts, boost.who, 1)
		boost = {}
func _author() -> String:
	return _name(tt.get("table"), actor) if actor > 0 and actor < 100 and int(prev_turns.get(actor, 0)) > 0 else ""
func _watch_dots() -> void:
	var tb = tt.get("table")
	if tb == null or tb.get("battle_ongoing") != true:
		dot_share.clear()
		dot_was.clear()
		foe_hp.clear()
		return
	var dots = tb.get("dots")
	for s in FOES:
		var hp := int(tb.get("hp%d" % s)) if tb.get("hp%d" % s) != null else 0
		var d = dots.get(s) if dots is Dictionary and _present(tb, s) else null
		var amount := maxi(0, int(d.get("amount", 0))) if d is Dictionary else 0
		var was := int(dot_was.get(s, 0))
		var lost := int(foe_hp.get(s, hp)) - hp
		if was > 0 and lost > 0 and not numbered and (lost == was or (hp == 1 and lost < was and amount == 0)):
			for who in dot_share[s]:
				dot_dmg[who] = float(dot_dmg.get(who, 0.0)) + lost * float(dot_share[s][who]) / was
		if amount > was:
			if not dot_share.has(s):
				dot_share[s] = {}
			var who := _author()
			dot_share[s][who] = float(dot_share[s].get(who, 0.0)) + amount - was
		elif amount == 0:
			dot_share.erase(s)
		elif amount < was:
			for who in dot_share[s]:
				dot_share[s][who] = float(dot_share[s][who]) * amount / was
		dot_was[s] = amount
		foe_hp[s] = hp
	numbered = false

func _watch_status() -> void:
	var tb = tt.get("table")
	var status = tb.get("status") if tb != null else null
	if not (status is Dictionary) or tb.get("battle_ongoing") != true:
		marks.clear()
		return
	for s in PLAYERS + FOES:
		var cur = status.get(s) if _present(tb, s) else null
		var on: Dictionary = marks.get(s, {})
		for k in (ON_FOES if s >= 100 else ["haste"]):
			var v := int(cur.get(k, 0)) if cur is Dictionary else 0
			if v <= 0:
				on.erase(k)
			elif not on.has(k) or v > on[k].now:
				on[k] = {"who": _author(), "max": v, "now": v}
				if k == "haste" and s != actor:
					_boosted(_author())
			else:
				on[k].now = v
		marks[s] = on
func _active() -> Array:
	var tb = tt.get("table")
	var out := []
	for s in dot_share:
		var d = tb.get("dots").get(s)
		for who in dot_share[s]:
			if d is Dictionary:
				out.append({"who": who, "s": s, "to": _name(tb, s), "k": str(d.get("type")), "v": roundf(dot_share[s][who])})
	for s in marks:
		for k in marks[s]:
			var m = marks[s][k]
			out.append({"who": m.who, "s": s, "to": _name(tb, s), "k": k, "v": snappedf(float(m.now) / m.max, 0.01)})
	return out

func _present(tb, s: int) -> bool:
	return s <= int(tb.get("playeramount")) if s < 100 else s < 100 + int(tb.get("enemyamount"))
func _on_number(n: Node) -> void:
	numbered = true
	_read.call_deferred(n, _hit_type())
func _hit_type() -> String:
	var stack := get_stack()
	for f in stack:
		var fn := str(f.function)
		if fn.begins_with("physical_"):
			return "p"
		if fn == "magical_multi" or fn == "magic_cast":
			return "m"
		if fn.length() > 1 and fn[0] in "oa" and fn[1] != fn[1].to_lower():
			return "o"
	return "?" if stack.is_empty() else "o"

func _read(n, type := "?") -> void:
	if not is_instance_valid(n) or tt == null or not is_instance_valid(tt):
		return
	if n.get("yell") == true:
		var said := tags.sub(str(n.get("elemental_print")), "", true)
		if said.begins_with("Limit Break\n") or said.begins_with("Unleash\n"):
			lb_name = said.get_slice("\n", 1).strip_edges()
			lb_turn = _turn()
		else:
			_proc(said.replace("\n", " ").strip_edges(), n.position)
		return
	var v := _amount(n.get("formula_damage"), str(n.get("notation")))
	var tb = tt.get("table")
	var at = tt.get("attack_scripts")
	if v <= 0 or tb == null or at == null:
		return
	_watch_turns()
	var heal := str(n.get("healing_bb_start")).contains("green")
	var target := _nearest(at, n.position)
	var who := actor
	var hit = tb.get("last_acted")
	if not heal and hit != null and int(hit) > 0 and (int(hit) >= 100) != (target >= 100):
		who = int(hit)
	if who == 0:
		return
	var turn := int(tb.get("turn_in_a_row_counter"))
	if group != null and (group.turn != turn or group.slot != who):
		_close()
	if group == null:
		group = {"turn": turn, "slot": who, "foe": who >= 100, "who": _name(tb, who), "skill": lb_name if lb_turn == turn else (name_text if name_turn == turn else ""), "wk": [],
			"lb": lb_turn == turn or Time.get_ticks_msec() - int(lb_fired.get(who, -99999)) < 6000, "dmg": 0.0, "types": {}, "heal": 0.0, "hits": 0, "to": {}, "healed": {},
			"crit": false, "burst": false, "cap": false, "weak": false, "el": _forced_element(tb, who), "ko": 0, "at": 0.0}
		lb_fired.erase(who)
	group.at = Time.get_ticks_msec() / 1000.0
	if heal:
		group.heal += v
		group.healed[target] = true
	else:
		group.dmg += v
		group.types[type] = float(group.types.get(type, 0.0)) + v
		group.hits += 1
		group.to[target] = true
		_add_weaknesses(tb, target)
		for k in ["crit", "burst", "cap"]:
			group[k] = group[k] or n.get(k) == true
		group.weak = group.weak or (str(n.get("elemental_print")).contains("Weak") and not _last_floor())
	_watch_label()
	_watch_hp()
func _proc(label: String, pos: Vector2) -> void:
	var tb = tt.get("table")
	var at = tt.get("attack_scripts")
	if not PROCS.has(label) or tb == null or at == null:
		return
	var best := 0
	var dist := 1e9
	for s in PLAYERS + FOES:
		var a = tb.get("actorlist_ready").get(s) if _present(tb, s) else null
		var p = at.get("player%d" % s)
		if a is Dictionary and a.get("passives") is Array and a.passives.has(label) and p is Node2D and p.position.distance_to(pos) < dist:
			dist = p.position.distance_to(pos)
			best = s
	if best == 0 or best >= 100:
		return
	proc_at = Time.get_ticks_msec() / 1000.0
	var who := _name(tb, best)
	if not procs.has(who):
		procs[who] = {}
	procs[who][label] = int(procs[who].get(label, 0)) + 1

func _amount(raw, unit: String) -> float:
	if raw is int or raw is float:
		return float(raw)
	var m := digits.search(tags.sub(str(raw), "", true))
	return float(m.get_string()) * float(UNITS.get(tags.sub(unit, "", true), 1.0)) if m != null else 0.0

func _nearest(at, pos: Vector2) -> int:
	var best := 0
	var dist := 1e9
	for s in PLAYERS + FOES:
		var p = at.get("player%d" % s)
		if p is Node2D and p.visible and p.position.distance_to(pos) < dist:
			dist = p.position.distance_to(pos)
			best = s
	return best

func _name(tb, s: int) -> String:
	var al = tb.get("actorlist_ready")
	var a = al.get(s) if al is Dictionary else null
	if not (a is Dictionary):
		return "?"
	return str(a.get("name")) if s < 100 and a.get("name") != null else str(a.get("unit", "?"))

func _close() -> void:
	var g = group
	group = null
	var base := {"who": g.who, "skill": g.skill if g.skill != "" else ("Limit Break" if g.lb else "Attack"), "foe": g.foe}
	if g.dmg > 0:
		var e := base.duplicate()
		e.merge({"kind": "dmg", "total": g.dmg, "hits": g.hits, "targets": g.to.size(), "crit": g.crit, "burst": g.burst, "cap": g.cap, "weak": g.weak, "wk": g.wk, "el": g.el, "ko": g.ko, "lb": g.lb, "types": g.types})
		_push(e)
	if g.heal > 0:
		var e := base.duplicate()
		e.merge({"kind": "heal", "total": g.heal, "targets": g.healed.size(), "lb": g.lb and g.dmg <= 0})
		_push(e)

func _push(e: Dictionary) -> void:
	e["id"] = next_id
	next_id += 1
	events.append(e)
	if events.size() > 12:
		events.pop_front()
	var path := out_dir.path_join("battles.log")
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line("%s  %s  %s" % [Time.get_datetime_string_from_system(), _floor(), JSON.stringify(e)])
	var big := f.get_length() > 5000000
	f.close()
	if big:
		DirAccess.remove_absolute(out_dir.path_join("battles.old.log"))
		DirAccess.rename_absolute(path, out_dir.path_join("battles.old.log"))

func _floor() -> String:
	var ed = tt.get("enemydatabase")
	return "FF%s  %s" % [str(ed.get("current_ff")) if ed != null else "?", str(tt.get("stage"))]

func _write() -> void:
	var path := out_dir.path_join("battlelog.json")
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	var text := JSON.stringify({"t": Time.get_unix_time_from_system(), "floor": _floor(), "events": events, "taken": taken, "dots": dot_dmg, "on": _active(), "eats": true, "procs": procs, "walls": walls, "raises": raises, "boosts": boosts})
	f.store_string(text)
	f.close()
	_script(text)
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		DirAccess.remove_absolute(path)
		DirAccess.rename_absolute(path + ".tmp", path)
func _forced_element(tb, s: int) -> String:
	var al = tb.get("actorlist_ready")
	var a = al.get(s) if al is Dictionary else null
	var p = a.get("passives") if a is Dictionary else null
	return "Water" if p is Array and p.has("Talent Tidus") else ""
func _last_floor() -> bool:
	var ed = tt.get("enemydatabase")
	var el = ed.get("enemylist") if ed != null else null
	var meta = el.get("meta") if el is Dictionary else null
	var total = meta.get("stages") if meta is Dictionary else null
	return total != null and int(tt.get("stage")) >= int(total)
func _add_weaknesses(tb, s: int) -> void:
	if s < 100 or _last_floor():
		return
	var cd = tt.get("characterdatabase")
	var list = cd.get("characterlist") if cd != null else null
	var al = tb.get("actorlist_ready")
	var a = al.get(s) if al is Dictionary else null
	var row = list.get(str(a.get("unit"))) if list is Dictionary and a is Dictionary else null
	if row is Dictionary:
		for e in ["Fire", "Ice", "Thunder", "Water", "Wind", "Earth", "Holy", "Dark", "Poison"]:
			if str(row.get(e)).to_lower() == "w" and not group.wk.has(e):
				group.wk.append(e)
func _script(text: String) -> void:
	var path := out_dir.path_join("battlelog.js")
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string("ACT_FILE(\"battlelog.json\"," + text + ")")
	f.close()
	if DirAccess.rename_absolute(path + ".tmp", path) != OK:
		DirAccess.remove_absolute(path)
		DirAccess.rename_absolute(path + ".tmp", path)
