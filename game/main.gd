extends Control
## The whole screen: drawn by hand, with one list of touch areas rebuilt each frame.

const Rules := preload("res://game/rules.gd")
const C := preload("res://game/content.gd")
const Art := preload("res://game/art.gd")
const Save := preload("res://game/save.gd")
const Sound := preload("res://game/sound.gd")
const Road := preload("res://game/road.gd")
const Update := preload("res://game/update.gd")
const FONT := preload("res://game/fredoka.woff2")

const SKY := Color("121629")
const LOW := Color("26264a")
const SOIL := Color("1f2744")
const SOIL_EDGE := Color("33406b")
const SOIL_LIT := Color("444f86")     # In a moonbeam.
const PANEL := Color("2a3259")
const INK := Color("f4efe1")
const DIM := Color("a9b0d0")
const GOLD := Color("ffd27a")
const ROSE := Color("ff8f9a")
const LEAF := Color("8fe3a4")
const DRAG_LIFT := 90.0        # The seed floats above the thumb so you can see it.
const SETTLE := 0.8            # Seconds before a screen that appears by itself takes touches.
const RUN := 0.35              # Seconds a runner takes to the plot where a new plant comes up.
const FLIGHT := 0.45           # Seconds a moth takes from one place to the next.
const DAWN := 2.4              # Seconds in which a new night shows what grew since the last one.

var data := {}
var r := Rules.new()
var screen := "menu"           # menu, news, road, moths, pack, play
var overlay := ""              # "", charms, leave (the menu and the road ask before a garden is replaced), update
var place := ""                # The place on the road being looked at.
var along_at := -1             # The plot of the plant that will come along to that place.
var walk_at := 0.0             # When the moths set out for a new light. 0 if they are already there.
var map_y := 0.0               # How far the map has moved down to show more of the road.
var map_goal := -1.0           # Where it is moving by itself, or -1.
var map_speed := 0.0
var map_was := 0.0
var on_map := false            # Did this touch start on the map? Then it moves with the thumb.
var sound: Node
var updates: Node
var just_updated := false      # Is this the first time this version runs here? The menu says so until you leave it.
var news := []                 # What is new since the player last read about it, and can be tried now. See Road.news.
var news_ahead := false        # Is there more, but further down the road?
var t := 0.0
var top := 0.0
var bottom := 0.0
var board := Rect2()
var plot_size := 0.0
var pot := Rect2()             # Between the garden and the cards. Keeps one seed for later.
var areas: Array = []          # [Rect2, Callable]
var picked := -1
var hover := -1
var finger := Vector2.ZERO
var touching := false
var from_card := false
var moved := false
var armed := -1                # Occupied plot waiting for a second tap.
var charm_aim := -1            # Charm waiting for a second tap. The garden shows what it would do.
var reigning := false          # Is the player choosing two charms at once? One moth allows that.
var charm_also := -1           # Then this is the other one.
var look := 0                  # Night whose moon is tried on the garden, after a tap on it. 0 is none.
var moon_drawn := ""           # Moons rise and set slowly, so this can lag behind the rules.
var moonlight := 0.0           # How far that moon has risen, from 0 to 1.
var carry := -1                # The plot of a plant under the thumb, on its way to another plot. See Rules.can_carry.
var lifted := Vector2.ZERO     # Where the thumb took it.
var chosen := ""               # The kind to plant, from the moth that has every kind. "" before one was tapped.
var asked := ""                # The moth that was just tapped, or "". It says what it does.
var helped_at := -9.0          # When a moth last did that, which one, and the plots it flew to for it.
var helped_by := ""
var helped_on := []
var gathered := false          # With many moths: do they sit where the cards are, for you to turn to one? See _gathering.
var gathered_at := -9.0
var turned_at := -9.0          # When you turned to one of them, and where it sat.
var turned_from := Vector2.ZERO
var wisher := ""               # The moth that waits here for the garden it wishes for, or "".
var new_friend := ""           # The moth whose wish came true in the garden that just ended.
var new_seeds := ""            # And the wild plant that was kept to its end.
var moth_at := ""              # The moth being looked at on their page.
var pops := {}                 # plot -> time planted
var dawn_at := -9.0            # When this night began, straight from the last one.
var dawn_was := []             # The glow of every plot just before that. [] once something was done tonight.
var dawn_gain := 0             # And what the whole garden gained since.
var dawn_runs := []            # What grew by itself: from which plot to which, and its kind. See Rules.runners.
var dawn_gone := []            # The plots where weeds withered.
var dusk_at := -1.0
var dusk_order: Array = []
var dusk_lit := 0
var ready_at := 0.0            # Touches before this were meant for the last screen.
var new_best := false          # Did the garden that just ended beat an earlier one?
var new_light := false         # Did it light a place that was dark?
var shown_glow := 0.0
var stars: Array = []          # In groups that twinkle together: [place, size].
var version_taps := 0
var splits := {}               # See _split.
var said := ["", ""]           # The line beside the pot, and the smaller text under it.
var note_text := ""
var note_until := 0.0

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	data = Save.read()
	sound = Sound.new()
	sound.on = data.sound
	add_child(sound)
	updates = Update.new()
	add_child(updates)
	just_updated = data.version < updates.version and data.played > 0
	data.version = updates.version
	# Whoever never played finds everything new.
	if data.played == 0: data.news = updates.version
	var all := Road.news(data, updates.version)
	news = all.filter(Road.can_go.bind(data))
	news_ahead = news.size() < all.size()
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	stars = range(8).map(func(_i): return range(6).map(func(_k): return [Vector2(dice.randf(), dice.randf() * 0.62), dice.randf_range(1.0, 2.6)]))
	resized.connect(_layout)
	_layout()

## Called by the app shell to decide whether this version is safe to keep.
func is_alive() -> bool:
	return t > 0.0 and size.x > 0

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST: _back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and sound: _store()

func _back() -> void:
	if overlay == "update": return
	if overlay != "": overlay = ""
	elif _gathering(): gathered = false
	elif screen in ["pack", "moths"]: screen = "road"
	elif screen in ["play", "road", "news"]: _to_menu()
	else: get_tree().quit()

func _layout() -> void:
	top = 28.0
	bottom = size.y - 28.0
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var full := DisplayServer.window_get_size()
		# If the safe area reaches past the window, the system bars are already outside it.
		if full.y > 0 and safe.end.y <= full.y:
			var k := size.y / full.y
			top += maxf(0, safe.position.y) * k
			bottom -= maxf(0, full.y - safe.end.y) * k
	var side := minf(size.x - 44.0, (bottom - top) - 576.0)
	plot_size = side / 5.0
	var room_top := top + 192.0
	var room_bottom := bottom - 384.0
	board = Rect2((size.x - side) / 2.0, room_top + maxf(0, (room_bottom - room_top - side) / 2.0), side, side)
	pot = Rect2(size.x - 22 - 128, (board.end.y + bottom - 274) / 2.0 - 50, 128, 100)

func _process(dt: float) -> void:
	t += dt
	var goal := shown_glow if dusk_at >= 0 else float(r.total_on(look) if look > 0 else r.total())
	shown_glow = lerpf(shown_glow, goal, 1.0 - exp(-dt * 10.0))
	if dusk_at >= 0: _run_dusk()
	_move_moon(dt)
	# Smooth while something moves, gentle on the battery otherwise.
	Engine.max_fps = 60 if touching or dusk_at >= 0 or not pops.is_empty() or t < dawn_at + DAWN or (screen == "road" and (t < walk_at + Road.WALK + Road.BLOOM or map_goal >= 0 or map_speed != 0)) else 30
	if screen == "road" and walk_at > 0 and t - dt < walk_at + Road.WALK and not Road.walking(self):
		for i in [2, 5, 8]: sound.note(i, 1.2)
		_buzz(30)
		if not touching and map_speed == 0: map_goal = Road.middle(self, place)
	if screen == "road": Road.move(self, dt)
	for p in pops.keys():
		if t - pops[p] > 0.6: pops.erase(p)
	queue_redraw()

## Tonight's moon, or the one being looked at. Tomorrow's already shows a little.
func _move_moon(dt: float) -> void:
	var kind := r.moon_on(look if look > 0 else r.moon_night())
	var full := 1.0
	if kind == "" and r.phase == "plant":
		kind = r.moon_on(r.night + 1)
		full = 0.35
	if kind != moon_drawn and moonlight > 0: moonlight = move_toward(moonlight, 0.0, dt * 3.0)
	else:
		moon_drawn = kind
		moonlight = move_toward(moonlight, full if kind != "" else 0.0, dt * 1.5)

# --- Playing ---------------------------------------------------------------

## A garden at a place on the road, with a plant from the last one, or a garden of its own.
func _new_run(where := "", along := "") -> void:
	r = Rules.new()
	r.start(randi(), data.level, where, along, Road.company(where, data), {}, Road.prize_at(where, data))
	data.played += 1
	_enter()

func _continue() -> void:
	r = Rules.new()
	if not r.from_dict(data.run):
		data.run = {}
		note("That garden couldn't be opened.")
		return
	_enter()

## A new garden from the menu or the road: a second tap if it would replace one.
func _go_to(where := "") -> void:
	if not data.run.is_empty() and overlay != "leave": overlay = "leave"
	elif where != "" and not Road.behind(data.road).is_empty():
		screen = "pack"
		overlay = ""
		along_at = -1
	else: _new_run(where)

func _pick_place(where: String) -> void:
	place = where
	overlay = ""
	sound.note(4, 0.25, true)

func _pick_traveler(plot: int) -> void:
	along_at = plot
	sound.note(6, 0.4, true)

func _to_moths() -> void:
	screen = "moths"
	moth_at = friend() if friend() != "" else C.MOTHS.keys()[0]
	overlay = ""
	sound.note(4, 0.25, true)

func _look_at_moth(moth: String) -> void:
	moth_at = moth
	sound.note(4, 0.25, true)

func _take_moth(moth: String) -> void:
	data.helper = moth
	sound.note(8, 0.5, true)
	_buzz(18)
	_store()

func _see_place(where: String) -> void:
	screen = "road"
	_pick_place(where)
	map_goal = Road.middle(self, where)

## Once read, it is still on the menu until the game is closed, but doesn't ask for attention any more.
func _read_news() -> void:
	screen = "news"
	data.news = updates.version
	sound.note(4, 0.25, true)
	_store()

## What is new, by name, or only the newest of it by name where there is no room for that.
func _news_names(room: float) -> String:
	var names := news.map(Road.news_name)
	var all := ", ".join(names)
	return all if FONT.get_string_size(all, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x <= room else "%s and %d more" % [names[0], names.size() - 1]

func _go_to_news(n: Dictionary) -> void:
	_to_road()
	if n.to == "moths": _to_moths()
	else: _see_place(n.to)

func _to_road() -> void:
	var lit: Dictionary = data.road
	# Straight from a garden that lit a place, the moths fly there.
	walk_at = t if screen == "play" and new_light else 0.0
	_to_menu()
	screen = "road"
	place = data.run.get("place", "")
	if place == "": place = Road.next(lit)
	if place == "": place = Road.newest(lit)
	# The moths stay in view until they arrive.
	map_y = Road.middle(self, Road.newest(lit) if walk_at > 0 else place)
	map_goal = -1.0
	map_speed = 0.0

func _enter() -> void:
	screen = "play"
	overlay = ""
	picked = -1
	armed = -1
	hover = -1
	_aim_at_nothing()
	look = 0
	moonlight = 0.0
	new_best = false
	new_light = false
	new_friend = ""
	new_seeds = ""
	wisher = Road.waiting(r.place, data)
	carry = -1
	chosen = ""
	asked = ""
	helped_at = -9.0
	helped_by = ""
	gathered = false
	turned_at = -9.0
	if _many(): r.helper = ""
	dawn_at = -9.0
	dawn_was = []
	dawn_runs = []
	dawn_gone = []
	pops = {}
	dusk_at = -1.0
	shown_glow = r.total()
	_store()
	if r.phase == "dusk": _start_dusk()

func _to_menu() -> void:
	_store()
	dusk_at = -1.0
	ready_at = 0.0
	screen = "menu"
	overlay = ""
	just_updated = false
	news = news.filter(func(n): return not Road.was_there(n, data))

func _store() -> void:
	if screen == "play": data.run = {} if r.phase in ["won", "lost"] else r.to_dict()
	Save.write(data)

## Starts the new version that waits. The garden in progress is in the save, like after closing the app.
func _start_update() -> void:
	_store()
	overlay = "update"
	sound.note(8, 0.5, true)
	# Long enough to read the screen, because it may be the last thing seen of this version.
	await get_tree().create_timer(1.0).timeout
	updates.restart()

func note(s: String) -> void:
	note_text = s
	note_until = t + 2.5

func _buzz(ms: int) -> void:
	if data.buzz: Input.vibrate_handheld(ms)

## The level of the garden in progress. The buttons on the menu are only for the next one.
func run_level() -> String:
	return C.DIFFICULTY.get(data.run.get("difficulty"), C.DIFFICULTY.steady).name

## The plot the player is about to plant on, or -1.
func _aim() -> int:
	return hover if hover >= 0 else armed

## Is a seed over a plot, or a plant over another plot, so that something would happen there?
func _planning() -> bool:
	return r.phase == "plant" and ((picked >= 0 and _aim() >= 0) or _trading())

func _trading() -> bool:
	return carry >= 0 and hover >= 0

## What something will be once that has happened.
func _planned(what: Callable) -> Variant:
	if not _planning(): return what.call()
	if _trading(): return r.if_carried(carry, hover, what)
	if picked == Rules.MOTH: return r.if_sent(_aim(), what, chosen)
	return r.if_planted(picked, _aim(), what)

## The kind that would be planted with what is picked, or "": a seed's, or what the moth brings.
func _new_kind() -> String:
	return r.brought(chosen) if picked == Rules.MOTH else r.seed_in(picked)

## Are the nine kinds of a moth shown where the cards are?
func _choosing() -> bool:
	return _can_plant() and picked == Rules.MOTH and r.help() == "choose"

## Do several moths help in this garden? Then you turn to one at a time, and that one is Rules.helper.
func _many() -> bool:
	return r.helpers.size() > 1

## Are they all shown where the cards are?
func _gathering() -> bool:
	return gathered and _can_plant()

func _gather(on := true) -> void:
	gathered = on
	gathered_at = t
	picked = -1
	armed = -1
	r.helper = ""
	sound.note(9, 0.25, true)

## A tap on one of them. If it can do something now, it comes to the pot, and if it has to be sent somewhere,
## it is in your hand already. The others only say what they do.
func _turn_to(moth: String, from: Vector2) -> void:
	asked = moth
	sound.note(9, 0.25, true)
	if not r.can_help(moth) or C.MOTHS[moth].help in ["tell", "keep", "reign"]: return
	gathered = false
	turned_at = t
	turned_from = from
	r.helper = moth
	picked = Rules.MOTH if r.help() in Rules.SENT else -1
	chosen = ""
	_saw("swarm")

## Notes that the player has done this once, so that nothing needs to explain it again.
func _saw(what: String) -> void:
	if not data.seen.has(what): data.seen.append(what)

## Glow of every plot if the player goes on with what they are looking at, be it a seed, a plant, a charm or a moon.
func _glows_ahead() -> Array:
	if look > 0: return r.glows_on(look)
	if not _aimed_charms().is_empty(): return r.glows_with.callv(_aimed_charms())
	return _planned(r.glows)

## The moth that flies along to every garden, or "".
func friend() -> String:
	return data.helper if C.MOTHS.has(data.helper) else ""

func _plant(plot: int) -> void:
	if picked == Rules.MOTH:
		_help(r.rests, plot)
		return
	var before := r.total()
	if not r.plant(picked, plot): return
	picked = -1
	armed = -1
	if r.ground[plot] == Rules.RICH: _saw("rich")
	dawn_was = []
	pops[plot] = t
	_buzz(18)
	sound.note(clampi((r.total() - before) / 2, 0, 10))
	_store()
	if r.phase == "dusk": _start_dusk()

## The moth that flies along does its part, from one plot to another. One that is sent somewhere comes from nowhere at first.
func _help(a: int, b: int) -> void:
	var before := r.total()
	if not (r.send(b, chosen) if r.help() in Rules.SENT else r.carry(a, b)): return
	picked = -1
	chosen = ""
	armed = -1
	asked = ""
	gathered = false
	dawn_was = []
	helped_at = t
	helped_by = r.helper
	helped_on = [b if r.help() in ["bring", "choose", "haunt", "dig"] else a, b]
	if r.help() == "trade": pops[a] = t
	if r.help() in ["trade", "sow", "join", "bring", "choose"]: pops[b] = t
	_saw(r.helper)
	if _many(): r.helper = ""
	_buzz(18)
	sound.note(clampi((r.total() - before) / 2, 0, 10))
	sound.note(8, 0.5, true)
	_store()
	if r.phase == "dusk": _start_dusk()

func _save_seed() -> void:
	if not r.save_seed(picked):
		note("The pot is full.")
		return
	picked = -1
	armed = -1
	_saw("pot")
	_buzz(18)
	sound.note(5, 0.5, true)
	_store()

func _start_dusk() -> void:
	# Some moths help without being asked. One night is enough to read how.
	for how in ["tell", "keep"]:
		if r.who(how) != "": _saw(r.who(how))
	dusk_at = t + 0.5
	dusk_lit = 0
	shown_glow = 0.0
	dusk_order = range(25).filter(_glowing)

func _run_dusk() -> void:
	if t < dusk_at:
		# Weeds take their share first. No moth comes to them.
		var all := r.glows()
		shown_glow = range(25).filter(r.is_weed).reduce(func(sum, i): return sum + all[i], 0)
		return
	var step := 0.13
	var g := r.glows()
	while dusk_lit < dusk_order.size() and t - dusk_at > dusk_lit * step:
		shown_glow += g[dusk_order[dusk_lit]]
		pops[dusk_order[dusk_lit]] = t
		sound.note(dusk_lit % 11, 0.5, true)
		dusk_lit += 1
	if dusk_lit >= dusk_order.size():
		shown_glow = r.total()
		if t - dusk_at > dusk_order.size() * step + 1.1: _end_dusk()

func _end_dusk() -> void:
	dusk_at = -1.0
	_aim_at_nothing()
	if overlay == "":
		ready_at = t + SETTLE
		touching = false
	r.resolve_dusk()
	if r.phase == "lost":
		sound.note(0, 1.4)
		_buzz(60)
	else:
		for i in [2, 5, 8]: sound.note(i, 1.2)
		_buzz(30)
	if r.phase == "won": data.won += 1
	# Records are for plain ground. Water or rich soil would make them easy to beat.
	if r.phase in ["won", "lost"] and r.ground == Rules.PLAIN and r.place in ["", Road.first()]:
		var b = data.best.get(r.difficulty, {})
		var reached := r.night + int(r.phase == "won")
		if reached > int(b.get("night", 0)) or (reached == int(b.get("night", 0)) and r.last_glow > int(b.get("glow", 0))):
			data.best[r.difficulty] = {"night": reached, "glow": r.last_glow}
			new_best = r.phase == "won" or not b.is_empty()
	if r.phase == "won" and r.place != "":
		new_light = not data.road.has(r.place)
		new_best = Road.remember(data.road, r) and not new_light
		if new_light and r.place == Road.last():
			for i in 6: _note_later(0.7 + i * 0.22, [3, 5, 7, 8, 7, 10][i])
		# Not just the wisher: even the very first garden can be one that a moth wished for.
		var moth := Road.waiting(r.place, data)
		if moth != "" and r.grants(moth):
			new_friend = moth
			wisher = ""
			data.moths.append(new_friend)
			data.helper = new_friend
		new_seeds = r.found()
		if new_seeds != "":
			data.seeds.append(new_seeds)
			for i in 4: _note_later(1.2 + i * 0.16, [4, 6, 8, 10][i])
	_store()

func _aim_at_nothing() -> void:
	charm_aim = -1
	charm_also = -1
	reigning = false

## A tap on the moth that lets you keep two charms, and another one if you'd rather not.
func _reign() -> void:
	reigning = not reigning
	charm_also = -1
	sound.note(9, 0.25, true)

## The first tap shows what a charm would do, the second keeps it. Two at once are looked at together,
## and a tap on either keeps both.
func _tap_charm(slot: int) -> void:
	if r.phase != "charm": return  # Tapped again in the very moment it was kept.
	if not slot in [charm_aim, charm_also]:
		if reigning and charm_aim >= 0:
			# A third one takes the place of the first.
			if charm_also >= 0: charm_aim = charm_also
			charm_also = slot
		else: charm_aim = slot
		sound.note(3 + slot, 0.25, true)
		return
	if reigning and charm_also < 0:
		note("Tap a second charm too.")
		return
	var kept := _aimed_charms()
	var was: Array = r.glows_with.callv(kept)
	var total: int = r.total_with.callv(kept)
	var runs := r.runners().map(func(run): return run + [r.sent_by(run[0])])
	var gone := r.withering()
	if r.pick_charm(charm_aim, charm_also):
		if _many(): r.helper = ""
		if reigning: _saw(r.who("reign"))
		_aim_at_nothing()
		dawn_at = t
		dawn_was = was
		dawn_gain = r.total() - total
		dawn_runs = runs
		dawn_gone = gone
		sound.note(7)
		for i in runs.size():
			pops[runs[i][1]] = t + _run_time(i) + RUN
			_note_later(_run_time(i) + RUN, i + 1 if runs[i][2] != C.WEED else 0)
		for i in 3 if not gone.is_empty() else 0: _note_later(0.3 + i * 0.12, 6 + i * 2)
		if r.who("keep") != "" and r.saved != "":
			helped_at = t
			helped_by = r.who("keep")
			helped_on = [Rules.IN_POT, Rules.IN_POT]
			_note_later(FLIGHT, 9)
		_buzz(18)
		_store()

## When the runner to a new plant sets out, in seconds after the night began. One after the other.
func _run_time(i: int) -> float:
	return 0.2 + minf(0.13, 0.8 / maxi(1, dawn_runs.size())) * i

func _note_later(wait: float, step: int) -> void:
	get_tree().create_timer(wait).timeout.connect(sound.note.bind(step, 0.5, true))

## Do the numbers show what changed overnight? Anything the player looks at or does comes first.
func _dawning() -> bool:
	return not dawn_was.is_empty() and t < dawn_at + DAWN and look == 0 and not _planning()

## Shows what the garden would give under the moon of that night, until the next touch.
func _look_at_moon(n: int) -> void:
	look = n
	_aim_at_nothing()
	sound.note(9, 0.5, true)

## What the moon does tonight, or tomorrow. "" when there is nothing to say yet.
func _moon_line() -> String:
	for n in [r.night, r.night + 1]:
		var m := r.moon_on(n)
		if m != "" and n >= r.moon_night(): return "%s%s. %s" % ["" if n == r.night else "Tomorrow: ", C.MOONS[m].name, C.MOONS[m].text]
	return ""

## Is there a light for a moth to come to: a plant that isn't a weed, or a ghost?
func _glowing(i: int) -> bool:
	return (r.cells[i] != null and not r.is_weed(i)) or r.haunting(i) > 0

func _ended() -> bool:
	return r.phase in ["won", "lost"]

## From 1 to 0 while the screen after dusk comes in.
func _arriving() -> float:
	return clampf((ready_at - t) / SETTLE, 0, 1)

# --- Touch -----------------------------------------------------------------

## A spot in a plot of the garden, from 0, 0 at its upper left corner to 1, 1 at its lower right.
func _in_plot(i: int, across := 0.5, down := 0.5) -> Vector2:
	return board.position + Vector2(i % 5 + across, i / 5 + down) * plot_size

func _plot_at(p: Vector2) -> int:
	if not board.has_point(p): return -1
	var q := (p - board.position) / plot_size
	return clampi(int(q.x), 0, 4) + clampi(int(q.y), 0, 4) * 5

## The plot here if what is picked can go there, or -1: a seed on soil, a moth wherever it helps.
func _goal_at(p: Vector2) -> int:
	var i := _plot_at(p)
	if picked == Rules.MOTH: return i if r.can_send(i) and not (r.help() == "choose" and chosen == "") else -1
	return i if r.can_grow(i) else -1

func _can_plant() -> bool:
	return screen == "play" and overlay == "" and r.phase == "plant" and dusk_at < 0

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: _down(e.position)
		elif e.canceled:
			# Android took the touch away, for a swipe home for example. Nothing was let go here.
			touching = false
			hover = -1
			carry = -1
		else: _up(e.position)
	elif e is InputEventMouseMotion and touching: _drag(e.position)

## The charm the garden shows, or both. [] if there is none.
func _aimed_charms() -> Array:
	return [charm_aim, charm_also].filter(func(i): return r.phase == "charm" and i >= 0 and i < r.charm_offer.size()).map(func(i): return r.charm_offer[i])

## Is the picked card being put in the pot?
func _over_pot(p: Vector2) -> bool:
	if picked < 0 or picked in [Rules.POT, Rules.MOTH] or hover >= 0: return false
	return pot.has_point(p) or (from_card and moved and pot.has_point(p - Vector2(0, DRAG_LIFT)))

func _down(p: Vector2) -> void:
	if t < ready_at: return
	touching = true
	moved = false
	from_card = false
	finger = p
	lifted = p
	hover = -1
	carry = -1
	asked = ""
	look = 0
	note_until = 0.0
	# Of many moths, one that is sent somewhere has your ear only while it is in your hand.
	if _many() and picked != Rules.MOTH and r.help() in Rules.SENT: r.helper = ""
	on_map = screen == "road" and Road.on_map(self, p)
	if on_map:
		map_goal = -1.0
		map_speed = 0.0
	if _gathering():
		var all := r.helpers.keys()
		for i in _columns() * 2:
			if not _tile(i, _columns()).has_point(p): continue
			from_card = true
			if i < all.size(): _turn_to(all[i], _tile(i, _columns()).get_center())
			elif i == _columns() * 2 - 1: _gather(false)
			return
	elif _choosing():
		for i in 10:
			if _tile(i).has_point(p):
				chosen = r.choices()[i] if i < 9 else ""
				picked = Rules.MOTH if i < 9 else -1  # The last one leads back to the cards, or to the other moths.
				armed = -1
				from_card = true
				sound.note(3 + i % 5, 0.25, true)
				if i == 9 and _many(): _gather()
				return
	elif _can_plant():
		for i in r.offer.size():
			if _card(i).has_point(p):
				picked = i
				armed = -1
				from_card = true
				sound.note(3 + i, 0.25, true)
				return
	if _can_plant():
		if r.saved != "" and pot.has_point(p):
			picked = Rules.POT
			gathered = false
			armed = -1
			from_card = true
			sound.note(3, 0.25, true)
			return
		if _perched() and _perch().has_point(p):
			if _many():
				# One that is in your hand already can be dragged from here too. A tap on it counts once you let go, see _up.
				from_card = picked == Rules.MOTH
				if not from_card: _gather(not gathered)
				return
			asked = r.helper
			# One that is sent somewhere is picked up like a seed. The others need no seed in hand, so that plants can be moved.
			from_card = r.help() in Rules.SENT and r.can_help()
			picked = Rules.MOTH if from_card and not _choosing() else -1
			chosen = ""
			armed = -1
			sound.note(9, 0.25, true)
			return
		var plot := _plot_at(p)
		# A moth that rests on a plant can be dragged on from there without asking for it first.
		if _many() and r.helper == "" and picked < 0 and plot >= 0 and plot == r.rests: r.helper = r.who("rest")
		if picked >= 0: hover = _goal_at(p)
		elif range(25).any(func(i): return r.can_carry(plot, i)):
			carry = plot
		if plot < 0: return
		if r.is_weed(plot):
			if picked >= 0 and hover < 0: note(C.WEED_TEXT)
		elif picked == Rules.MOTH and r.help() == "choose" and chosen == "": note("Choose a kind below first.")
		elif picked == Rules.MOTH and r.help() in ["rest", "shine", "haunt"]:
			if hover < 0 and r.cells[plot] == null: note("It needs a plant to rest on." if r.help() == "rest" else "It needs a plant.")
			elif hover < 0 and r.is_old(plot): note(C.OLD_TEXT)
		elif picked < 0 and r.cells[plot] == null and r.haunting(plot) > 0: note("A plant left %d glow here." % r.haunting(plot))
		elif r.is_old(plot):
			if picked >= 0: note(C.OLD_TEXT)
		elif not r.can_grow(plot) or (picked < 0 and r.cells[plot] == null and r.ground[plot] != Rules.SOIL): note(C.GROUND[r.ground[plot]].text)
		elif picked < 0 and r.cells[plot] == null: note("Choose a moth below first." if gathered else "Pick a seed below first.")

func _drag(p: Vector2) -> void:
	# The pot is so close to the garden that a shaky tap on it, or on the moth beside it, must not count as a drag.
	var near: Rect2 = {Rules.POT: pot, Rules.MOTH: _perch()}.get(picked, Rect2())
	if p.distance_to(finger) > 14.0 and not (from_card and near.has_point(p)): moved = true
	if moved:
		if on_map: map_y += p.y - finger.y
		finger = p
	if _can_plant() and carry >= 0:
		# Under the thumb and not above it, because it starts in the garden. A shaky tap moves nothing.
		hover = _plot_at(p) if p.distance_to(lifted) > plot_size * 0.4 and r.can_carry(carry, _plot_at(p)) else -1
	if _can_plant() and picked >= 0 and (moved or not from_card):
		hover = _goal_at(p - Vector2(0, DRAG_LIFT) if from_card else p)
		# On short phones a seed held over the bottom row has the thumb on the pot's top edge.
		# Further down, the player is aiming for the pot itself, or putting a moth back beside it.
		var under := _perch() if picked == Rules.MOTH else pot
		if from_card and picked != Rules.POT and under.has_point(p) and p.y > under.position.y + 36: hover = -1

func _up(p: Vector2) -> void:
	if not touching: return
	touching = false
	if on_map and moved: return
	var from := carry
	carry = -1
	if _can_plant() and from >= 0 and hover >= 0:
		_help(from, hover)
		hover = -1
		return
	if _can_plant() and picked >= 0 and hover >= 0:
		var plot := hover
		hover = -1
		# A plain tap on a living plant asks once before digging it up, and so does what can be done only once.
		var once := picked == Rules.MOTH and r.help() in ["shine", "haunt", "dig"]
		var sure := armed == plot or (r.help() == "shine" and once and armed >= 0 and armed % 5 == plot % 5)
		if not from_card and not sure and (once or (r.cells[plot] != null and _new_kind() != "")):
			armed = plot
			return
		_plant(plot)
		return
	hover = -1
	if _can_plant() and _over_pot(p):
		_save_seed()
		return
	if _can_plant() and picked < 0 and pot.has_point(p): note("Pick a seed, then tap the pot to save it.")
	if _can_plant() and picked < 0 and r.help() in ["tie", "join"] and _refused(_plot_at(lifted), _plot_at(p)): return
	if _can_plant() and not from_card and _plot_at(p) >= 0 and picked < 0 and r.cells[_plot_at(p)] != null:
		armed = _plot_at(p)
		return
	if _can_plant() and _many() and picked == Rules.MOTH and from_card and not moved and _perch().has_point(p): _gather()
	if from_card: return
	armed = -1
	if dusk_at >= 0:
		# Never below 0, which would mean there is no dusk.
		dusk_at = minf(dusk_at, maxf(0.0, t - dusk_order.size() * 0.13 - 0.8))
	for i in range(areas.size() - 1, -1, -1):
		if areas[i][0].has_point(p):
			areas[i][1].call()
			return

## Was one plant dragged to another, but they can't be tied together or joined? Then it says why.
func _refused(a: int, b: int) -> bool:
	if a < 0 or b < 0 or a == b or r.cells[a] == null or r.cells[b] == null or r.can_carry(a, b): return false
	if r.is_weed(a) or r.is_weed(b): note("No moth will touch murkweed.")
	elif r.help() == "tie": note("One thread a night." if not r.can_help() else "A plant can be tied only once." if r.tied(a) >= 0 or r.tied(b) >= 0 else "Those two touch already.")
	else: note("Only once a night." if not r.can_help() else C.OLD_TEXT if r.is_old(a) else "Two in one plot are enough." if [a, b].any(func(i): return r.plants_in(i).size() > 1) else "Those two don't touch.")
	return true

# --- Drawing ---------------------------------------------------------------

func _text(s: String, at: Vector2, px: int, col := INK, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var w := FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if align == HORIZONTAL_ALIGNMENT_CENTER: at.x -= w / 2.0
	elif align == HORIZONTAL_ALIGNMENT_RIGHT: at.x -= w
	draw_string(FONT, at + Vector2(0, px * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

## The text as it is, or in two lines about as long as each other where there is no room for that.
func _split(s: String, px: int, room: float) -> Array:
	var name := "%s %d %d" % [s, px, room]
	if not splits.has(name):
		var wide := func(text): return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var words := s.split(" ")
		splits[name] = [s]
		var least: float = wide.call(s)
		for i in range(1, words.size()) if least > room else []:
			var two := [" ".join(words.slice(0, i)), " ".join(words.slice(i))]
			var w: float = two.map(wide).max()
			if w < least:
				least = w
				splits[name] = two
	return splits[name]

func _para(s: String, box: Rect2, px: int, col := DIM) -> void:
	draw_multiline_string(FONT, box.position + Vector2(0, px), s, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, px, -1, col)

func _box(rect: Rect2, col: Color, radius := 22, edge := Color.TRANSPARENT, width := 3) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = col
	b.set_corner_radius_all(radius)
	b.corner_detail = 10
	if edge.a > 0:
		b.border_color = edge
		b.set_border_width_all(width)
	draw_style_box(b, rect)

func _button(rect: Rect2, label: String, act: Callable, main := false, px := 34) -> void:
	_box(rect, GOLD if main else PANEL, 26)
	_text(label, rect.get_center(), px, SKY if main else INK)
	areas.append([rect, act])

## Leads to the menu from the bottom of the map and of the end screen. The light says that a new version waits there.
func _menu_button(y: float) -> void:
	var at := Rect2(22, y, 170, 110)
	_button(at, "Menu", _to_menu, false, 34)
	if updates.waiting > 0: Art.dot(self, at.position + Vector2(at.size.x - 14, 14), 13, LEAF)

func _card(i: int) -> Rect2:
	var n := maxi(1, r.charm_offer.size() if r.phase == "charm" else r.offer.size())
	var gap := 14.0
	var w := (size.x - 44.0 - gap * (n - 1)) / n
	return Rect2(22 + i * (w + gap), bottom - 262, w, 262)

## One of nine kinds to choose from, or of the moths, and the way back to the cards. In two rows, in the same room as those.
func _tile(i: int, columns := 5) -> Rect2:
	var side := Vector2((size.x - 44.0 - 10.0 * (columns - 1)) / columns, 126)
	return Rect2(Vector2(22, bottom - 262) + Vector2(i % columns, i / columns) * (side + Vector2(10, 10)), side)

## Room for all moths and the way back, which is always the last tile.
func _columns() -> int:
	return maxi(3, ceili((r.helpers.size() + 1) / 2.0))

func _draw() -> void:
	areas = []
	_draw_sky()
	if overlay == "update":
		_text("Starting version %d" % updates.waiting, size / 2 - Vector2(0, 40), 50)
		_text("If the game closes, just open it again.", size / 2 + Vector2(0, 30), 31, DIM)
	elif screen == "menu": _draw_menu()
	elif screen == "news": Road.draw_news(self)
	elif screen == "road": Road.draw(self)
	elif screen == "pack": Road.draw_pack(self)
	elif screen == "moths": Road.draw_moths(self)
	else: _draw_play()
	if t < note_until:
		var px := 28
		while px > 20 and FONT.get_string_size(note_text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > size.x - 72: px -= 1
		var w := FONT.get_string_size(note_text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 56
		var at := _info_room().get_center() if screen == "play" else Vector2(size.x / 2, bottom - 130)
		if _perched(): at.x = maxf(at.x, w / 2 + 8)
		_box(Rect2(at - Vector2(w / 2, 30), Vector2(w, 60)), Color("3a4478"), 30)
		_text(note_text, at, px)

func _draw_sky() -> void:
	var light := moonlight if screen == "play" else 0.0
	var hue: Color = Art.MOON.get(moon_drawn, SKY)
	var high := SKY.lerp(hue, 0.06 * light)
	var low := LOW.lerp(hue, 0.12 * light)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([high, high, low, low]))
	# Those that twinkle together are one drawing.
	for i in stars.size():
		Art.dots(self, "stars %d %s" % [i, size], func(): return stars[i].map(func(s): return [s[0] * size, s[1], Color.WHITE]), Color(1, 1, 1, 0.22 + 0.16 * sin(t * 0.8 + i * TAU / stars.size())))

## The columns light falls on, each with how much from 0 to 1: the moonbeam's, and the one a moth lights up.
func _beams() -> Dictionary:
	var out := {}
	if moon_drawn == "beam" and moonlight > 0: out[r.beam] = moonlight
	var column: int = _planned(r.shining) if r.who("shine") != "" else -1
	if column >= 0: out[column] = 1.0
	return out

## Light from the top of the screen to the bottom of a column, with soft sides.
func _draw_beam(column: int, much: float) -> void:
	var foot := board.end.y - 5
	var x := board.position.x + (column + 0.5) * plot_size
	var none := Color(Art.MOON.beam, 0.0)
	var full := Color(Art.MOON.beam, 0.22 * much)
	for side in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + side * plot_size * 0.3, 0), Vector2(x + side * plot_size * 0.62, foot), Vector2(x, foot)]), PackedColorArray([none, none, none, full]))

func _draw_menu() -> void:
	var mid := size.x / 2
	var h := bottom - top
	_text("Gloam Garden", Vector2(mid, top + h * 0.09), 82)
	# Once the end of the road is lit, the house stands on the hill, and whoever was found flies around it.
	var home: bool = data.road.has(Road.last())
	_text(Road.homecoming(data) if home else "Grow enough light to guide the moths home.", Vector2(mid, top + h * 0.09 + 68), 29, DIM)
	var kinds := ["hermit", "choir", "candle", "huddle", "elder"]
	var ground := top + h * 0.37
	draw_circle(Vector2(mid, ground + 560), 520, SOIL, true, -1.0, true)
	if home: Art.house(self, Vector2(mid, ground - 60), 112, t, 1.0)
	var across := [-285.0, -168.0, 0.0, 168.0, 285.0] if home else [-244.0, -122.0, 0.0, 122.0, 244.0]
	Art.plants(self, range(5).filter(func(i): return i != 2 or not home).map(func(i): return [kinds[i], Vector2(mid + across[i], ground - 26 + absf(i - 2) * 13), 72 + (2 - absi(i - 2)) * 8, sin(t * 0.9 + i), 1.0, ""]))
	var way := func(i):
		var a: float = t * (0.35 + i % 4 * 0.07) + i * 2.1
		return Vector2(mid + cos(a) * (170 + i % 4 * 40), ground - 150 + sin(a * 1.7) * 46)
	if home: Art.friends(self, range(Road.found(data).size()).map(func(i): return [Road.found(data)[i], way.call(i), 27, t + i, 1.0, true]))
	else: Art.moths(self, range(3).map(func(i): return [way.call(i), 17, t + i, 0.9]))
	var y := bottom - 560.0
	var wide := Rect2(60, y, size.x - 120, 104)
	if not data.run.is_empty():
		_button(wide, "Continue night %d on %s" % [int(data.run.get("night", 1)), run_level()], _continue, true, 40)
		if overlay == "leave":
			wide.position.y += 122
			_button(wide, "Replaces your garden. Tap again.", _go_to, false, 36)
		else:
			var half := (size.x - 134) / 2
			_button(Rect2(60, y + 122, half, 104), "The road", _to_road, false, 36)
			_button(Rect2(74 + half, y + 122, half, 104), "New garden", _go_to, false, 36)
	elif data.played > 0:
		_button(wide, "Follow the road", _to_road, true, 40)
		wide.position.y += 122
		_button(wide, "A garden off the road", _new_run, false, 36)
	else:
		wide.position.y += 60
		# The road starts on plain ground, so the very first garden can be its first place.
		_button(wide, "Start a garden", _new_run.bind(Road.first()), true, 40)
	var above := Rect2(60, y - 126, size.x - 120, 104)
	if updates.waiting > 0:
		_box(above, PANEL, 26, LEAF)
		_text("Version %d is ready" % updates.waiting, above.get_center() - Vector2(0, 19), 36, LEAF)
		_text("Tap to start it." if data.run.is_empty() else "Tap to start it. Your garden is kept.", above.get_center() + Vector2(0, 24), 27)
	else:
		var now := "This is version %d now." % updates.version if just_updated else ""
		if not news.is_empty():
			var unread: bool = data.news < updates.version
			_box(above, PANEL, 26, LEAF if unread else Color.TRANSPARENT)
			_text(now if now != "" else "What's new", above.get_center() - Vector2(0, 19), 36, LEAF if unread else INK)
			_text(("New: " if now != "" else "") + _news_names(above.size.x - 90), above.get_center() + Vector2(0, 24), 27)
		elif now != "":
			_text(now, above.get_center() - Vector2(0, 19 if news_ahead else 0), 32, LEAF)
			if news_ahead: _text("Something new waits further down the road.", above.get_center() + Vector2(0, 24), 27, DIM)
	y += 262
	_draw_levels(Rect2(60, y, size.x - 120, 84), 14, 32)
	var best = data.best.get(data.level, {})
	var line := "Seven nights. No garden finished here yet."
	if not data.road.is_empty(): line = "%d of %d places on the road are lit." % [data.road.size(), C.PLACES.size()]
	if not best.is_empty():
		line = "Best: all seven nights, %d glow" % int(best.glow) if int(best.night) > C.NIGHTS else "Best: reached night %d with %d glow" % [int(best.night), int(best.glow)]
	_text(line, Vector2(mid, y + 116), 27, DIM)
	y += 150
	var half := (size.x - 134) / 2
	_button(Rect2(60, y, half, 78), "Sound on" if data.sound else "Sound off", func(): data.sound = not data.sound; sound.on = data.sound; sound.note(5); _store(), false, 29)
	_button(Rect2(74 + half, y, half, 78), "Buzz on" if data.buzz else "Buzz off", func(): data.buzz = not data.buzz; _buzz(30); _store(), false, 29)
	var early := FileAccess.file_exists("user://test_channel")
	_text(updates.status() + (". Early updates on." if early else ""), Vector2(mid, bottom - 24), 24, Color(DIM, 0.8))
	areas.append([Rect2(mid - 160, bottom - 56, 320, 64), _tap_version])
	if updates.waiting > 0: areas.append([above, _start_update])
	elif not news.is_empty(): areas.append([above, _read_news])

## Gentle, Steady and Wild, for the next garden.
func _draw_levels(row: Rect2, gap: float, px: int, back := PANEL) -> void:
	var w := (row.size.x - gap * 2) / 3
	for i in 3:
		var level: String = C.DIFFICULTY.keys()[i]
		var b := Rect2(row.position.x + i * (w + gap), row.position.y, w, row.size.y)
		_box(b, back if data.level == level else Color(back, 0.35), 24, GOLD if data.level == level else Color.TRANSPARENT)
		_text(C.DIFFICULTY[level].name, b.get_center(), px, INK if data.level == level else DIM)
		areas.append([b, func(): data.level = level; sound.note(4, 0.25, true); _store()])

## Seven taps on the version number switches this phone to early updates.
func _tap_version() -> void:
	version_taps += 1
	if version_taps < 7: return
	version_taps = 0
	if FileAccess.file_exists("user://test_channel"): DirAccess.remove_absolute("user://test_channel")
	else: FileAccess.open("user://test_channel", FileAccess.WRITE).store_string("1")
	# What was found so far is about the other updates.
	updates.offered = 0
	updates.look()

func _draw_play() -> void:
	var mid := size.x / 2
	# At the end, Menu is down where the thumb is.
	if not _ended(): _button(Rect2(22, top, 116, 66), "Menu", _to_menu, false, 28)
	_button(Rect2(size.x - 172, top, 150, 66), "Charms %d" % r.charms.size(), func(): overlay = "charms", false, 28)
	var beams := _beams()
	for column in beams: _draw_beam(column, beams[column])
	for n in range(1, C.NIGHTS + 1):
		var at := Vector2(mid + (n - 4) * 42, top + 33)
		var here := n == r.night
		if r.moon_on(n) != "" and n >= r.moon_night():
			Art.moon(self, r.moon_on(n), at, 15 if here or n == look else 12)
			if r.phase == "charm" or (r.phase == "plant" and dusk_at < 0): areas.append([Rect2(at.x - 60, top, 120, 66), _look_at_moon.bind(n)])
			continue
		Art.dot(self, at, 13 if here else 9, GOLD if n <= r.night else SOIL_EDGE)
		if here: Art.dot(self, at + Vector2(6, -4), 10, SKY)
	_draw_meter()
	_draw_board()
	if r.phase == "plant" and dusk_at < 0:
		if t >= note_until: _draw_info()
		_draw_pot()
		if _gathering(): _draw_gathered()
		elif _choosing(): _draw_choice()
		else:
			for i in r.offer.size(): _draw_card(i)
		if _carrying() and _new_kind() != "": Art.plant(self, _new_kind(), finger - Vector2(0, DRAG_LIFT), plot_size * 0.42, 0)
		elif _lifting() and hover < 0 and r.help() in ["trade", "sow", "join"]: Art.plant(self, r.cells[carry].k, finger, plot_size * 0.46, 0.0, 1.0, "came" if carry == r.home else "wild" if r.cells[carry].k == r.prize else "")
	elif r.phase == "dusk":
		var at := _info_room().get_center()
		_text("Dusk falls. The moths are looking.", at - Vector2(0, 22), 32)
		_text("Tap to hurry", at + Vector2(0, 22), 26, DIM)
		_draw_pot()
	elif r.phase == "charm": _draw_charm_choice()
	Art.friends(self, _friends())
	# Last, so that a seed held over the garden never covers what it would change.
	_draw_numbers()
	if _ended(): _draw_end()
	if overlay == "charms": _draw_charm_list()

func _draw_meter() -> void:
	# While choosing a charm, tonight is done and tomorrow is what matters.
	var ahead := r.phase == "charm" and look == 0
	var night := look if look > 0 else r.moon_night()
	var need := r.target(night)
	var bar := Rect2(22, top + 146, size.x - 44, 26)
	var now := int(round(shown_glow))
	_text(str(now), Vector2(22, top + 110), 58, LEAF if now >= need else INK, HORIZONTAL_ALIGNMENT_LEFT)
	var w := FONT.get_string_size(str(now), HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x
	_text("glow", Vector2(34 + w, top + 118), 28, DIM, HORIZONTAL_ALIGNMENT_LEFT)
	_text("Tomorrow needs %d" % need if ahead else "Night %d %s %d" % [night, "needed" if _ended() else "needs", need], Vector2(size.x - 22, top + 118), 30, DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_box(bar, SOIL, 13)
	var plan := -1
	if _planning(): plan = _planned(r.total)
	elif not _aimed_charms().is_empty(): plan = r.total_with.callv(_aimed_charms())
	if plan > maxi(0, now): _box(Rect2(bar.position, Vector2(maxf(26, bar.size.x * minf(1, float(plan) / need)), 26)), Color(GOLD, 0.35), 13)
	if now > 0: _box(Rect2(bar.position, Vector2(maxf(26, bar.size.x * minf(1, shown_glow / need)), 26)), LEAF if now >= need else GOLD, 13)
	_draw_wish()

## Between the glow and what the night needs: how close this garden is to what the moth here wishes for.
func _draw_wish() -> void:
	var moth := wisher
	if moth == "": return
	var at := Vector2(size.x * 0.44, top + 112)
	var has := r.wished(moth)
	var then: int = _planned(r.wished.bind(moth))
	var full: int = _planned(r.needed.bind(moth))
	Art.friend(self, moth, at - Vector2(34, 4), 24, t, 1.0, then >= full or not _ended())
	_text("%d/%d" % [then, full], at, 34 if full < 10 else 30, LEAF if then > has or then >= full else ROSE if then < has else INK, HORIZONTAL_ALIGNMENT_LEFT)
	areas.append([Rect2(at.x - 80, top + 74, 160, 64), note.bind("%s wishes for %s." % [C.MOTHS[moth].name, C.MOTHS[moth].wants])])

## The plot of the plant that has a moth on it, or would if the thumb let go now. -1 if there is none.
func _resting() -> int:
	return _planned(func(): return r.rests)

func _draw_board() -> void:
	var dark := r.phase == "dusk"
	var won := r.phase == "won"
	# A finished garden grows together into one bed.
	if won: _box(board.grow(-5), Color(SOIL, 1.0 - _arriving()), 20)
	var resting := r.help() in ["rest", "haunt"] and (picked == Rules.MOTH or picked < 0)  # Is it a moth that needs a plant?
	var tying := r.help() in ["tie", "join"] and _lifting()  # Or a plant that needs another?
	var lighting := picked == Rules.MOTH and r.help() == "shine"  # Or one that lights up a column?
	var beams := _beams()
	var ground: String = _planned(func(): return r.ground)  # A moth may be about to dig a pond.
	var fresh := r.moonlit() if r.moon() == "harvest" and not won else []
	for i in 25:
		var cell := Rect2(_in_plot(i, 0, 0), Vector2(plot_size, plot_size)).grow(-5)
		var edge := Color.TRANSPARENT
		if i == _aim() or (lighting and _aim() >= 0 and i % 5 == _aim() % 5): edge = GOLD
		elif (picked >= 0 or _lifting()) and r.phase == "plant" and (lighting or (r.can_send(i) if resting else r.can_carry(carry, i) if tying else r.cells[i] == null)): edge = SOIL_EDGE
		elif i in fresh: edge = Color(Art.MOON.harvest, 0.7)
		var lit: float = beams.get(i % 5, 0.0)
		Road.draw_plot(self, cell, ground[i], edge, lit * (_arriving() if won else 1.0))
	Road.draw_ground(self, board, ground, _warmth())
	for i in dawn_runs.size():
		var out := (t - dawn_at - _run_time(i)) / RUN
		var fade := clampf(DAWN - (t - dawn_at), 0, 1)
		if out <= 0 or fade <= 0: continue
		var ends: Array = dawn_runs[i].slice(0, 2).map(_in_plot.bind(0.5, 0.66))
		Art.runner(self, dawn_runs[i][2], ends[0], ends[1], smoothstep(0.0, 1.0, minf(out, 1.0)), plot_size * 0.05, fade)
	var guest := _resting()
	if wisher != "" and C.MOTHS[wisher].wish == "apart":
		# What stands in the way of the wish.
		for pair in _planned(r.twins):
			Art.spark(self, (_in_plot(pair[0]) + _in_plot(pair[1])) / 2, 15, ROSE)
	if wisher != "":
		# The plants that count, where that can't be seen from their kind.
		for i in _planned(r.wished_plots.bind(wisher)): Art.spark(self, _in_plot(i, 0.17, 0.17), 13, Art.MOTH[wisher])
	if not _ended() and t > dawn_at + _run_time(dawn_runs.size()) + RUN:
		# Where one more will grow by itself overnight, once last night's are up.
		for run in _planned(func(): return r.runners().map(func(run): return [run[1], r.sent_by(run[0])])):
			Art.sprout(self, run[1], _in_plot(run[0], 0.5, 0.6), plot_size * ((0.17 if run[1] != C.WEED else 0.2) + 0.012 * sin(t * 2.0 + run[0])))
	_draw_withered()
	if not won:
		# Where plants touch the water, and so each other.
		for two in _planned(_shores):
			if not guest in two: Art.spark(self, (_in_plot(two[0]) + _in_plot(two[1])) / 2, 9, Art.MOON.wide)
	if moon_drawn == "wide" and not won:
		# Where plots meet at their corners.
		for i in range(19):
			if i % 5 < 4 and (r.can_touch(i, i + 6) or r.can_touch(i + 1, i + 5)):
				Art.spark(self, _in_plot(i, 1, 1), 13, Color(Art.MOON.wide, moonlight))
	if guest >= 0 and not won:
		# The plant with a moth on it touches at its corners.
		for d in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			var to: Vector2i = Vector2i(guest % 5, guest / 5) + d
			if Rect2i(0, 0, 5, 5).has_point(to) and r.can_touch(guest, to.x + to.y * 5):
				Art.spark(self, _in_plot(guest) + Vector2(d) * plot_size / 2, 15, Art.MOTH[r.who("rest")])
	_draw_ties(tying and r.help() == "tie")
	var vanishing: int = _aim() if picked == Rules.MOTH and r.help() in ["haunt", "dig"] else -1
	for left in _planned(func(): return r.ghosts):
		var i: int = left[0]
		var a := 1.0
		if dark: a = 1.7 if dusk_order.find(i) < dusk_lit else 0.5
		# At the shoulder of what grows there now.
		var alone: bool = r.cells[i] == null or i == vanishing
		var at := _in_plot(i, 0.5, 0.45) if alone else _in_plot(i, 0.2, 0.24)
		Art.ghost(self, left[1], at, plot_size * (0.38 if alone else 0.19), t + i, a)
	var grown: Array = r.glows() if t < dawn_at + 0.7 and not dawn_was.is_empty() else []
	var closed: Array = _planned(r.withering) if not _ended() else []
	# While a plant is held over another plot, the garden shows already what would grow where.
	var cells: Array = _planned(func(): return r.cells.duplicate()) if _trading() else r.cells
	var came_to: int = _planned(func(): return r.home) if _trading() else r.home
	var plants := []
	for i in 25:
		var at := _in_plot(i)
		var kind := ""
		var a := 1.0
		if i == vanishing: continue
		var other := ""  # The second plant, where a moth joined two.
		if i == hover and _new_kind() != "":
			# A dragged seed is already drawn above the thumb.
			kind = "" if _carrying() else _new_kind()
			a = 0.6
		elif cells[i] != null and not (i == carry and hover < 0 and _lifting() and r.help() in ["trade", "join"]):
			kind = cells[i].k
			if cells[i].has("with"): other = cells[i]["with"].k
		if kind == "": continue
		var grow := 1.0
		if pops.has(i):
			var q := clampf((t - pops[i]) / 0.45, 0, 1)
			grow = 1.0 + 0.28 * sin(q * PI) if r.phase == "dusk" else 1.0 + pow(1 - q, 3) * -1.0 + 0.2 * sin(q * PI)
		elif not grown.is_empty() and grown[i] > dawn_was[i]:
			grow += 0.24 * sin(clampf((t - dawn_at - 0.1) / 0.6, 0, 1) * PI)  # It grew overnight.
		if i in closed and kind == C.WEED:
			# It has no room left, so it will be gone tomorrow.
			grow *= 0.74
			Art.spark(self, _in_plot(i, 0.2, 0.2), 13, LEAF)
		var lit := 1.0
		if dark: lit = 1.7 if dusk_order.find(i) < dusk_lit else 0.15
		elif won: lit = 1.3 + 0.4 * sin(t * 1.1 - (i % 5 + i / 5) * 0.7)  # Light passes slowly over the garden.
		elif r.phase == "lost": lit = lerpf(0.5, 1.7, _arriving())
		if won: grow *= lerpf(1.2, 1.0, _arriving())  # There is room where the numbers were.
		var came := r.comes_along(picked) if i == hover and _new_kind() != "" else i == came_to
		var plant := [kind, at - Vector2(0, plot_size * 0.05), plot_size * 0.38 * grow, sin(t * 0.9 + i * 1.3), lit * a, "came" if came and kind == r.traveler else "old" if r.is_old(i) else "wild" if kind == r.prize else ""]
		if other == "": plants.append(plant)
		else: plants.append_array(Art.pair(plant, other, "came" if came and kind != r.traveler else "wild" if other == r.prize else ""))
	Art.plants(self, plants)
	var moths := []
	if dark:
		for k in dusk_order.size():
			var f := t - dusk_at - k * 0.13 + 0.35
			if f <= 0: continue
			var i: int = dusk_order[k]
			var end := _in_plot(i, 0.5, 0.28)
			var start := Vector2(size.x * (0.1 + 0.8 * fmod(k * 0.618, 1.0)), -40)
			var q := 1.0 - pow(1.0 - clampf(f / 0.75, 0, 1), 2.0)
			moths.append([start.lerp(end, q) + Vector2(sin(f * 7 + k) * 16 * (1.2 - q), 0), 13, t + k, 1.0])
	elif r.phase == "charm":
		# The moths stay, and move aside so the plants can be seen.
		var spot := Vector2(0.2, 0.2).lerp(Vector2(0.5, 0.28), _arriving())
		for i in 25:
			if _glowing(i):
				moths.append([_in_plot(i, spot.x, spot.y) + Vector2(0, sin(t * 1.4 + i) * 3), 12, t * 0.12 + i, 1.0])
	elif t < dawn_at + 0.9:
		# They fly off, and come back at dusk.
		var since := t - dawn_at
		for i in 25:
			if _glowing(i) and (r.cells[i] == null or r.cells[i].age > 0):
				moths.append([_in_plot(i, 0.2, 0.2) + Vector2(sin(i * 2.4) * 40 * since, -240 * since * since), 12, t * 0.6 + i, 1.0 - since / 0.9])
	elif _ended():
		# They play around their plants, or drift away.
		var since := t - ready_at + SETTLE
		var far := smoothstep(0.0, 2.5, since)
		for i in 25:
			if not _glowing(i): continue
			var home := _in_plot(i, 0.5, 0.28)
			var a := since * 0.5 + i * 2.4
			if won: moths.append([home + Vector2(sin(a) * 0.46, sin(a * 1.7 + i) * 0.3) * far * plot_size, 13, t * 0.35 + i, 1.0])
			elif since < 3.5: moths.append([home + Vector2(sin(a * 3.0) * 30 * far, -26 * since * since), 13, t * 0.6 + i, 1.0 - since / 3.5])
	Art.moths(self, moths)

## Weeds that withered overnight shrink away, and leave rich soil that glitters for a moment.
func _draw_withered() -> void:
	var since := t - dawn_at
	for i in dawn_gone if since < DAWN else []:
		var q := clampf((since - 0.15) / 0.7, 0, 1)
		if q < 1: Art.sprout(self, C.WEED, _in_plot(i, 0.5, 0.45 + 0.12 * q), plot_size * 0.3 * (1.0 - 0.7 * q), 1.0 - q)
		for k in 3 if q > 0.4 and r.cells[i] == null else 0:
			Art.spark(self, _in_plot(i, 0.28 + 0.22 * k, 0.62 - 0.3 * q - 0.16 * (k % 2)), 9 + 4 * sin(since * 6 + k * 2 + i), Color(LEAF, clampf(DAWN - since, 0, 1)))

## How much light there is in the windows of the house: they light up once there is enough for tonight.
func _warmth() -> float:
	return smoothstep(0.92, 1.0, shown_glow / r.target()) if r.phase != "lost" else 0.0

## Every two plots side by side where a plant touches the water.
func _shores() -> Array:
	var found := []
	for i in 25:
		for n in ([i + 1] if i % 5 < 4 else []) + ([i + 5] if i < 20 else []):
			if Rules.POND in [r.ground[i], r.ground[n]] and r.can_touch(i, n): found.append([i, n])
	return found

## Threads between the plants that are tied together, and one from a held plant to the thumb.
func _draw_ties(tying: bool) -> void:
	var all: Array = _planned(func(): return r.ties.duplicate())
	for tie in all:
		# The moth takes a new one along from the first plant to the second.
		var much := clampf((t - helped_at) / FLIGHT - 1.0, 0, 1) if tie == helped_on and helped_by == r.who("tie") else 1.0
		Art.thread(self, _in_plot(tie[0]), _in_plot(tie[1]), board.get_center(), much, plot_size * 0.036, 0.8 if r.phase != "dusk" else 0.4)
	if tying and hover < 0: Art.thread(self, _in_plot(carry), finger, board.get_center(), 1.0, plot_size * 0.036, 0.7)

## Is a seed following the thumb?
func _carrying() -> bool:
	return touching and from_card and moved and picked >= 0

## Has the thumb taken a plant out of its plot?
func _lifting() -> bool:
	return touching and carry >= 0 and moved

## The plot whose plant would be here if the thumb let go now.
func _stand_in(i: int) -> int:
	if not _trading() or not i in [carry, hover]: return i
	return {"trade": carry + hover - i, "sow": carry}.get(r.help(), i)

## The glow of each plant, or what it would become: green if it gains, pink if it loses.
func _draw_numbers() -> void:
	# A garden that brought every moth home is only there to be looked at.
	var a := _arriving() if r.phase == "won" else 1.0
	if a <= 0: return
	var g: Array = dawn_was if _dawning() else r.glows()
	var then := _glows_ahead()
	var tags := []
	for i in 25:
		if t < pops.get(i, 0.0): continue  # Not up yet.
		if r.help() == "join" and _trading() and i == carry: continue  # It moves in with the other one.
		var was := _stand_in(i)
		if r.cells[was] == null and (i != hover or _new_kind() == "") and then[i] == 0 and g[was] == 0: continue
		if r.help() == "sow": was = i  # A twin is new here.
		var same: bool = then[i] == g[was]
		tags.append([str(then[i]), _in_plot(i, 0.8, 0.82), 25 if same else 30, Color((INK if then[i] >= 0 else ROSE) if same else LEAF if then[i] > g[was] else ROSE, a)])
		if i == armed and i != hover and _new_kind() != "":
			# The seed that waits for a second tap, so the number isn't taken for the old plant's.
			Art.dot(self, _in_plot(i, 0.24, 0.24), plot_size * 0.2, SKY)
			Art.plant(self, _new_kind(), _in_plot(i, 0.24, 0.24), plot_size * 0.16, 0)
	# All the dark spots first, for the same reason as in Art.plants.
	for tag in tags: Art.dot(self, tag[1], 20 if tag[2] == 25 else 24, Color(SKY, 0.85 * a))
	for tag in tags: _text(tag[0], tag[1], tag[2], tag[3])

func _info_room() -> Rect2:
	return Rect2(22, pot.position.y, (_perch().position.x if _perched() else pot.position.x) - 36, pot.size.y)

## Where the moths that help rest while you plant, and whether anyone is there.
func _perch() -> Rect2:
	return Rect2(pot.position - Vector2(114, 0), Vector2(100, pot.size.y))

func _perched() -> bool:
	return not r.helpers.is_empty() and (_can_plant() or (r.can_reign() and screen == "play" and overlay == ""))

## The moth that is there alone: the only one, or the one of many you turned to. "" if they are all there.
func _beside() -> String:
	if r.phase == "charm": return r.who("reign")
	return r.helper if not _many() or picked == Rules.MOTH or not r.help() in Rules.SENT else ""

## Where a moth sits on the plant in this plot, on the pot, or beside it for -1.
func _seat(i: int) -> Vector2:
	if i == Rules.IN_POT: return pot.position + Vector2(18, 16)
	return _in_plot(i, 0.76, 0.22) if i >= 0 else _perch().get_center()

## The place of one of many moths while nobody asked for it: close together beside the pot, or where the cards are.
func _spot(moth: String) -> Vector2:
	var i := r.helpers.keys().find(moth)
	var near := _seat(-1) + Vector2.from_angle(i * 2.4 + sin(t * 0.5 + i) * 0.1) * 46.0 * sqrt((i + 0.5) / r.helpers.size()) + Vector2(0, sin(t * 1.6 + i * 1.9) * 3)
	return near.lerp(_tile(i, _columns()).get_center() - Vector2(0, 16), _gathered_far())

## How far they have come from the pot to their tiles, from 0 to 1.
func _gathered_far() -> float:
	return smoothstep(0.0, 1.0, (t - gathered_at) / 0.3) if _gathering() else 0.0

func _spot_size() -> float:
	return lerpf(clampf(52.0 / sqrt(r.helpers.size()), 14, 34), minf(38, _tile(0, _columns()).size.x * 0.36), _gathered_far())

## Every moth that can be seen now, for Art.friends: some of them twice, because a pale one stays where they belong.
func _friends() -> Array:
	var list := []
	var beside := _beside() if _perched() else ""
	for m in r.helpers:
		if (m == r.who("rest") and r.rests >= 0) or (m == r.who("shine") and r.shining() >= 0):
			# Its tile isn't empty while it is out in the garden.
			if _gathering(): list.append([m, _spot(m), _spot_size(), t, 0.3, false])
	if beside != "" and beside == r.who("rest") and (r.rests >= 0 or picked == Rules.MOTH):
		# Nor is its place beside the pot.
		list.append([beside, _seat(-1), 40, t, 0.3, false])
	for m in r.helpers:
		var one := _look_of(m, beside)
		if not one.is_empty(): list.append(one)
	list.sort_custom(func(a, b): return not a[5] and b[5])  # Those that rest sit behind the others.
	return list

## Where one of them is and how it looks. [] if it can't be seen now.
func _look_of(m: String, beside: String) -> Array:
	var how: String = C.MOTHS[m].help
	var q := (t - helped_at) / FLIGHT if m == helped_by else 9.0
	if m == r.helper and ((_carrying() and picked == Rules.MOTH) or (how == "rest" and _lifting() and carry == r.rests)):
		if how == "rest": return [m, _seat(hover) if hover >= 0 else finger - Vector2(0, DRAG_LIFT if from_card else 0.0), 40, t, 1.0, true]
		# With what it brings, beside what it takes away, or in the light above the column.
		return [m, finger - Vector2(0, DRAG_LIFT) + (Vector2(-0.42, -0.42) * plot_size if _new_kind() != "" or how in ["haunt", "dig"] else Vector2.ZERO), 40, t, 1.0, true]
	if how == "rest" and _resting() >= 0:
		var there := _seat(_resting())
		if q < 1.0: there = _seat(helped_on[0]).lerp(there, smoothstep(0.0, 1.0, q))
		return [m, there + Vector2(0, sin(t * 1.6) * 2), plot_size * 0.26, t * 0.4, 1.0, true]
	if _ended():
		var k := r.helpers.keys().find(m)
		if r.phase == "won": return [m, _company_at(k), 34 if _many() else 46, t + 1.0 + k, 1.0, true]
		return [m, _company_at(k), plot_size * 0.26, t * 0.4 + k, 1.0 - _arriving(), true]
	if how == "shine" and r.shining() >= 0:
		var over := board.position + Vector2((r.shines + 0.5) * plot_size, sin(t * 1.6) * 3)
		return [m, _seat(-1).lerp(over, smoothstep(0.0, 1.0, minf(q, 1.0))), 27, t, 1.0, true]
	if not _perched(): return []
	var up := r.can_help(m) or (how == "reign" and r.can_reign())
	if q < 3.0:
		# To the one plant, on to the other, and back.
		var from := _spot(m) if _many() else _seat(-1)
		var way := [from] + helped_on.map(_seat) + [from]
		return [m, way[int(q)].lerp(way[int(q) + 1], smoothstep(0.0, 1.0, q - int(q))), lerpf(_spot_size(), 44, minf(1.0, minf(q, 3.0 - q))) if _many() else 44.0, t, 1.0, true]
	if m == beside:
		if how == "rest" and picked == Rules.MOTH: return []
		var at := _seat(-1) + Vector2(0, sin(t * 1.6) * 3 if up else 6.0)
		if _many(): at = turned_from.lerp(at, smoothstep(0.0, 1.0, (t - turned_at) / 0.3))
		return [m, at, 50 if reigning else 44, t, 1.0, up]
	return [m, _spot(m), _spot_size(), t + r.helpers.keys().find(m), 1.0, up] if beside == "" and _many() else []

## The moths that helped stay to the end. They play in the garden that brought the others home,
## and when those lose their way they sit with you on the brightest plants. The first one is number 0.
func _company_at(k := 0) -> Vector2:
	var since := t - ready_at + SETTLE
	if r.phase == "lost":
		var g := r.glows()
		var plots := range(25).filter(_glowing)
		plots.sort_custom(func(a, b): return g[a] > g[b] or (g[a] == g[b] and a < b))
		# Beside each other, if there are more moths than plants.
		return _seat(plots[k % plots.size()]) - Vector2(k / plots.size() * plot_size * 0.26, -sin(t * 1.6 + k) * 2)
	var a := since * 0.6 + 2.6 + k * 2.4
	var spot := board.get_center() + Vector2(sin(a) * 0.36, sin(a * 1.4 + k) * 0.34) * board.size
	return Vector2(size.x * (0.2 + 0.6 * fmod(k * 0.618, 1.0)), -90).lerp(spot, smoothstep(0.0, 2.2, since))

func _draw_info() -> void:
	var plot := _aim()
	var line := "%d seed%s left tonight" % [r.seeds_left, "" if r.seeds_left == 1 else "s"]
	var more := _moon_line()
	if more == "" and not data.seen.has("rich") and r.ground.contains(Rules.RICH): more = C.GROUND[Rules.RICH].text
	if more == "" and not data.seen.has("pot") and r.saved == "": more = "The pot can save one for later."
	var col := DIM
	if look > 0:
		_say_look()
		return
	if asked != "" and not _planning():
		var moth = C.MOTHS[asked]
		_say(moth.name, moth.text if r.can_help(asked) else "It rests until your next garden." if moth.help in Rules.ONCE else "It rests until tomorrow.", Art.MOTH[asked])
		return
	if r.can_help() and _beside() != "" and (_many() or (not data.seen.has(r.helper) and r.cells.any(func(c): return c != null))): more = C.MOTHS[r.helper].get("hint", C.MOTHS[r.helper].text)
	elif _many() and not data.seen.has("swarm") and r.cells.any(func(c): return c != null): more = "Tap your moths, and one will help."
	if _planning():
		var change: int = _planned(r.total) - r.total()
		line = "%+d glow" % change
		col = LEAF if change > 0 else ROSE if change < 0 else INK
		var there: String = "" if r.cells[plot] == null else "the wild " + C.PLANTS[r.prize].name if r.has_prize() and not _planned(r.has_prize) else "the plant that came along" if plot == r.home else _name_at(plot)
		if (picked == Rules.MOTH or _trading()) and r.help() == "rest": more = "Touches at its corners, not its sides."
		elif picked == Rules.MOTH and r.help() == "haunt":
			var stays: int = _planned(r.haunting.bind(plot)) - r.haunting(plot)
			more = "%s goes, %d glow stays.%s" % [there.left(1).to_upper() + there.substr(1), stays, "\nTap again." if armed >= 0 else ""]
		elif picked == Rules.MOTH and r.help() == "dig":
			if change == 0: line = "A pond here"
			more = ("Plants around it touch, for one seed." if there == "" else "%s goes, for one seed." % (there.left(1).to_upper() + there.substr(1))) + ("\nTap again." if armed >= 0 else "")
		elif picked == Rules.MOTH and r.help() == "shine": more = "This column glows double tonight.%s" % (" Tap again." if armed >= 0 else "")
		elif picked == Rules.MOTH and there == "": more = "%s: %s" % [C.PLANTS[_new_kind()].name, C.PLANTS[_new_kind()].text]
		elif _trading() and r.help() == "trade": more = "" if there == "" else "Trades places with %s." % there
		elif _trading() and r.help() == "tie": more = "These two touch, for one seed."
		elif _trading() and r.help() == "join": more = "%s grow as one, for one seed." % _planned(_name_at.bind(plot))
		elif _trading(): more = "A twin, for one seed." if there == "" else "A twin replaces %s, for one seed." % there
		elif there == "" and _planned(r.withering).size() > r.withering().size(): more = "The murkweed is closed in."
		else: more = "" if there == "" else "Replaces %s.%s" % [there, " Tap again." if armed >= 0 else ""]
	elif _lifting():
		line = {"tie": "Tie it to which plant?", "join": "Join it with which?"}.get(r.help(), "Where to?")
		more = ""
	elif touching and _over_pot(finger):
		line = "Save for later" if r.saved == "" else "The pot is full."
		more = ""
		col = INK if r.saved == "" else ROSE
	elif picked == Rules.MOTH:
		line = {"rest": "Which plant?", "haunt": "Which plant?", "shine": "Which column?", "choose": "Which kind?"}.get(r.help(), "Where to?")
		more = C.MOTHS[r.helper].text
		if chosen != "":
			line = C.PLANTS[chosen].name
			more = C.PLANTS[chosen].text
			col = Art.HUE[chosen].lightened(0.3)
	elif picked == Rules.POT or (armed >= 0 and r.cells[armed] != null):
		var kind: String = r.saved if picked == Rules.POT else r.cells[armed].k
		line = C.PLANTS[kind].name + (", +%d" % r.ripe if picked == Rules.POT and r.ripe > 0 else "")
		if picked < 0 and r.plants_in(armed).size() > 1:
			line = _name_at(armed)
			more = "\n".join(r.plants_in(armed).map(func(c): return C.PLANTS[c.k].text))
		elif picked < 0 and r.is_old(armed):
			line = "Old " + line
			more = C.PLANTS[kind].text + " It can't be dug up."
		elif picked < 0 and kind == r.prize:
			line = "Wild " + line
			more = C.PLANTS[kind].text + "\nKeep it to the end for its seeds."
		else: more = Road.traveler_text(kind) if r.comes_along(picked) or (armed >= 0 and armed == r.home) else C.PLANTS[kind].text
		col = Art.HUE[kind].lightened(0.3)
	elif _gathering():
		line = "Who helps?"
		more = "Tap one of your moths." if r.helpers.keys().all(r.can_help) else "The pale ones rest."
		col = INK
	elif r.home == Rules.IN_POT and picked < 0 and r.night == 1 and r.seeds_left == C.SEEDS_PER_NIGHT:
		line = "%s came along" % C.PLANTS[r.traveler].name
		more = "Plant it from the pot, tonight or later."
		col = INK
	elif (r.ground != Rules.PLAIN or not r.weeds().is_empty()) and picked < 0 and r.night == 1 and r.seeds_left == C.SEEDS_PER_NIGHT:
		line = C.PLACES[r.place].name
		more = Road.about(r.place)
		col = INK
	elif wisher != "" and picked < 0 and r.night == 1 and r.seeds_left >= C.SEEDS_PER_NIGHT - 1:
		line = "%s wishes for" % C.MOTHS[wisher].name
		more = C.MOTHS[wisher].wants
		col = Art.MOTH[wisher]
	elif r.has_prize() and picked < 0 and r.night == 1 and r.seeds_left >= C.SEEDS_PER_NIGHT - 2:
		line = "%s grows wild here" % C.PLANTS[r.prize].name
		more = "Keep it to the end, and its seeds are yours."
		col = Art.HUE[r.prize].lightened(0.3)
	elif data.played <= 1 and r.night == 1 and r.seeds_left == C.SEEDS_PER_NIGHT:
		line = "Drag a seed onto the garden." if picked < 0 else "Now tap a plot, or drag it there."
		more = ""
		col = INK
	elif _dawning() and dawn_gain != 0:
		line = "%+d glow overnight" % dawn_gain
		col = LEAF if dawn_gain > 0 else ROSE
	_say(line, more, col)

## What grows in a plot. Two that were joined have both names.
func _name_at(plot: int) -> String:
	var names := r.plants_in(plot).map(func(c): return C.PLANTS[c.k].name)
	return names[0] + " and another" if names.size() > 1 and names[0] == names[1] else " and ".join(names)

func _say_look() -> void:
	var m := r.moon_on(look)
	_say("Night %d: %s" % [look, C.MOONS[m].name], C.MOONS[m].text, Art.MOON[m])

## One line beside the pot, with smaller text under it.
func _say(line: String, more: String, col: Color) -> void:
	said = [line, more]
	var room := _info_room()
	_text(line, Vector2(room.get_center().x, room.get_center().y - (28 if more != "" else 0)), 32, col)
	# There is less room beside a moth. Two lines have to be enough.
	var px := 25
	while px > 19 and FONT.get_multiline_string_size(more, HORIZONTAL_ALIGNMENT_CENTER, room.size.x, px).y > FONT.get_height(px) * 2.5: px -= 1
	if more != "": _para(more, Rect2(room.position + Vector2(0, 43), Vector2(room.size.x, 50)), px)

func _draw_pot() -> void:
	var mid := pot.get_center().x
	var edge := SOIL_EDGE
	if picked == Rules.POT: edge = GOLD
	elif touching and _over_pot(finger): edge = GOLD if r.saved == "" else ROSE
	elif picked >= 0 and picked != Rules.MOTH and r.saved == "": edge = DIM
	_box(pot, PANEL if picked == Rules.POT else SOIL, 22, edge)
	if r.saved != "":
		Art.plant(self, r.saved, Vector2(mid, pot.position.y + 38), 34, sin(t))
		Art.pot(self, Vector2(mid, pot.position.y + 73), 23)
		# What a moth adds overnight counts once it has landed on the pot.
		var q := (t - helped_at) / FLIGHT if helped_on.has(Rules.IN_POT) else 9.0
		var ripe: int = r.ripe - (C.MOTHS[r.who("keep")].glow if q < 1 else 0)
		if ripe > 0: _text("+%d" % ripe, pot.position + Vector2(pot.size.x - 26, 24), 27 + int(16 * sin(clampf(q - 1, 0, 1) * PI)), LEAF)
	else:
		Art.pot(self, Vector2(mid, pot.position.y + 38), 28)
		_text("Save one", Vector2(mid, pot.position.y + 80), 23, INK if edge != SOIL_EDGE else DIM)

func _draw_card(i: int) -> void:
	var c := _card(i)
	var kind: String = r.offer[i]
	var p = C.PLANTS[kind]
	var on := picked == i
	if on: c.position.y -= 12
	_box(c, PANEL if on else SOIL, 26, GOLD if on else SOIL_EDGE)
	var four := r.offer.size() > 3
	Art.plant(self, kind, c.position + Vector2(c.size.x / 2, 66), 46, sin(t + i))
	_text(p.name, c.position + Vector2(c.size.x / 2, 132), 24 if four else 30, Art.HUE[kind].lightened(0.3))
	if wisher != "" and r.is_wished(wisher, kind): Art.friend(self, wisher, c.position + Vector2(32, 34), 17, t)
	# What a moth knows of the next seeds. After one was saved there are fewer cards, so the last shows what is left.
	var next := r.coming()
	var known := next.slice(i, next.size() if i == r.offer.size() - 1 else i + 1)
	for k in known.size():
		var spot := c.position + Vector2(c.size.x - 30 - k * 44, 32)
		Art.dot(self, spot, 21, Color(SKY, 0.8))
		Art.plant(self, known[k], spot, 17, 0)
	if r.home >= 0 and kind == r.traveler: _text("+%d" % C.TRAVELER.glow, c.position + Vector2(c.size.x - 32, 32 if known.is_empty() else 84), 28, LEAF)
	var side := maxf(10, (c.size.x - 270) / 2)
	# Four lines have to fit when there are four cards.
	_para(p.text, Rect2(c.position + Vector2(side, 142 if four else 152), Vector2(c.size.x - side * 2, 104)), 22 if four else 24, Color("c9cfe8"))

## All moths that help here. The moths themselves are in _friends, because they come flying to their tiles.
func _draw_gathered() -> void:
	var all := r.helpers.keys()
	var last := _columns() * 2 - 1
	for i in all.size():
		var c := _tile(i, _columns())
		_box(c, PANEL if asked == all[i] else SOIL, 22, GOLD if asked == all[i] else SOIL_EDGE)
		_text(C.MOTHS[all[i]].name, c.position + Vector2(c.size.x / 2, 104), 21 if _columns() < 7 else 19, Art.MOTH[all[i]] if r.can_help(all[i]) else DIM)
	_box(_tile(last, _columns()), PANEL, 22, SOIL_EDGE)
	_text("Back", _tile(last, _columns()).get_center(), 27)

## Every kind there is, small, because the line beside the pot says what the one that was tapped does.
func _draw_choice() -> void:
	for i in 10:
		var c := _tile(i)
		var kind: String = r.choices()[i] if i < 9 else ""
		var on := kind != "" and kind == chosen
		_box(c, PANEL if on or kind == "" else SOIL, 22, GOLD if on else SOIL_EDGE)
		if kind == "":
			_text("Back", c.get_center(), 27)
			continue
		Art.plant(self, kind, c.position + Vector2(c.size.x / 2, 48), 34, sin(t + i))
		var name: String = C.PLANTS[kind].name
		var fits := FONT.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x < c.size.x - 8
		_text(name, c.position + Vector2(c.size.x / 2, 104), 21 if fits else 19, Art.HUE[kind].lightened(0.3))
		if wisher != "" and r.is_wished(wisher, kind): Art.friend(self, wisher, c.position + Vector2(22, 24), 13, t)
		if r.home >= 0 and kind == r.traveler: _text("+%d" % C.TRAVELER.glow, c.position + Vector2(c.size.x - 22, 22), 23, LEAF)

func _veil() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(SKY, 0.9))
	areas = [[Rect2(Vector2.ZERO, size), func(): pass]]

func _draw_charm_choice() -> void:
	var aimed := _aimed_charms()
	if look > 0: _say_look()
	elif not aimed.is_empty():
		var gain: int = r.total_with.callv(aimed) - r.total()
		_say("%+d glow" % gain if gain > 0 else "Helps later", "Tap again to keep %s." % ("both" if aimed.size() > 1 else C.CHARMS[aimed[0]].name) if aimed.size() > 1 or not reigning else "And which other one?", LEAF if gain > 0 else INK)
	elif reigning: _say("Keep which two?", "%s rests after that." % C.MOTHS[r.who("reign")].name, Art.MOTH[r.who("reign")])
	elif r.can_reign() and not data.seen.has(r.who("reign")): _say("Keep one charm", "Or tap %s and keep two,\nonce a garden." % C.MOTHS[r.who("reign")].name, INK)
	elif _moon_line() != "": _say("Keep one charm", _moon_line(), INK)
	else:
		var fresh := r.choices(r.night + 1).filter(func(k): return not k in r.choices(r.night)).map(func(k): return C.PLANTS[k].name)
		_say("The moths found you", "Keep one charm." + ("" if fresh.is_empty() else " New seeds tomorrow: %s." % ", ".join(fresh)), INK)
	_draw_pot()
	if r.can_reign(): areas.append([_perch(), _reign])
	for i in r.charm_offer.size():
		var c := _card(i)
		areas.append([c, _tap_charm.bind(i)])
		var on := i in [charm_aim, charm_also]
		c.position.y += 320.0 * pow(_arriving(), 2.0) - (12 if on else 0)
		_box(c, PANEL, 26, GOLD if on else SOIL_EDGE)
		_text(C.CHARMS[r.charm_offer[i]].name, c.position + Vector2(c.size.x / 2, 48), 30, GOLD)
		_para(C.CHARMS[r.charm_offer[i]].text, Rect2(c.position + Vector2(12, 84), Vector2(c.size.x - 24, 170)), 26, INK)

## The garden stays, with a few words where the seeds were.
func _draw_end() -> void:
	var won := r.phase == "won"
	var level: String = C.DIFFICULTY[r.difficulty].name
	var lines := ["Your best garden on %s so far." % level] if new_best else []
	if r.place != "" and won:
		if new_light: lines = ["%s is lit." % C.PLACES[r.place].name]
		elif new_best: lines = ["%s has never been brighter." % C.PLACES[r.place].name]
		else: lines = ["%s has been brighter." % C.PLACES[r.place].name]
	elif won and r.ground != Rules.PLAIN: lines = ["%d glow, with a pond of your own." % r.last_glow]
	elif not won: lines.push_front("%d glow short on night %d." % [r.target() - r.last_glow, r.night])
	elif not new_best: lines = ["Your best on %s is %d glow." % [level, int(data.best.get(r.difficulty, {}).get("glow", r.last_glow))]]
	var title := ("The moths can rest here" if r.place != "" else "Every moth is home") if won else "The moths lost their way"
	if won and r.place == Road.last():
		var all := Road.found(data).size() == C.MOTHS.size()
		title = "Every moth is home" if all else "The moths are home"
		if new_light: lines = ["You grew enough light to guide them."]
		if not all: lines.append(Road.homecoming(data))
	if new_seeds != "":
		title = "You found %s" % C.PLANTS[new_seeds].name
		lines.push_front("You kept it to the end, and its seeds are yours.")
	if new_friend != "":
		var moth = C.MOTHS[new_friend]
		title = "%s flies with you now" % moth.name
		lines = ["It wished for %s." % moth.wants] + _split(moth.text, 31, size.x - 60) + (["And the seeds of the wild %s are yours." % C.PLANTS[new_seeds].name] if new_seeds != "" else ["Choose on the map who flies along."] if data.moths.size() > 1 else lines if new_light else [])
	var seen := 1.0 - _arriving()
	var at := Vector2(size.x / 2, (board.end.y + bottom - 110) / 2.0 - 22 * lines.size())
	_text(title, at, 54, Color(INK, seen))
	for i in lines.size(): _text(lines[i], at + Vector2(0, 58 + i * 42), 31, Color(DIM, seen))
	if new_friend != "":
		# It comes down from the sky and flies around in the garden it wished for.
		var since := t - ready_at + SETTLE
		var a := since * 0.7
		var spot := board.get_center() + Vector2(sin(a) * 0.32, sin(a * 1.6) * 0.3) * board.size
		Art.friend(self, new_friend, Vector2(size.x * 0.5, -90).lerp(spot, smoothstep(0.3, 2.4, since)), 66, t)
	if new_seeds != "":
		# They rise from the plant that was kept, and come down to you.
		var from := _in_plot(range(25).filter(func(i): return r.grows(new_seeds, i))[0], 0.5, 0.3)
		for i in 9:
			var q := clampf((t - ready_at - i * 0.14) / 1.6, 0, 1)
			var way := from.lerp(at + Vector2((i - 4) * 60, 0), q * q) + Vector2(sin(i * 2.4 + q * 5.0) * 34, -170) * sin(q * PI)
			if q > 0 and q < 1: Art.spark(self, way, 13, Color(Art.HUE[new_seeds].lightened(0.35), minf(1.0, 3.0 * sin(q * PI))))
	var y := bottom - 110 + 320.0 * pow(_arriving(), 2.0)
	var go := Rect2(206, y, size.x - 228, 110)
	_menu_button(y)
	if r.place == "": _button(go, "Plant a new garden", _new_run, true, 40)
	elif won: _button(go, "Follow the road", _to_road, true, 40)
	else: _button(go, "Try again", _new_run.bind(r.place, r.traveler), true, 40)

func _draw_charm_list() -> void:
	_veil()
	var mid := size.x / 2
	_text("Your charms", Vector2(mid, top + 60), 50)
	if r.charms.is_empty(): _text("You earn one after each night.", Vector2(mid, top + 150), 30, DIM)
	for i in r.charms.size():
		var c = C.CHARMS[r.charms[i]]
		_text(c.name, Vector2(mid, top + 150 + i * 130), 34, GOLD)
		_para(c.text, Rect2(40, top + 172 + i * 130, size.x - 80, 80), 27, INK)
	_button(Rect2(60, bottom - 130, size.x - 120, 100), "Back to the garden", func(): overlay = "", true, 36)
