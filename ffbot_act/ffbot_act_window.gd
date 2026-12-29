extends Window
## FFBot ACT: the damage meter in a window opened by the game itself, like the solo chat: no OBS and no web browser needed.
## Opens by itself in solo mode. F9 shows or hides it, in every mode. Right click: always in front, or only in front of the game.
## Click on "DPS": damage per second, or damage done.
## It follows theme.css and custom.css, and remembers its place in live/window.cfg.
## READ ONLY: it never changes the game, the fights or the save files, and it sends nothing over the network.
const TANK := ["Amarant","Auron","Auron Young","Babus","Balthier","Barbariccia","Barret","Basch","Cait Sith","Chocobo Black","Cid 4","Cid Randell","Cyan","Dangerniel","Domino","Esquie","Exdeath","Firion","Galuf","Ghido","Gladio","Guy","Ingus","Ozma","Quina","Raijin","Rude","Sabin","Shadow","Snow","Squall","Squall Space","Steiner","Thancred","Umaro","Wol","Zack"] # these are filled by build.mjs from the web page, so both always agree
const HEAL := ["Aeris","Bartz","Chocobo","Eiko","Garnet","Hope","Minwu","Ovelia","Porom","Pupu","Rinoa","Rosa","Shana","Solanin"]
const MARK := {"Burn":["#ff8a5c","M8 1c1 3 4.500 4.600 4.500 8.600a4.500 4.500 0 0 1-9 0c0-1.800.8-2.800 1.700-3.700.2 1.100.7 1.700 1.400 1.800C6.300 5.200 6.800 3 8 1z"],"Poison":["#b6e05a","M8 1.500c2 3.500 4.500 6 4.500 8.700a4.500 4.500 0 0 1-9 0C3.500 7.500 6 5 8 1.500z"],"Freeze":["#8fd8ff","M7 1h2v4l3-2 1 1.700L10 6.500V8l3.500 2-1 1.700L9 9.800V15H7V9.800l-3.500 1.900-1-1.700L6 8V6.500L3 4.700 4 3l3 2z"],"paralysis":["#ffe066","M9.500 1l-6 8h4l-1 6 6-8h-4z"],"petrify":["#d9c3a0","M5 2h6l4 6-4 6H5L1 8z"],"sleep":["#b9b4ff","M4 3h8v2l-5 6h5v2H4v-2l5-6H4z"],"haste":["#ff9fc4","M2 3l5 5-5 5zM8 3l5 5-5 5z"],"stop":["#e8ecf2","M3 3h4v10H3zM9 3h4v10H9z"],"oil":["#d0a45c","M8 1.500c2 3.500 4.500 6 4.500 8.700a4.500 4.500 0 0 1-9 0C3.500 7.500 6 5 8 1.500z"]} # status: [color, drawing]
const SUP := {"Unsung Hero":9,"Twisted Hero":10,"Sacrifice":15,"Affinity":"+8% HP","Mist Sanctum":"","Supportive":"","Synergist":"","Rescue":null,"Comeback":null} # support talents
const GAIN := {"spe":["SPD","accent",false],"atk":["ATK","p",true],"mag":["MAG","m",true],"spi":["SPI","dot",true],"crt":["CRIT","text",false],"bch":["BURST","text",false],"ech":["ECHO","text",false],"add":["ADD","text",false],"cap":["CAP","text",false],"dot":["DOT","text",false],"ove":["OVD","text",false],"def":["DEF","text",true],"maxhp":["HP","text",true],"eva":["EVA","text",false],"acc":["ACC","text",false],"agr":["AGGRO","text",false]} # stat: [name, color, in percent]
const FROM := {"OWN":{"Energetic":{"atk":5},"Essence":{"mag":5},"Guidance":{"spi":5},"Ancient Lineage":{"spe":5},"Honour":{"atk":10},"Mystic":{"mag":10},"Momentum":{"spe":4},"Time Limit":{"spe":4},"Rage":{"spe":3},"Transform":{"atk":30,"mag":30,"spi":30},"Angel Wing":{"atk":25},"Duel Mastery":{"atk":5},"Death Sentence":{"atk":15},"Relentless":{"atk":7},"Magic Tune":{"mag":7},"Planet Song":{"spi":7},"Astral Hit":{"mag":16},"Battery":{"spi":10}},"TURN":["Duel Mastery","Death Sentence","Relentless","Magic Tune","Planet Song","Astral Hit","Battery"],"HEALED":["Energetic","Essence","Guidance","Ancient Lineage"],"GIVE":{"Unsung Hero":{"atk":9,"mag":9},"Twisted Hero":{"spi":10},"Guardian Mog":{"mag":7},"Planet Voice":{"spi":10},"Primal Roar":{"atk":5,"mag":5},"Alexandria Gleam":{"atk":15},"Talent Tifa":{"atk":10}},"KITGIVE":{"Esquie":{"Light Holder":{"atk":30,"mag":30}},"Pupu":{"Giv Elixir":{"atk":5,"mag":5,"spi":5},"Elixir Thanks":{"atk":10,"mag":10,"spi":10}},"Shana":{"Cheer":{"atk":10},"Concentrate":{"mag":10},"Wind's Blessing":{"spi":10}},"Solanin":{"Tailwind":{"spe":5}},"Metuba":{"SOTN":{"atk":30,"mag":30}},"Ashe":{"Maelstrom's Bolt":{"atk":30,"mag":30}},"Ramza":{"Shout":{"spe":5}},"Bartz":{"Wind's Blessing":{"spi":10}},"Eiko":{"Concentrate":{"mag":10}},"Garnet":{"Cheer":{"atk":10},"Cheer ":{"atk":15,"mag":15,"spi":15}},"Cait Sith":{"Lucky Girl":{"atk":10,"mag":10}}},"KITOWN":{"Galuf":{"Focus":{"atk":43}},"Tifa":{"Focus":{"atk":10}},"Palom":{"Bluff":{"mag":30}},"Matoya":{"Charge":{"mag":10}},"Fujin":{"Charge":{"mag":10}},"Thancred":{"Bloodfest":{"atk":20}},"Domino":{"Blasting Zone":{"atk":20}},"Edea":{"Talent Edea":{"atk":15,"mag":15}},"Terra":{"Trance":{"mag":50}},"Vivi":{"Trance":{"mag":50}},"Amarant":{"Trance":{"atk":50}},"Zidane":{"Trance":{"atk":30}},"Eiko":{"Trance":{"spi":30}},"Garnet":{"Trance":{"mag":30}},"Vincent":{"Chaos":{"mag":50}}}} # effects that raise a stat: the same lists as the web page
const W := 320.0
const HEAD := 64.0
const ROW := 39.0
const HOLD := 5.0 # seconds before the run totals replace a finished fight
const TYPES := {"p": Color("ff9f43"), "m": Color("9c8cff"), "dot": Color("3ddc84")}
var look := {"bg": Color("141922"), "text": Color("f2f5fa"), "accent": Color("5cc8ff"), "dps": Color("d9484f"), "tank": Color("3d7be0"), "heal": Color("2fa36b")}
var dir := ""
var view = Control.new()
var font := SystemFont.new()
var fight := {}
var run := {}
var last := {} # the run before this one: stays on screen until the first hit of the new one
var runs := [] # finished runs: ffbot_act_state.gd writes them in live/runs.js, for the page runs.html
var team := {} # name: {unit, ko}
var last_id := 0
var was := {"dots": {}, "taken": {}, "procs": null, "hp": {}}
var gains := []
var heals := []
var active := []
var badge := {}
var hot := {}
var said := {}
var pictures := {}
var wanted = null # null: not decided yet, then true or false (F9, or the close button)
var on_top := true
var total := false # damage done instead of damage per second
var owned := false # attached to the game window
var place := []
var key_down := false
var fitted := 0
var base := {} # name: stats at the start of the floor
var base_at := -INF
var stats := {}
var seen := {}
var origins := {} # floor: "effect|giver" -> {name, by, k: stats, n: players}
var fresh := {} # the last bonus seen
var turns := {}
var turn := "" # who is playing. "": two turns since the last look, nobody knows

func _init() -> void:
	visible = false
	set("force_native", true) # a real window beside the game, without touching the game's own window settings

func _ready() -> void:
	title = "FFBot ACT"
	font.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "sans-serif"])
	font.font_weight = 700
	font.font_stretch = 85
	content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS # drag a corner: everything grows with the window
	content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT) # the whole window takes the clicks
	view.draw.connect(_paint)
	view.gui_input.connect(_clicked)
	close_requested.connect(func(): wanted = false; hide())
	_load_look()

func _process(_delta: float) -> void:
	var down := Input.is_key_pressed(KEY_F9)
	if down and not key_down:
		wanted = not visible or mode == MODE_MINIMIZED
		_show_or_hide()
	key_down = down

func _tally() -> Dictionary:
	return {"dmg": {}, "heal": {}, "taken": {}, "types": {}, "sup": {}, "floors": {}, "best": {}, "ko": {}}

func _add(to: Dictionary, who: String, n: float) -> void:
	to[who] = to.get(who, 0.0) + n

func _hit(who: String, d: float, types: Dictionary) -> void:
	if not fight.on:
		return
	var stage := int(fight.key.get_slice(" ", 1))
	for t in [fight, run]:
		_add(t.dmg, who, d)
		if not t.floors.has(stage):
			t.floors[stage] = {}
		_add(t.floors[stage], who, d)
		if not t.types.has(who):
			t.types[who] = {}
		for k in types:
			_add(t.types[who], k, types[k])

# What was added to a running total of ffbot_act_log.gd since the last look
func _news(name: String, now_: Dictionary) -> Dictionary:
	var out := {}
	for n in now_:
		var d: float = now_[n] - was[name].get(n, 0)
		if d != 0:
			out[n] = d if d > 0 else now_[n]
	was[name] = now_.duplicate()
	return out

## s: the fight state of ffbot_act_state.gd, twice a second. acts: the node of ffbot_act_log.gd
func feed(s: Dictionary, acts, now: float) -> void:
	if acts == null or acts.get("tt") == null or not is_instance_valid(acts.tt):
		return
	_stats(s, now)
	var key := " ".join(acts._floor().split(" ", false))
	if fight.is_empty() or fight.key != key or (fight.wipe and s.battle_ongoing and not s.game_over_active):
		if run.get("of", "") != key.get_slice(" ", 0) or key.ends_with(" 1"):
			if not run.is_empty() and not run.dmg.is_empty():
				_over(fight.wipe or s.game_over_active, now)
				_write_down()
				last = run
			run = _tally()
			run.merge({"of": key.get_slice(" ", 0), "units": {}, "ng": 0, "t0": now, "end": now, "over": "", "written": false})
		else:
			run.over = "" # the same run goes on
		fight = _tally()
		fight.merge({"key": key, "stages": s.stages, "first": -1.0, "end": -1.0, "wipe": false, "hits": 0, "on": false})
		gains = []
		heals = []
		hot = {}
		was.hp = {}
	if s.battle_ongoing:
		fight.on = true
	if s.battle_ongoing and fight.end < 0:
		run.ng = s.cycle - 1
		if s.stages > 0:
			fight.stages = s.stages
	for i in range(1, 12):
		var id := str(i)
		if s.actors.has(id) and was.hp.has(id) and s.hp[id] > was.hp[id]:
			gains.append({"d": s.hp[id] - was.hp[id], "at": now, "n": s.actors[id].name})
	was.hp = s.hp
	var lost := _news("taken", acts.taken)
	for n in lost:
		_add(fight.taken, n, lost[n])
		_add(run.taken, n, lost[n])
	var burnt := _news("dots", acts.dot_dmg)
	for n in burnt:
		_hit(n if n != "" else "Dots", burnt[n], {"dot": burnt[n]}) # the game does not always tell who a dot comes from: a line of its own, as on the web page
	active = acts._active()
	_supports(acts.procs, now)
	for e in acts.events:
		if e.id <= last_id:
			continue
		last_id = e.id
		if e.foe or not fight.on: # not begun yet: a late hit of the run before
			continue
		if fight.first < 0:
			fight.first = now
			if run.dmg.is_empty() and run.heal.is_empty():
				run.t0 = now
		if e.kind == "heal":
			heals.append({"e": e, "at": now, "to": [fight, run]})
			continue
		var best: bool = fight.hits >= 5 and e.total > fight.best.get("total", 0.0)
		var rank := 3 if e.ko > 0 else 2 if e.lb else 1 if best else 0
		if rank > 0 and (hot.is_empty() or now - hot.at > 1.2 or rank >= hot.rank):
			hot = {"e": e, "rank": rank, "at": now, "best": best and not e.get("eat", false)}
		_hit(e.who, e.total, e.types)
		fight.hits += 1
		if e.ko > 0:
			_add(run.ko, e.who, e.ko)
		for t in [fight, run]:
			if not e.get("eat", false) and e.total > t.best.get("total", 0.0):
				t.best = e
	_settle(now)
	if fight.end < 0 and fight.first >= 0 and not s.battle_ongoing:
		fight.end = now
		fight.wipe = s.game_over_active
		if fight.wipe or _last_floor():
			_over(fight.wipe, now)
	if run.over != "" and now - fight.end > HOLD:
		_write_down()
	team = {}
	for i in range(1, mini(11, s.playeramount if s.playeramount > 0 else 11) + 1):
		var a = s.actors.get(str(i))
		if a != null and str(a.get("name", "")) != "":
			team[a.name] = {"unit": str(a.get("unit", "")), "ko": a.get("maxhp", 0) > 0 and s.hp[str(i)] <= 0}
			run.units[a.name] = team[a.name].unit
	if wanted == null and fight.first >= 0:
		var g = get_node_or_null("/root/Global")
		wanted = g != null and g.get("single_player_mode") == true
		_show_or_hide()
	if visible and mode != MODE_MINIMIZED:
		_fit()
		_remember()
		view.queue_redraw()

# Bonuses: what each stat won since the start of the floor
func _stats(s: Dictionary, now: float) -> void:
	var on: bool = s.battle_ongoing
	var moved: bool = not seen.is_empty() and seen.stage != s.stage
	if moved or (on and not seen.is_empty() and not seen.on): # opened during a fight: nothing before the next floor
		base = {}
		base_at = now if on else -INF
	if moved:
		turn = ""
	var same: bool = on and not moved and not seen.is_empty() and seen.on
	if not same:
		origins = {}
		fresh = {}
	seen = {"on": on, "stage": s.stage}
	var before := stats
	var played := turns
	turns = s.turns
	if not on:
		return
	stats = {}
	for i in range(1, 12):
		var a = s.actors.get(str(i))
		if a == null or str(a.get("name", "")) == "":
			continue
		var v: Dictionary = a.get("sub", {}).duplicate()
		v.merge(a, true)
		stats[a.name] = v
		if now - base_at > 1.5: # the lowest value of the first moments: nobody won anything yet
			continue
		var b: Dictionary = base.get(a.name, {})
		for k in GAIN:
			if v.has(k):
				b[k] = minf(b.get(k, INF), v[k])
		base[a.name] = b

	if same:
		var acting := []
		for i in range(1, 12):
			var id := str(i)
			if before.has(s.actors.get(id, {}).get("name", "")) and played.has(id) and turns.get(id, 0) > played[id]:
				acting.append(s.actors[id].name)
		if not acting.is_empty():
			turn = acting[0] if acting.size() == 1 else ""
		_origins(before, now)

# Several hits between two looks: the same effect counts up to 3 times. Speed stops at 80
func _fits(k: String, d: float, e: float, value: float) -> bool:
	for j in [1, 2, 3]:
		if absf(d - (e * j if k == "spe" else 100.0 * (pow(1.0 + e / 100.0, j) - 1.0))) < 0.04:
			return true
	return k == "spe" and value == 80 and d < e

# The game does not tell where a bonus comes from: its size is compared with the effects this player has, and those the one who plays gives.
# Two possible origins: none is shown
func _origins(before: Dictionary, now: float) -> void:
	var tick := {}
	var giver = stats.get(turn)
	var jill: bool = stats.values().any(func(a): return a.get("passives", []).has("Talent Jill"))
	for n in stats:
		if not before.has(n):
			continue
		var a: Dictionary = stats[n]
		var has: Array = a.get("passives", [])
		var may := [] # [effect, what it gives, giver]
		for p in FROM.OWN:
			if (has.has(p) or (p == "Energetic" and jill)) and (turn == n or not FROM.TURN.has(p)):
				may.append([p, FROM.OWN[p], turn if FROM.HEALED.has(p) else n])
		if turn == n:
			var kit := _kit(FROM.KITOWN, a)
			for p in kit:
				may.append([p, kit[p], n])
		if giver != null:
			for p in FROM.GIVE:
				if giver.get("passives", []).has(p):
					may.append([p, FROM.GIVE[p], turn])
			var kit := _kit(FROM.KITGIVE, giver)
			for p in kit:
				may.append([p, kit[p], turn])
		for k in ["spe", "atk", "mag", "spi"]:
			var old: float = before[n].get(k, 0)
			var d: float = a.get(k, 0) - old if k == "spe" else 100.0 * (a.get(k, 0) / old - 1.0) if old > 0 else 0.0
			if d <= 0.01:
				continue
			var hit := {}
			for m in may:
				if m[1].has(k) and _fits(k, d, m[1][k], a[k]):
					hit[m[0].strip_edges() + "|" + m[2]] = [m[0].strip_edges(), m[2]]
			if hit.size() != 1:
				continue
			var id: String = hit.keys()[0]
			if not tick.has(id):
				tick[id] = {"name": hit[id][0], "by": hit[id][1], "k": {}, "who": []}
			tick[id].k[k] = maxf(tick[id].k.get(k, 0.0), d)
			if not tick[id].who.has(n):
				tick[id].who.append(n)
	var best := {}
	for id in tick:
		var e: Dictionary = tick[id]
		if not origins.has(id):
			origins[id] = {"name": e.name, "n": 0}
		origins[id].n += e.who.size()
		if best.is_empty() or e.who.size() > best.who.size():
			best = e
	if not best.is_empty():
		fresh = best.merged({"at": now})

func _kit(list: Dictionary, a: Dictionary) -> Dictionary:
	var unit := str(a.get("unit", ""))
	return list.get(unit, list.get(unit.left(unit.rfind(" ")) if unit.contains(" ") else unit, {}))

# [bright, plain]: the bonus that just came, or the effects of the floor, the most common first, as many as fit
func origin_note(floor_view: bool) -> Array:
	if floor_view:
		var all := origins.values()
		all.sort_custom(func(a, b): return a.n > b.n)
		var names := []
		for f in all:
			if not names.has(f.name):
				if _wide(" · ".join(names + [f.name]), 15) > W - 24:
					break
				names.append(f.name)
		return [" · ".join(names), ""]
	var words := []
	var values := {}
	for k in fresh.k:
		words.append(GAIN[k][0])
		values[roundi(fresh.k[k])] = GAIN[k][2]
	var v := "/".join(words)
	if values.size() == 1:
		v += " +%d%s" % [values.keys()[0], "%" if values.values()[0] else ""]
	var alone: bool = fresh.who.size() == 1 and fresh.who[0] == fresh.by
	return ["Party" if fresh.who.size() > 2 else ", ".join(fresh.who), " %s %s" % [fresh.name, v] + ("" if alone or fresh.by == "" else " by " + fresh.by)]

# Six at most, those useful to this player first: the ATK of a mage and the MAG of a fighter come last
func bonus(n: String) -> Array:
	var b = base.get(n)
	var v = stats.get(n)
	if b == null or v == null:
		return []
	var hits: Dictionary = run.types.get(n, {})
	var p: bool = hits.get("p", 0.0) > 0
	var m: bool = hits.get("m", 0.0) > 0
	var h: bool = run.heal.get(n, 0.0) > 0
	var late := {"atk": not p and (m or h), "mag": p and not m, "spi": not h and (p or m)}
	var first := []
	var after := []
	for k in GAIN:
		if not (b.has(k) and v.has(k)) or (GAIN[k][2] and b[k] <= 0):
			continue
		var d := roundi(100.0 * (v[k] / b[k] - 1) if GAIN[k][2] else v[k] - b[k])
		if d > 0:
			(after if late.get(k, false) else first).append([k, d])
	return (first + after).slice(0, 6)

func _last_floor() -> bool:
	return fight.stages > 0 and int(fight.key.get_slice(" ", 1)) >= fight.stages

func _over(wipe: bool, now: float) -> void:
	if run.over == "":
		run.over = "WIPE" if wipe else "CLEARED" if _last_floor() else "ENDED"
		run.end = fight.end if fight.end >= 0 else now
		run.floor = int(fight.key.get_slice(" ", 1))
		run.stages = fight.stages

# One finished run for the web page runs.html
func _write_down() -> void:
	if run.written or run.dmg.is_empty():
		return
	run.written = true
	var rows := _rank(run, true).map(func(r):
		var types := {}
		for k in r.types:
			types[k] = roundi(r.types[k])
		return {"n": r.n, "unit": r.unit, "part": snappedf(r.part, 0.0001), "dmg": roundi(r.dmg), "heal": roundi(r.heal), "taken": roundi(r.taken), "ko": roundi(run.ko.get(r.n, 0)), "types": types})
	var best = null if run.best.is_empty() else {"who": run.best.who, "skill": run.best.skill, "total": roundi(run.best.total)}
	runs.append("RUN(%s)" % JSON.stringify({"at": Time.get_datetime_string_from_system(false, true).left(16), "ff": run.of, "ng": run.ng, "floor": run.floor, "stages": run.stages,
		"over": run.over, "min": maxi(1, roundi((run.end - run.t0) / 60)), "best": best, "rows": rows}))

# A heal only counts for the HP really given back
func _settle(now: float) -> void:
	gains = gains.filter(func(g): return g.d > 0 and now - g.at < 5)
	while not heals.is_empty() and now - heals[0].at >= 1:
		var h = heals.pop_front()
		var left: float = h.e.total
		var most: float = left / maxi(1, h.e.targets)
		var by := {}
		for g in gains:
			var x := minf(minf(g.d, most - by.get(g.n, 0.0)), left)
			if x > 0:
				g.d -= x
				left -= x
				_add(by, g.n, x)
		if left < h.e.total:
			for t in h.to:
				_add(t.heal, h.e.who, h.e.total - left)

func _supports(procs: Dictionary, now: float) -> void:
	for n in procs if was.procs != null else {}:
		for k in procs[n]:
			var d: int = procs[n][k] - was.procs.get(n, {}).get(k, 0)
			if d <= 0 or SUP.get(k) == null:
				continue
			_add(fight.sup, n + k, d)
			var v = SUP[k]
			badge[n] = {"at": now, "text": k + (" +%d%%" % roundi(100 * (pow(1 + v / 100.0, fight.sup[n + k]) - 1)) if not v is String else " " + v if v != "" else "")}
	was.procs = procs.duplicate(true)

func seconds(now: float) -> float:
	return maxf(1.0, (fight.end if fight.end >= 0 else now) - fight.first) if fight.first >= 0 else 0.0

# Between two fights: the whole run, as the average share of each player per floor. Before the first hit of a run: the run before
func whole_run() -> Dictionary:
	return last if run.dmg.is_empty() else run

func between(now: float) -> bool:
	return not whole_run().is_empty() and (fight.first < 0 or (fight.end >= 0 and now - fight.end > HOLD))

func ranking(now: float) -> Array:
	var whole := between(now)
	return _rank(whole_run() if whole else fight, whole).slice(0, 12)

func _rank(t: Dictionary, whole: bool) -> Array:
	var units: Dictionary = t.units if whole else run.units
	var sum := 0.0
	for n in t.dmg:
		sum += t.dmg[n]
	var out := []
	for n in (t.dmg.keys() + t.heal.keys() if whole else team.keys() + t.dmg.keys()):
		if out.any(func(r): return r.n == n):
			continue
		out.append({"n": n, "dmg": t.dmg.get(n, 0.0), "heal": t.heal.get(n, 0.0), "taken": t.taken.get(n, 0.0), "types": t.types.get(n, {}),
			"unit": units.get(n, ""), "ko": not whole and fight.end < 0 and team.get(n, {}).get("ko", false), "part": _share(t, n) if whole else t.dmg.get(n, 0.0) / maxf(1.0, sum)})
	out.sort_custom(func(a, b): return a.part > b.part if a.part != b.part else a.heal > b.heal if a.heal != b.heal else a.n < b.n)
	return out

func _share(t: Dictionary, n: String) -> float:
	var s := 0.0
	var mine := []
	for f in t.floors:
		if t.floors[f].has(n):
			var all := 0.0
			for x in t.floors[f].values():
				all += x
			s += t.floors[f][n] / maxf(1.0, all)
			mine.append(f)
	if mine.is_empty():
		return 0.0
	var seen: int = t.floors.keys().filter(func(f): return f >= mine.min() and f <= mine.max()).size()
	return s / maxi(seen, mini(5, t.floors.size()))

func marks(n: String) -> Array:
	var o := {}
	for a in active:
		if a.who == n and MARK.has(a.k):
			o[a.k] = o.get(a.k, 0.0) + a.v if a.k[0] != a.k[0].to_lower() else maxf(o.get(a.k, 0.0), a.v)
	return MARK.keys().filter(func(k): return o.has(k)).slice(0, 3).map(func(k): return [k, o[k]])

func _paint() -> void:
	if fight.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var secs := maxf(1.0, seconds(now))
	var whole := between(now)
	var per := 1.0 if whole or total else secs
	var rows := ranking(now)
	var sum := 0.0
	var top_heal := 1.0
	var top_taken := 1.0
	for r in rows:
		sum += r.dmg
		top_heal = maxf(top_heal, r.heal)
		top_taken = maxf(top_taken, r.taken)
	var dim := Color(look.text, 0.7)
	var boosts: bool = not whole and fight.end < 0 and int(seconds(now)) % 15 >= 10 and (hot.is_empty() or now - hot.at >= 3) and rows.any(func(r): return not bonus(r.n).is_empty())
	view.draw_rect(Rect2(0, 0, W, HEAD + ROW * 40), look.bg)
	var of := whole_run() if whole else {}
	var over: bool = whole and of.over != ""
	var where: String = of.of + (" run over" if over else " run") if whole else fight.key + ("/%d" % fight.stages if fight.stages > 0 else "")
	_text(where, 12, 27, 19, look.accent)
	if whole:
		_text("floor %d" % of.floor + ("/%d" % of.stages if of.stages > 0 else "") if over else "avg share per floor", 22 + _wide(where, 19), 26, 14, dim)
	elif boosts:
		_text("floor bonuses", 22 + _wide(where, 19), 26, 14, dim)
	else:
		_text("%d:%02d" % [int(seconds(now)) / 60, int(seconds(now)) % 60], 24 + _wide(where, 19), 27, 20, look.text)
	var unit := "DMG" if whole or total else "DPS"
	var all := short(sum / per)
	_text(unit, W - 12 - _wide(unit, 14), 27, 14, dim)
	_text(all, W - 18 - _wide(unit, 14) - _wide(all, 21), 27, 21, look.text)
	_note(now, whole, rows, boosts)
	for i in rows.size():
		var r = rows[i]
		var y := HEAD + i * ROW
		var healer: bool = r.dmg <= 0 and r.heal > 0
		var c: Color = TYPES.dot if r.n == "Dots" and r.unit == "" else look.tank if TANK.has(_base(r.unit, TANK)) else look.heal if healer or HEAL.has(_base(r.unit, HEAL)) else look.dps
		var size_of: float = r.heal / top_heal if healer else r.part / rows[0].part if rows[0].part > 0 else 0.0
		var ink := Color(look.text, 0.55 if r.ko else 1.0)
		view.draw_rect(Rect2(12, y, W - 24, 37), Color(look.text, 0.09))
		view.draw_rect(Rect2(12, y, (W - 24) * size_of, 37), Color(c, 0.13 if r.ko else 0.42))
		if r.dmg > 0: # kinds of damage, under the bar
			var x := 12.0
			view.draw_rect(Rect2(x, y + 33, (W - 24) * size_of, 4), Color("8d867a"))
			for k in TYPES:
				var w: float = (W - 24) * size_of * minf(1.0, r.types.get(k, 0.0) / r.dmg)
				view.draw_rect(Rect2(x, y + 33, w, 4), TYPES[k])
				x += w
		view.draw_rect(Rect2(12, y, 4, 37), c)
		var tex = _portrait(r.unit)
		if tex != null:
			view.draw_texture_rect(tex, Rect2(19, y + 1, 32, 32), false, Color(0.6, 0.6, 0.6, 0.6) if r.ko else Color.WHITE)
		var right := W - 19
		var pct := "%d%%" % roundi(r.part * 100) if r.part >= 0.005 else "<1%"
		var sup: bool = badge.has(r.n) and now - badge[r.n].at < 3 and fight.end < 0 and not whole
		var up: Array = bonus(r.n) if boosts and not sup and not r.ko else []
		if not up.is_empty():
			right = _gains(up, right, y)
		elif sup:
			right = _tag(badge[r.n].text, right, y + 7, 15, look.accent)
		elif r.dmg > 0:
			var big := pct if whole else short(r.dmg / per)
			var small := short(r.dmg) if whole else pct
			_text(small, right - _wide(small, 15), y + 25, 15, Color(ink, ink.a * 0.8))
			right -= (56 if whole else 40) + _wide(big, 21)
			_text(big, right, y + 26, 21, ink)
		else:
			var v := "+" + short(r.heal / per) if healer else "–"
			right -= _wide(v, 21)
			_text(v, right, y + 26, 21, look.heal.lightened(0.5) if healer else dim)
		if r.ko:
			right -= 36
			view.draw_rect(Rect2(right, y + 7, 29, 21), Color("c62828"))
			_text("KO", right + 5, y + 23, 15, Color.WHITE)
		elif not sup and up.is_empty() and not whole and r.taken > 0 and r.taken == top_taken:
			var v := "−" + short(r.taken)
			right -= 7 + _wide(v, 16)
			_text(v, right, y + 25, 16, look.dps.lightened(0.55))
		if not (whole or sup or r.ko or not up.is_empty() or fight.end >= 0):
			right = _icons(marks(r.n), right, y + 7)
		var n: String = r.n
		while n.length() > 1 and _wide(n, 19) > right - 62:
			n = n.left(-1)
		_text(n, 56, y + 25, 19, ink)

# Second line: the last big hit, the best one once the fight is over, else the kinds of damage of the party
func _note(now: float, whole: bool, rows: Array, boosts: bool) -> void:
	var x := 12.0
	if not said.is_empty() and now - said.at < 4:
		_text(said.text, x, 52, 15, look.text)
		return
	var of := whole_run() if whole else {}
	var best: Dictionary = of.best if whole else fight.best
	if whole or fight.end >= 0:
		var head: String = (of.over + " · " if of.over in ["WIPE", "CLEARED"] else "") + "Best hit " if whole else ("WIPE" if fight.wipe else "CLEAR") + " · "
		if not best.is_empty():
			_text(head, x, 52, 15, Color(look.text, 0.7))
			_text("%s %s %s" % [best.who, best.skill, short(best.total)], x + _wide(head, 15), 52, 15, look.accent)
	elif not hot.is_empty() and now - hot.at < 3:
		var e = hot.e
		_text(e.who, x, 52, 15, look.accent)
		x += _wide(e.who + " ", 15)
		var t := "%s %s" % [e.skill, short(e.total)]
		_text(t, x, 52, 15, look.text)
		x += _wide(t, 15) + 8
		var kind := "MAG" if e.types.get("m", 0.0) > e.total / 2 else "PHYS" if e.types.get("p", 0.0) > e.total / 2 else ""
		for tag in [[kind, TYPES.m if kind == "MAG" else TYPES.p], ["LB" if e.lb else "", look.accent], ["" if e.ko < 1 else "KO" if e.ko == 1 else "KO x%d" % e.ko, look.dps], ["BEST HIT" if hot.best and e.ko < 1 and not e.lb else "", look.accent]]:
			if tag[0] != "" and x + _wide(tag[0], 13) < W - 24:
				x += _wide(tag[0], 13) + 12
				_tag(tag[0], x, 38, 13, tag[1])
				x += 6
	elif not origins.is_empty() if boosts else not fresh.is_empty() and now - fresh.at < 3:
		var w := origin_note(boosts)
		_text(w[0], x, 52, 15, look.accent)
		var t: String = w[1]
		while t != "" and _wide(w[0] + t, 15) > W - 24:
			t = t.left(-1)
		_text(t, x + _wide(w[0], 15), 52, 15, look.text)
	else:
		var all := {}
		var sum := 0.0
		for r in rows:
			sum += r.dmg
			for k in r.types:
				_add(all, k, r.types[k])
		for k in TYPES if sum > 0 else {}:
			view.draw_rect(Rect2(x, 41, 11, 11), TYPES[k])
			var t := "%s %d%%" % [{"p": "PHYS", "m": "MAG", "dot": "DOT"}[k], roundi(100 * all.get(k, 0.0) / sum)]
			_text(t, x + 16, 52, 15, Color(look.text, 0.7))
			x += 30 + _wide(t, 15)

# A word in a frame that ends at x. Returns where it starts
func _tag(t: String, x: float, y: float, px: int, c: Color) -> float:
	var w := _wide(t, px) + 12
	view.draw_rect(Rect2(x - w, y, w, px + 7), c)
	view.draw_rect(Rect2(x - w + 1, y + 1, w - 2, px + 5), Color("0e0c10"))
	_text(t, x - w + 6, y + px + 1, px, Color.WHITE)
	return x - w

# Two lines, columns from the right edge. Returns where they start
func _gains(up: Array, right: float, y: float) -> float:
	var words := up.map(func(u): return "%s +%d%s" % [GAIN[u[0]][0], u[1], "%" if GAIN[u[0]][2] else ""])
	for i in range((up.size() - 1) / 2 * 2, -1, -2):
		var pair := range(i, mini(i + 2, up.size()))
		right -= pair.map(func(j): return _wide(words[j], 14)).max()
		for j in pair:
			var c: String = GAIN[up[j][0]][1]
			_text(words[j], right, y + (15 if j == i else 30), 14, look[c] if look.has(c) else TYPES[c])
		right -= 8
	return right

func _icons(on: Array, right: float, y: float) -> float:
	for i in range(on.size() - 1, -1, -1):
		var k: String = on[i][0]
		var c := Color(MARK[k][0])
		var counted := k[0] != k[0].to_lower() # Burn, Poison, Freeze: damage per turn. The others: time left
		var t := short(on[i][1]) if counted and on.size() < 2 else ""
		var w := 22 + (_wide(t, 14) + 4 if t != "" else 0.0)
		right -= w + 4
		view.draw_rect(Rect2(right, y, w, 22), Color(0.03, 0.02, 0.03, 0.72))
		var tex = _drawing(k)
		if tex != null:
			view.draw_texture_rect(tex, Rect2(right + 3, y + 3, 16, 16), false, Color.WHITE)
		if t != "":
			_text(t, right + 21, y + 16, 14, c)
		if not counted:
			view.draw_rect(Rect2(right, y + 20, w * on[i][1], 2), c)
	return right

func _text(t: String, x: float, y: float, px: int, c: Color) -> void:
	view.draw_string(font, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

func _wide(t: String, px: int) -> float:
	return font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

static func short(v: float) -> String:
	v = absf(v)
	for u in [[1e12, "T"], [1e9, "B"], [1e6, "M"], [1e3, "K"]]:
		if v >= u[0]:
			var x: float = v / u[0]
			return ("%.2f" if x < 10 else "%.1f" if x < 100 else "%.0f") % x + u[1]
	return str(roundi(v))

# "Bartz Mage" uses the entry of "Bartz" when it has none of its own
func _base(unit: String, list: Array) -> String:
	return unit if list.has(unit) else unit.left(unit.rfind(" ")) if unit.contains(" ") else unit

func _drawing(k: String):
	if not pictures.has("*" + k):
		var img := Image.new()
		var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"16\" height=\"16\" viewBox=\"0 0 16 16\"><path fill=\"%s\" d=\"%s\"/></svg>" % MARK[k]
		pictures["*" + k] = ImageTexture.create_from_image(img) if img.load_svg_from_string(svg, 4.0) == OK else null
	return pictures["*" + k]

func _portrait(unit: String):
	if not pictures.has(unit):
		var slug := RegEx.create_from_string("[^a-z0-9]+").sub(unit.to_lower(), "-", true).trim_prefix("-").trim_suffix("-")
		var f := dir.path_join("ffbot-heroes/%s.webp" % slug)
		if not FileAccess.file_exists(f) and slug.contains("-"):
			f = dir.path_join("ffbot-heroes/%s.webp" % slug.left(slug.rfind("-")))
		var img = Image.load_from_file(f) if slug != "" and FileAccess.file_exists(f) else null
		pictures[unit] = ImageTexture.create_from_image(img) if img != null else null
	return pictures[unit]

func _load_look() -> void:
	var re := RegEx.create_from_string("--(bg|text|accent|dps|tank|heal):\\s*(#[0-9a-fA-F]{6}|rgba?\\([^)]*\\))")
	for f in ["theme.css", "custom.css"]:
		var css := RegEx.create_from_string("(?s)/\\*.*?\\*/").sub(FileAccess.get_file_as_string(dir.path_join(f)), "", true)
		for m in re.search_all(css):
			var v := m.get_string(2)
			if v.begins_with("#"):
				look[m.get_string(1)] = Color(v)
			else:
				var n := v.get_slice("(", 1).split_floats(",")
				if n.size() >= 3:
					look[m.get_string(1)] = Color(n[0] / 255, n[1] / 255, n[2] / 255)

func _clicked(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.position.y < 34 and event.position.x > W * 0.6:
		total = not total
		said = {"at": Time.get_ticks_msec() / 1000.0, "text": "Damage done" if total else "Damage per second"}
		view.queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		on_top = not on_top
		if owned: # no longer attached: Windows lists a window in the taskbar only when it opens, so it opens again at the same place
			_remember()
			hide.call_deferred()
			_show_or_hide.call_deferred()
		else:
			_front()
		said = {"at": Time.get_ticks_msec() / 1000.0, "text": "Always in front" if on_top else "In front of the game only"}
		view.queue_redraw()

# Always in front, or attached to the game: Windows keeps a window above another one only when it is owned by it, and the engine
# does that for "exclusive" windows alone. Asked to the display server and not to the node, so the game keeps its mouse and keyboard.
func _front() -> void:
	set("minimize_disabled", not on_top) # an attached window has no place in the taskbar: it follows the game
	always_on_top = on_top
	if not on_top and not owned and not is_embedded():
		DisplayServer.window_set_transient(get_window_id(), DisplayServer.MAIN_WINDOW_ID)
		DisplayServer.window_set_exclusive(get_window_id(), true)
		owned = true

func _show_or_hide() -> void:
	if not wanted:
		hide()
		return
	if place.is_empty():
		var cfg := ConfigFile.new()
		if cfg.load(dir.path_join("live/window.cfg")) == OK:
			on_top = cfg.get_value("window", "on_top", true) == true
			total = cfg.get_value("window", "total", false) == true
			var p = cfg.get_value("window", "place", Rect2i())
			if p is Rect2i and p.size.x >= 200 and _on_screen(p):
				place = [p.position, p.size.x]
	always_on_top = on_top
	_fit()
	initial_position = Window.WINDOW_INITIAL_POSITION_ABSOLUTE
	position = place[0] if not place.is_empty() else _beside_game()
	# An ordinary window, so it is in the taskbar and in Alt+Tab. It takes the keyboard when it opens: give it back to the game or its chat
	var typing := Array(DisplayServer.get_window_list()).filter(func(id): return DisplayServer.window_is_focused(id))
	mode = MODE_WINDOWED
	if not visible: # a new window each time
		owned = false
		show()
	_front()
	if not typing.is_empty() and typing[0] != get_window_id():
		DisplayServer.window_move_to_foreground(typing[0])
	place = [position, size.x, on_top, total]

func _on_screen(p: Rect2i) -> bool:
	for i in DisplayServer.get_screen_count():
		if DisplayServer.screen_get_usable_rect(i).encloses(Rect2i(p.position + Vector2i(20, 0), Vector2i(100, 40))):
			return true
	return false

# Right of the game, else left, else over its top right corner. Never on another window of the game, such as the chat
func _beside_game() -> Vector2i:
	var main := DisplayServer.MAIN_WINDOW_ID
	var at := DisplayServer.window_get_position_with_decorations(main)
	var right := at.x + DisplayServer.window_get_size_with_decorations(main).x
	var left := at.x
	var screen := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen(main))
	for id in DisplayServer.get_window_list():
		if id != main and id != get_window_id():
			var x := DisplayServer.window_get_position_with_decorations(id).x
			var end := x + DisplayServer.window_get_size_with_decorations(id).x
			if x >= right - 40:
				right = maxi(right, end)
			elif end <= left + 40:
				left = mini(left, x)
	var to := right + 8
	if to + size.x > screen.end.x:
		to = left - size.x - 8 if left - size.x - 8 >= screen.position.x else screen.end.x - size.x - 8
	return Vector2i(to, DisplayServer.window_get_position(main).y)

# Keeps the place chosen by the player for the next time
func _remember() -> void:
	var now := [position, size.x, on_top, total]
	if now == place or mode != MODE_WINDOWED:
		return
	place = now
	var cfg := ConfigFile.new()
	cfg.set_value("window", "place", Rect2i(position, size))
	cfg.set_value("window", "on_top", on_top)
	cfg.set_value("window", "total", total)
	cfg.save(dir.path_join("live/window.cfg"))

# As tall as the list on screen, at the width chosen by the player
func _fit() -> void:
	var n := maxi(maxi(1, team.size()), 0 if fight.is_empty() else ranking(Time.get_ticks_msec() / 1000.0).size())
	if n == fitted or mode != MODE_WINDOWED:
		return
	var k: float = size.x / W if fitted > 0 else place[1] / W if not place.is_empty() else maxf(1.0, DisplayServer.screen_get_dpi() / 96.0)
	fitted = n
	content_scale_size = Vector2i(int(W), int(HEAD + ROW * n + 6))
	size = Vector2i(roundi(W * k), roundi((HEAD + ROW * n + 6) * k))
