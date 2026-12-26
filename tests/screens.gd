extends SceneTree
## Plays through the real screen with real touches and saves pictures.
## Usage: xvfb-run godot --fixed-fps 60 -s tests/screens.gd --resolution 540x1170 -- outdir
## Drawing takes nearly all the time without a graphics card, so only what is looked at is drawn, see look.
## --fixed-fps 60 makes every frame 1/60 s for the game, so it needn't wait in between.
const Save := preload("res://game/save.gd")
const Packs := preload("res://boot/packs.gd")
var out := "build/shots"
var game: Control
var bad := 0
var done := false
var pic: Image                 # What was drawn last.
var busiest := [0, ""]         # The most draw calls of all pictures, and which one it was.
var mark := "Screen test %d at %s" % [OS.get_process_id(), Time.get_datetime_string_from_system()]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	FileAccess.open(out + "/.gdignore", FileAccess.WRITE).close()
	for f in ["user://garden.json", "user://garden.json.bak"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	print(mark)
	seed(1)
	RenderingServer.render_loop_enabled = false
	_go.call_deferred()
	_watch.call_deferred()

## A script error stops a function but not the program, and leaves nothing behind but a line in Godot's log.
## Returns that line, or "" if there was none. Another Godot that starts meanwhile renames the log, so look for the mark.
func error() -> String:
	for f in DirAccess.get_files_at("user://logs"):
		var log := FileAccess.get_file_as_string("user://logs/" + f)
		if log.contains(mark): return "" if not log.contains("ERROR:") else log.substr(log.find("ERROR:")).left(300)
	return "The log of this test is gone. Run it again, and start no other Godot meanwhile."

## Ends the test soon after an error, because whatever waits for the function that was stopped waits for ever.
func _watch() -> void:
	while error() == "" and Time.get_ticks_msec() < 300000: await create_timer(1.0).timeout
	print("FAIL " + (error() if error() != "" else "the screen test never finished"))
	quit(1)

## The game can close itself, and that would look like a test that went well.
func _finalize() -> void:
	if not done:
		print("FAIL the test ended too early")
		quit(1)

## Draws the screen as it is now, and returns how many draw calls that took.
func look() -> int:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	pic = root.get_texture().get_image()
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

## The color at a spot on the screen, when it was drawn last.
func color(at: Vector2) -> Color:
	return pic.get_pixelv(at * pic.get_width() / game.size.x)

func shot(name: String) -> void:
	for i in 3: await process_frame
	busiest = [[await look(), name], busiest].max()
	pic.save_png("%s/%s.png" % [out, name])

func ensure(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: bad += 1

func touch(from: Vector2, to: Vector2 = Vector2.INF) -> void:
	if to == Vector2.INF: to = from
	game._down(from)
	await process_frame
	if from != to:
		for i in 4:
			game._drag(from.lerp(to, (i + 1) / 4.0))
			await process_frame
	game._up(to)
	await process_frame

func plot(i: int) -> Vector2:
	return game.board.position + (Vector2(i % 5, i / 5) + Vector2(0.5, 0.5)) * game.plot_size

func press(label_index: int) -> void:
	game.queue_redraw()
	await process_frame
	await process_frame
	await touch(game.areas[label_index][0].get_center())

## Taps fast through dusk, where a charm card is about to appear, and for a moment after.
func hurry(clock: float, when: String) -> void:
	game._to_menu()
	game.t = clock
	game._new_run()
	game.r.start(5, "gentle")
	for i in 6: game.r.cells[i] = {"k": "candle", "age": 0, "bonus": 5}
	game.r.seeds_left = 1
	game.picked = 0
	game._plant(12)
	var card := Vector2(360, game.bottom - 131)
	var stop := clock + 8.0
	while game.t < stop:
		await touch(card)
		await create_timer(0.1).timeout
		if game.r.phase != "dusk": stop = minf(stop, game.t + 0.4)
	ensure(game.r.phase == "charm" and game.charm_aim < 0, "impatient taps end dusk but pick no charm, " + when)
	await create_timer(game.SETTLE).timeout
	var want: String = game.r.charm_offer[1]
	await touch(card)
	ensure(game._card(1).has_point(card), "those taps were on the middle charm")
	ensure(game.r.charms.is_empty() and game._aimed_charms() == [want], "a tap after that shows what a charm would do")
	await touch(plot(3))
	ensure(game.r.charms.is_empty(), "touching the garden meanwhile keeps nothing")
	await touch(game._card(2).get_center())
	await touch(card)
	ensure(game.r.charms.is_empty() and game._aimed_charms() == [want], "looking at another charm keeps nothing")
	await touch(card)
	ensure(game.r.charms == [want] and game.r.night == 2 and game._aimed_charms() == [], "a second tap keeps it")

## Moons: seen from afar, the night before, and on the night itself.
func moons() -> void:
	var g: Object = game.r
	g.start(8, "gentle")
	g.moons = ["", "", "", "harvest", "", "", "wide"]
	g.night = 3
	for i in [0, 2, 6, 8, 12, 14, 16, 18, 22]: g.cells[i] = {"k": ["hermit", "huddle", "lantern"][i % 3], "age": 1, "bonus": 6}
	g.seeds_left = 1
	g.offer = ["candle", "hermit", "gossip"]
	game._enter()
	var far := Vector2(game.size.x / 2 + 126, game.top + 33)
	await touch(far)
	ensure(game.look == 7 and game._glows_ahead() == g.glows_on(7) and g.glows_on(7) != g.glows(), "tapping a later moon tries it on the garden")
	await create_timer(1.0).timeout
	ensure(int(round(game.shown_glow)) == g.total_on(7), "the total goes along")
	await shot("16_moon_looked_at")
	await touch(game._card(0).get_center())
	ensure(game.look == 0 and game.picked == 0 and game._glows_ahead() == g.glows(), "the next touch goes on with the game")
	await touch(plot(4))
	await create_timer(4.5).timeout
	ensure(g.phase == "charm" and g.moon() == "harvest", "tomorrow's moon comes up after dusk")
	await shot("17_moon_tomorrow")
	await touch(game._card(1).get_center())
	await touch(game._card(1).get_center())
	g.offer = ["candle", "hermit", "gossip"]
	await touch(game._card(0).get_center(), plot(24) + Vector2(0, game.DRAG_LIFT))
	ensure(g.night == 4 and g.glows()[24] >= 8 and g.glows()[24] % 2 == 0, "a plant glows double on its first night")
	await create_timer(1.0).timeout
	await shot("18_harvest_moon")
	g.moons[3] = "beam"
	g.beam = 1
	await create_timer(1.5).timeout
	await shot("19_moonbeam")
	ensure(color(plot(1)).get_luminance() > color(plot(3)).get_luminance() + 0.1, "the moonbeam can be seen on its plots")

## A tap on the big button at the bottom of the map or the end screen.
func press_go() -> void:
	await touch(Vector2(game.size.x * 0.6, game.bottom - 55))

## Plants the last seed of a garden with plenty of glow, or with none, and waits for the end.
func end_garden(win: bool) -> void:
	game.r.night = 7
	for i in 25:
		if win and i != 12 and game.r.can_grow(i) and (game.r.prize == "" or not game.r.grows(game.r.prize, i)): game.r.cells[i] = {"k": game.C.PLANTS.keys()[(i * 4 + i / 5) % 9], "age": 0, "bonus": 20}
	game.r.seeds_left = 1
	game.picked = 0
	game._plant(range(25).filter(func(i): return game.r.can_grow(i))[-1])
	while game.r.phase == "dusk": await touch(Vector2(360, game.top + 180))
	await create_timer(game.SETTLE + 0.2).timeout

## The middle of a plot in the garden to choose a plant from. Its touch areas come first, one for each plant.
func packed(i: int) -> Vector2:
	var first: Rect2 = game.areas[0][0]
	return first.get_center() + Vector2(i % 5, i / 5) * first.size

## How bright the land around a place is: the brightest point at each spot where a plant can grow.
## The middle one of them counts, because moths fly past some.
func land(place: String) -> float:
	await look()
	var found := []
	for w in game.Road.wild(game)[place]:
		var most := 0.0
		for i in 81: most = maxf(most, color(w[0] + Vector2(i % 9 - 4, i / 9 - 4) * 4 + Vector2(0, game.map_y)).get_luminance())
		found.append(most)
	found.sort()
	return found[found.size() / 2]

## Is there room for wild plants around every place, and are they out of the way of beds, names, roads and the house?
func wild_room() -> String:
	var wrong := ""
	var all := []
	for p in game.C.PLACES:
		var spots: Array = game.Road.wild(game)[p].map(func(w): return w[0])
		if spots.size() < 4: wrong += "only %d around %s. " % [spots.size(), p]
		all += spots
	for i in all.size():
		if all[i].distance_to(game.Road._house(game)) < game.Road._side(game) * 0.5 + 16: wrong += "one on the house. "
		for k in i:
			if all[i].distance_to(all[k]) < 32: wrong += "two at %s. " % all[i]
		for p in game.C.PLACES:
			var at: Vector2 = game.Road.spot(game, p) - Vector2(0, game.map_y)
			var off: Vector2 = (all[i] - at).abs() - Vector2.ONE * game.Road._side(game) / 2
			if maxf(off.x, off.y) < 20 or game.Road._name_box(game, p).grow(16).has_point(all[i]): wrong += "one on %s. " % p
			for q in game.C.PLACES[p].to:
				var to: Vector2 = game.Road.spot(game, q) - Vector2(0, game.map_y)
				for n in 40:
					if game.Road._bend(at, to, n / 39.0).distance_to(all[i]) < 24: wrong += "one on the road to %s. " % q
	return wrong.left(90)

## The road: from the menu to the first place, its light, the next place and its water.
func road() -> void:
	game._to_menu()
	game.data.run = {}
	game.data.road = {}
	await press(0)
	ensure(game.screen == "road" and game.place == "meadow", "the menu leads to the road, and it to the first place")
	await shot("20_road_start")
	var wrong := wild_room()
	ensure(wrong == "", "wild plants have room around every place " + wrong)
	await touch(game.Road.spot(game, "ford"))
	ensure(game.place == "meadow", "places further on can't be looked at yet")
	await press_go()
	ensure(game.screen == "play" and game.r.place == "meadow", "the button starts a garden there")
	await end_garden(true)
	ensure(game.r.phase == "won" and game.new_light and game.Save.read().road.has("meadow"), "a finished garden lights the place and is kept")
	await shot("21_place_lit")
	await press_go()
	ensure(game.screen == "road" and game.Road.walking(game), "from there the moths follow the road")
	await create_timer(0.7).timeout
	await shot("22_moths_on_the_way")
	var dark: float = await land("meadow")
	ensure(dark < 0.35, "the land is dark until they arrive (%.2f)" % dark)
	await create_timer(1.6).timeout
	ensure(not game.Road.walking(game) and game.place == "wall", "they arrive, and the next place is chosen")
	await touch(game.Road.spot(game, "pond"))
	ensure(game.place == "pond", "at a fork, a tap chooses the other way")
	await create_timer(0.8).timeout
	await shot("23_road_fork")
	var light: float = await land("meadow")
	ensure(light > 0.5 and await land("pond") < 0.35, "then what grew there spreads into the land, and only there (%.2f)" % light)
	await press_go()
	ensure(game.screen == "pack" and game.r.place == "meadow", "before setting out, something can come along")
	await press_go()
	ensure(game.screen == "pack", "there is no setting out without it")
	await shot("27_pack")
	await touch(packed(12))
	ensure(game.along_at < 0, "a bare plot can't be chosen")
	await touch(packed(3))
	await touch(packed(9))
	ensure(game.along_at == 9, "a tap chooses a plant, and another tap another one")
	await shot("28_pack_chosen")
	game._back()
	ensure(game.screen == "road" and game.place == "pond", "back leads to the map")
	await press_go()
	await touch(packed(9))
	var came: String = game.data.road.meadow.cells[9]
	await press_go()
	ensure(game.screen == "play" and game.r.saved == came and game.r.comes_along(9), "it waits in the pot of the next garden")
	ensure(game.r.place == "pond" and not game.r.can_grow(12), "the pond is in its garden")
	await touch(plot(12))
	ensure(game.note_text == game.C.GROUND["o"].text, "tapping the water says what it does")
	await shot("24_pond")
	var left: int = game.r.seeds_left
	await touch(game._card(0).get_center())
	await touch(plot(7))
	await touch(game._card(1).get_center(), plot(12) + Vector2(0, game.DRAG_LIFT))
	ensure(game.r.seeds_left == left and game.r.cells[7] == null and game.r.cells[12] == null, "nothing can be planted in it")
	game._down(game._card(1).get_center())
	for i in 4: game._drag(game._card(1).get_center().lerp(plot(12) + Vector2(0, game.DRAG_LIFT), (i + 1) / 4.0))
	ensure(game._carrying() and game.hover == -1 and game._glows_ahead() == game.r.glows(), "nor does a seed held over it promise anything")
	game._up(plot(12) + Vector2(0, game.DRAG_LIFT))
	for i in [6, 8, 11]: game.r.cells[i] = {"k": "huddle", "age": 0, "bonus": 0}
	game.r.offer[0] = "huddle"
	game.r.saved = ""
	game.r.home = -1
	await touch(game._card(0).get_center())
	game._down(plot(17))
	ensure(game._glows_ahead()[17] == 7 and game._glows_ahead()[8] == 7, "a seed at the shore touches everything around the pond")
	await shot("25_shore")
	game._up(plot(17))
	# A garden in progress is only replaced after a second tap, here too.
	game._to_menu()
	await press(1)
	ensure(game.screen == "road" and game.place == "pond", "the road shows where the garden in progress is")
	await press_go()
	ensure(game.screen == "play" and game.r.cells[17] != null, "and goes on with it")
	game._to_menu()
	game._to_road()
	await touch(game.Road.spot(game, "wall"))
	await press_go()
	ensure(game.screen == "road" and game.data.run.place == "pond", "one tap at another place keeps it")
	await press_go()
	ensure(game.screen == "pack" and game.data.run.place == "pond", "a second tap goes on to choose a plant, and still keeps it")
	await touch(packed(0))
	came = game.data.road.meadow.cells[0]
	await press_go()
	ensure(game.r.place == "wall" and game.r.night == 1, "setting out leaves it for the new one")
	# Plant what came along by dragging it from the pot, then one more of its kind.
	await touch(game.pot.get_center(), plot(8) + Vector2(0, game.DRAG_LIFT))
	ensure(game.r.home == 8 and game.r.cells[8].k == came, "what came along can be planted from the pot")
	game.r.offer[0] = came
	await touch(game._card(0).get_center())
	game._down(plot(13))
	var plain: int = game.r.glows_after(came, 13)[13]
	game.r.home = -1
	ensure(plain == game.r.glows_after(came, 13)[13] + game.C.TRAVELER.glow, "and another of its kind glows more")
	game.r.home = 8
	await create_timer(0.6).timeout
	await shot("29_came_along")
	game._up(plot(13))
	await touch(plot(8))
	ensure(game.armed == 8, "a tap on it says what it does")
	await shot("30_came_along_tapped")
	await touch(game._card(1).get_center())
	await touch(plot(8))
	ensure(game.armed == 8 and game.r.home == 8 and game._glows_ahead()[13] == game.r.glows()[13] - game.C.TRAVELER.glow, "replacing it shows the loss and asks first")
	await shot("31_came_along_replaced")
	await end_garden(false)
	ensure(game.r.phase == "lost" and not game.data.road.has("wall"), "a lost garden lights nothing")
	await press_go()
	ensure(game.r.place == "wall" and game.r.phase == "plant" and game.r.saved == came, "and can be tried again with the same plant")
	await far_road()
	# The whole road, lit.
	light_road(game.C.PLACES.size())
	game._to_road()
	ensure(game.place == "home", "with every place lit, the moths rest at the last")
	await shot("26_road_lit")
	var most := 0
	for i in 8:
		game.map_y = game.Road.reach(game) * i / 7.0
		for k in 3: await process_frame
		most = maxi(most, await look())
	ensure(most < 300, "the map stays light for old phones (%d draw calls)" % most)
	game._back()
	ensure(game.screen == "menu", "back leads to the menu")

## A garden with a moth along, three plants in it, on the second night.
func with_moth(moth: String, where := "meadow") -> Object:
	game.data.moths = [moth]
	game.data.helper = moth
	game.data.seen.erase(moth)
	game.data.level = "gentle"
	game._new_run(where)
	var g: Object = game.r
	g.moons = []
	g.cells[7] = {"k": "hermit", "age": 1, "bonus": 0}
	g.cells[12] = {"k": "huddle", "age": 0, "bonus": 0}
	g.cells[11] = {"k": "candle", "age": 0, "bonus": 0}
	g.night = 2
	g.offer = ["wall", "candle", "elder"]
	return g

## Moths: a wish on the map, how close a garden is to it, the moth that then flies along, and what it does.
func moths() -> void:
	game.data.run = {}
	game.data.road = {}
	game.data.level = "gentle"
	game.data.moths = []
	game.data.helper = ""
	game.screen = "menu"
	# Before a first garden is finished there is enough to learn.
	game.data.won = 0
	game._to_road()
	await process_frame
	await process_frame
	ensure(not game.areas.any(func(a): return a[1] == game._to_moths), "the first map shows no moths")
	await press_go()
	ensure(game.r.place == "meadow" and game.wisher == "", "nor does the first garden")
	await end_garden(true)
	ensure(game.r.phase == "won" and game.new_friend == "" and game.wisher == "", "and nothing is said of a wish that didn't come true in it")
	game.data.won = 0
	game._new_run("meadow")
	game.r.cells[12] = {"k": "lantern", "age": 0, "bonus": 0}
	await end_garden(true)
	ensure(game.new_friend == "magpie" and game.wisher == "", "but one that did come true counts, as a surprise")
	game.data.moths = []
	game.data.helper = ""
	game.data.road = {}
	game.screen = "menu"
	game._to_road()
	await shot("40_wish_on_map")
	await press_go()
	var g: Object = game.r
	ensure(g.place == "meadow" and g.helper == "" and game.wisher == "magpie", "then a moth waits at the first place")
	g.moons = []
	await shot("50_wish_first_said")
	g.night = 4
	for i in 7: g.cells[[0, 1, 2, 5, 6, 10, 13][i]] = {"k": game.C.PLANTS.keys()[i], "age": 0, "bonus": 0}
	g.offer = ["mirror", "candle", "elder"]
	await touch(Vector2(game.size.x * 0.44, game.top + 112))
	ensure(game.note_text == "Magpie wishes for all nine kinds.", "a tap on the counter says what it wishes for")
	game.note_until = 0.0
	var wants: Callable = g.wished.bind("magpie")
	ensure(wants.call() == 7 and g.is_wished("magpie", "elder") and not g.is_wished("magpie", "candle"), "it counts the kinds, and knows which seeds are missing")
	await touch(game._card(0).get_center())
	game._down(plot(12))
	ensure(game._planned(wants) == 8, "a seed held over the garden counts already")
	await shot("41_wish_counted")
	game._up(plot(12))
	g.offer = ["mirror", "candle", "elder"]
	await touch(game._card(1).get_center())
	await touch(plot(12))
	ensure(game._planned(wants) == 7, "so does losing the last of a kind")
	g.offer = ["candle"]
	await end_garden(true)
	ensure(g.phase == "won" and wants.call() == 8 and game.new_friend == "" and game.data.moths == [], "eight kinds are not enough")
	game._new_run("meadow")
	g = game.r
	g.cells[12] = {"k": "lantern", "age": 0, "bonus": 0}
	await end_garden(true)
	ensure(g.phase == "won" and game.new_friend == "magpie" and game.Save.read().moths == ["magpie"] and game.Save.read().helper == "magpie", "all nine kinds, and the moth flies along and is kept")
	await create_timer(2.0).timeout
	await shot("42_wish_granted")
	await press_go()
	await create_timer(2.0).timeout
	await touch(game.Road.spot(game, "meadow"))
	await shot("43_wish_on_map_granted")
	await trade()
	await rest()
	await sow()
	await old_wishes()
	await placed_wishes()
	await tell()
	await bring()
	await keep()
	await shine()
	await haunt()
	await tie()
	await choose()
	await join()
	await dig()
	await reign()
	await overnight()
	await company()
	await choose_moth()

## Magpie: two plants trade places.
func trade() -> void:
	var g := with_moth("magpie")
	ensure(g.helper == "magpie" and game.wisher == "", "it comes along to the next garden, and wishes for nothing more")
	await create_timer(0.5).timeout
	await shot("44_moth_helps")
	var near_edge := Vector2(game.plot_size * 0.4, 0)
	await touch(plot(7) + near_edge, plot(7) + near_edge * 1.5)
	ensure(game._plot_at(plot(7) + near_edge * 1.5) == 8 and g.can_help() and g.cells[7].k == "hermit", "a shaky tap at the edge of a plant moves nothing")
	await touch(plot(7))
	ensure(game.armed == 7 and g.can_help(), "a tap on a plant still says what it does")
	game._down(plot(7))
	game._drag(plot(9))
	ensure(game._trading(), "a longer way would move it")
	game._back()
	game._up(plot(9))
	ensure(game.screen == "menu" and g.can_help(), "but not if the garden is left meanwhile")
	game.screen = "play"
	await touch(plot(7), plot(7) + Vector2(0, -game.plot_size * 3))
	ensure(g.can_help() and g.cells[7].k == "hermit", "nor does dragging it out of the garden")
	await touch(game._card(0).get_center())
	await touch(plot(7), plot(3))
	ensure(g.can_help() and g.cells[3].k == "wall", "with a seed in hand, the garden is for that seed")
	await touch(game._card(0).get_center())
	await touch(game._perch().get_center())
	ensure(game.asked != "" and game.picked < 0, "a tap on the moth says what it does and puts the seed back")
	await shot("45_moth_asked")
	g = with_moth("magpie")
	var before: int = g.total()
	for far in [0, 1]:
		# First onto another plant, then on to a bare plot.
		var to: Vector2 = plot([12, 24][far])
		if far == 0: game._down(plot(7))
		for i in 5: game._drag(plot(7).lerp(to, (i + 1) / 5.0))
		await create_timer(0.3).timeout
		await shot(["46_trade_shown", "47_move_shown"][far])
	var said: Array = game._glows_ahead()
	ensure(said[24] == 9 and said[7] == 0 and g.total() == before and g.cells[7].k == "hermit", "the numbers show it before the thumb lets go")
	game._drag(plot(12))
	said = game._glows_ahead()
	game._up(plot(12))
	ensure(g.cells[12].k == "hermit" and g.cells[7].k == "huddle" and said == g.glows() and g.seeds_left == game.C.SEEDS_PER_NIGHT, "letting go makes two plants trade places, for no seed")
	await create_timer(0.5).timeout
	await shot("48_moth_flies")
	await touch(plot(12), plot(24))
	ensure(g.cells[12].k == "hermit" and g.cells[24] == null, "that works once a night")
	await create_timer(1.2).timeout
	await touch(game._perch().get_center())
	await shot("49_moth_rests")
	g.phase = "charm"
	g.charm_offer = ["harmony"]
	g.pick_charm(0)
	game._to_menu()
	game._continue()
	g = game.r
	await touch(plot(12), plot(24))
	ensure(g.night == 3 and g.cells[24] != null and g.cells[24].k == "hermit" and g.cells[12] == null, "and again the next night, also after closing the game")

## Brick: waits at the Fallen Wall for a garden without twins, and then rests on a plant.
func rest() -> void:
	game.data.moths = ["magpie"]
	game._new_run("wall")
	var g: Object = game.r
	ensure(game.wisher == "brick" and g.helper == "magpie", "another moth waits at the next place")
	g.moons = []
	g.night = 7
	for i in 25:
		if g.can_grow(i) and i != 24: g.cells[i] = {"k": game.C.PLANTS.keys()[(i % 5 + i / 5 * 2) % 5], "age": 0, "bonus": 20}
	g.cells[1] = {"k": g.cells[0].k, "age": 0, "bonus": 20}
	g.offer = ["wall", "candle", "elder"]
	ensure(g.wished("brick") == 18 and g.twins() == [[0, 1]], "a bare plot and two twins are missing from its wish")
	await touch(Vector2(game.size.x * 0.44, game.top + 112))
	await shot("51_no_twins")
	game.note_until = 0.0
	g.cells[1] = {"k": "gossip", "age": 0, "bonus": 20}
	g.offer[2] = "gossip"
	g.seeds_left = 1
	await touch(game._card(2).get_center(), plot(24) + Vector2(0, game.DRAG_LIFT))
	while g.phase == "dusk": await touch(Vector2(360, game.top + 180))
	await create_timer(game.SETTLE + 2.2).timeout
	ensure(g.phase == "won" and game.new_friend == "brick" and game.data.moths == ["magpie", "brick"] and game.data.helper == "brick", "a full garden without twins, and it flies along instead")
	await shot("52_second_moth")
	g = with_moth("brick")
	await create_timer(0.4).timeout
	await shot("53_brick_waits")
	await touch(game._perch().get_center())
	ensure(game.picked == 8 and g.rests == -1, "a tap picks the moth up like a seed")
	await shot("54_brick_asked")
	game._down(plot(3))
	ensure(game._glows_ahead() == g.glows() and not game._planning(), "held over a bare plot it promises nothing")
	game._up(plot(3))
	ensure(g.rests == -1 and g.cells[3] == null and game.picked == 8, "it needs a plant to rest on")
	await touch(game._perch().get_center(), game.pot.get_center())
	ensure(g.saved == "" and g.offer.size() == 3 and game.note_until == 0.0, "and the pot has nothing to do with it")
	game._down(plot(12))
	var said: Array = game._glows_ahead()
	await shot("55_brick_shown")
	ensure(said[12] == 1 and said[7] == 9 and g.rests == -1, "held over a plant, the numbers show what it would do")
	game._up(plot(12))
	ensure(g.rests == 12 and g.glows() == said and game.picked < 0 and g.seeds_left == game.C.SEEDS_PER_NIGHT, "letting go makes them true, for no seed")
	await create_timer(0.6).timeout
	await shot("56_brick_rests")
	await touch(plot(12))
	ensure(game.armed == 12 and g.rests == 12, "a tap on its plant still says what that does")
	await touch(plot(7), plot(3))
	ensure(g.cells[7].k == "hermit" and g.rests == 12, "the other plants stay where they are")
	game._down(plot(12))
	for i in 5: game._drag(plot(12).lerp(plot(7), (i + 1) / 5.0))
	await create_timer(0.2).timeout
	ensure(game._glows_ahead() == g.if_sent(7, g.glows), "it can be dragged on from there")
	await shot("57_brick_moves")
	game._up(plot(7))
	ensure(g.rests == 7, "and rests on the next plant")
	await touch(game._perch().get_center(), plot(11) + Vector2(0, game.DRAG_LIFT))
	ensure(g.rests == 11, "it can also be called from its place beside the pot")
	game._down(game._perch().get_center() - Vector2(16, 10))
	game._drag(game._perch().get_center() + Vector2(16, 10))
	ensure(not game._carrying(), "a shaky tap there is no drag")
	game._up(game._perch().get_center() + Vector2(16, 10))
	ensure(game.picked == 8 and g.rests == 11, "and only picks it up")
	await touch(game._card(0).get_center(), plot(13) + Vector2(0, game.DRAG_LIFT))
	ensure(g.cells[13].k == "wall" and g.rests == 11, "seeds are planted as ever")
	game._to_menu()
	game._continue()
	ensure(game.r.rests == 11, "closing the game leaves it where it was")
	await end_garden(true)
	ensure(game.r.phase == "won", "and a garden can be finished with it")
	await shot("58_brick_at_the_end")

## Drinker: grows a twin for a seed.
func sow() -> void:
	var g := with_moth("drinker", "pond")
	g.cells = range(25).map(g.old_plant)
	g.cells[13] = {"k": "elder", "age": 4, "bonus": 0}
	g.cells[11] = {"k": "huddle", "age": 0, "bonus": 0}
	ensure(game.wisher == "", "its place has no more wishes")
	await create_timer(0.4).timeout
	await shot("59_drinker")
	game._down(plot(13))
	for i in 5: game._drag(plot(13).lerp(plot(16), (i + 1) / 5.0))
	await create_timer(0.3).timeout
	var said: Array = game._glows_ahead()
	ensure(said[16] == 11 and said[13] == 11 and g.cells[16] == null, "a plant held over another plot shows its twin there")
	await shot("60_twin_shown")
	game._up(plot(16))
	ensure(g.cells[16].k == "elder" and g.cells[13].k == "elder" and g.glows() == said and g.seeds_left == game.C.SEEDS_PER_NIGHT - 1, "letting go grows it, and takes a seed")
	await create_timer(0.7).timeout
	await shot("61_twin_grown")
	await touch(plot(13), plot(18))
	ensure(g.cells[18] == null, "only once a night")
	g.helpers[g.helper] = 0
	g.seeds_left = 1
	await touch(plot(13), plot(18))
	ensure(g.cells[18] != null and g.phase == "dusk" and game.dusk_at > 0, "with the last seed, dusk falls")
	while g.phase == "dusk": await touch(Vector2(360, game.top + 180))
	await create_timer(game.SETTLE + 0.2).timeout

## Wishes for plants from certain nights mark the plants that count.
func old_wishes() -> void:
	# Blocks of one kind, for the third.
	game.data.moths = []
	game.data.helper = ""
	game._new_run("bells")
	for i in 25:
		if game.r.can_grow(i) and i % 5 < 4: game.r.cells[i] = {"k": ["choir", "choir", "candle", "candle", "elder"][i / 5], "age": 0, "bonus": 0}
	ensure(game.wisher == "truelove" and game.r.wished("truelove") == 19, "Truelove counts the plants with a twin beside them (%d)" % game.r.wished("truelove"))
	game.r.night = 5
	game.r.offer = ["choir", "candle", "gossip"]
	await touch(game._card(0).get_center())
	game._down(plot(9))
	await create_timer(0.3).timeout
	ensure(game._planned(game.r.wished.bind("truelove")) == 20, "and a seed beside one of its kind is one more")
	await shot("104_twins_wished")
	game._up(plot(9))
	for who in ["footman", "luna"]:
		game.data.moths = ["magpie"]
		game.data.helper = ""
		game._new_run(game.C.MOTHS[who].place)
		var g: Object = game.r
		ensure(game.wisher == who, "%s waits at its place" % who)
		g.moons = ["", "", "", "harvest", "", "", "wide"]
		g.night = 7
		for i in 25:
			if g.can_grow(i) and i != 24 and i != 23: g.cells[i] = {"k": game.C.PLANTS.keys()[i % 9], "age": 0, "bonus": 30}
		var old := [5, 9, 15, 19, 16]
		for i in old: g.cells[i].age = 5
		if who == "luna":
			for i in 25:
				if g.cells[i] != null and i >= 10 and not i in old: g.cells[i].age = 2
		g.offer = ["wall", "candle", "elder"]
		var count: int = g.wished(who)
		ensure(count == 5, "%d plants count for it" % count)
		await shot("71_first_nights" if who == "footman" else "72_moon_nights")
		await touch(game._card(0).get_center())
		await touch(plot(5))
		ensure(game.armed == 5 and game._planned(g.wished.bind(who)) == count - 1 + int(who == "luna") * 2, "the counter says what replacing one would do")
	game.picked = -1
	game.data.moths = []

## Wishes for plants of one kind in certain plots mark those that count, and the seeds that would bring them closer.
func placed_wishes() -> void:
	game.data.moths = []
	game.data.helper = ""
	game._new_run("court")
	var g: Object = game.r
	g.moons = []
	g.night = 4
	for i in [0, 4, 20]: g.cells[i] = {"k": "wall", "age": 0, "bonus": 0}
	for i in [1, 2, 3]: g.cells[i] = {"k": "candle", "age": 0, "bonus": 0}
	g.cells[24] = {"k": "candle", "age": 0, "bonus": 0}
	g.offer = ["wall", "candle", "elder"]
	ensure(game.wisher == "alchymist" and g.wished("alchymist") == 3 and g.is_wished("alchymist", "wall") and not g.is_wished("alchymist", "candle"), "Alchymist counts the corners of one kind")
	await touch(game._card(0).get_center())
	await touch(plot(24))
	ensure(game._planned(g.wished.bind("alchymist")) == 4, "and a seed for the last one is tried")
	await shot("118_corners_wished")
	await touch(plot(24))
	ensure(g.grants("alchymist"), "all four grant the wish")
	game._new_run("gate")
	g = game.r
	g.moons = []
	g.night = 4
	for i in [5, 6, 8]: g.cells[i] = {"k": "huddle", "age": 0, "bonus": 0}
	for i in [11, 12]: g.cells[i] = {"k": "lantern", "age": 0, "bonus": 0}
	for i in [7, 22]: g.cells[i] = {"k": "candle", "age": 0, "bonus": 0}
	g.offer = ["lantern", "huddle", "elder"]
	ensure(game.wisher == "emperor" and g.wished("emperor") == 4 and g.is_wished("emperor", "lantern") and not g.is_wished("emperor", "huddle"), "Emperor counts the best row or column, old plants too")
	await touch(game._card(0).get_center())
	game._down(plot(13))
	await create_timer(0.2).timeout
	ensure(game._planned(g.wished.bind("emperor")) == 5, "a seed that would fill it counts already")
	await shot("135_row_wished")
	game._up(plot(13))
	ensure(g.grants("emperor"), "and then it does")
	# An old plant can share its plot.
	game.data.moths = ["alchymist"]
	game.data.helper = "alchymist"
	game._new_run("court")
	g = game.r
	g.moons = []
	g.cells[6] = {"k": "elder", "age": 2, "bonus": 0}
	await touch(plot(7), plot(6))
	ensure(g.cells[7].k == "mirror" and game.note_text == game.C.OLD_TEXT, "an old plant doesn't move in with another")
	game.note_until = 0.0
	await touch(plot(6), plot(7))
	ensure(g.cells[6] == null and game._name_at(7) == "Mirrorleaf and Eldermoss" and g.glows()[7] == 7, "but another one can move in with it")
	await create_timer(1.6).timeout
	await touch(plot(7))
	await shot("119_joined_with_old")
	game.armed = -1

## Herald: shows on the cards what comes next.
func tell() -> void:
	var g := with_moth("herald")
	await shot("73_herald")
	var told: Array = g.coming()
	await touch(game._card(1).get_center(), game.pot.get_center() + Vector2(0, game.DRAG_LIFT))
	ensure(g.offer.size() == 2 and g.coming() == told, "saving a seed changes nothing about what comes next")
	await shot("74_herald_saved")
	await touch(game._perch().get_center())
	ensure(game.asked != "" and game.picked < 0, "there is nothing to pick up")
	await touch(plot(7), plot(9))
	ensure(g.cells[7] != null and g.cells[9] == null, "and no plant can be moved")
	await touch(game._card(0).get_center(), plot(24) + Vector2(0, game.DRAG_LIFT))
	ensure(g.cells[24] != null and g.offer == told, "and then those seeds come")
	g.seeds_left = 1
	ensure(not game.data.seen.has("herald"), "it says what it does for the first night")
	await touch(game._card(0).get_center(), plot(23) + Vector2(0, game.DRAG_LIFT))
	ensure(g.phase == "dusk" and game.data.seen.has("herald"), "and not after that")

## Lackey: plants a Strayberry, which spreads overnight.
func bring() -> void:
	var g := with_moth("lackey")
	await create_timer(0.4).timeout
	await shot("75_lackey")
	var at: Vector2 = game._perch().get_center()
	game._down(at)
	for i in 5: game._drag(at.lerp(plot(17) + Vector2(0, game.DRAG_LIFT), (i + 1) / 5.0))
	await create_timer(0.2).timeout
	var said: Array = game._glows_ahead()
	ensure(said[17] == 4 and said[12] == 7 and game._planned(g.sprouts) == [16] and g.cells[17] == null, "held over a plot, it shows what it would plant, and where that would spread to")
	await shot("76_lackey_shown")
	game._up(plot(17) + Vector2(0, game.DRAG_LIFT))
	ensure(g.cells[17].k == "stray" and g.glows() == said and g.seeds_left == game.C.SEEDS_PER_NIGHT - 1 and game.picked < 0, "letting go plants it, for one seed")
	await create_timer(1.6).timeout
	await shot("77_strayberry")
	await touch(at)
	ensure(game.picked < 0 and game.asked != "", "then it rests")
	await touch(plot(17))
	ensure(game.armed == 17, "a tap on the plant says what it does")
	g.helpers[g.helper] = 0
	await touch(at)
	await touch(plot(7))
	ensure(game.picked == 8 and game.armed == 7 and g.cells[7].k == "hermit", "by tapping, it asks before it digs up a plant")
	await shot("78_lackey_asks")
	await touch(plot(24))
	ensure(g.cells[24] != null and g.cells[24].k == "stray", "a bare plot needs no second tap")
	g.helpers[g.helper] = 0
	await touch(at)
	await touch(plot(7))
	await touch(plot(7))
	ensure(g.cells[7].k == "stray", "and with a second tap it does")
	var next: Array = g.sprouts()
	g.phase = "charm"
	g.charm_offer = ["harmony", "compost", "wild_mix"]
	await create_timer(0.3).timeout
	await touch(game._card(0).get_center())
	await shot("79_spreads_tomorrow")
	await touch(game._card(0).get_center())
	ensure(g.night == 3 and next.size() == 3 and next.all(func(i): return g.cells[i].k == "stray" and game.pops.has(i)), "overnight each one grew another, and they pop up")
	await create_timer(0.8).timeout
	await shot("80_spread")

## Footman: a seed in the pot gains glow overnight.
func keep() -> void:
	var g := with_moth("footman", "ford")
	await touch(game._card(0).get_center(), game.pot.get_center() + Vector2(0, game.DRAG_LIFT))
	g.phase = "charm"
	g.charm_offer = ["harmony"]
	g.pick_charm(0)
	g.cells[7] = null
	g.cells[12] = null
	await touch(game.pot.get_center())
	await shot("81_footman")
	game._down(plot(0))
	ensure(game._glows_ahead()[0] == 7 + 2, "what the seed gained in the pot shows before it is planted")
	game._up(plot(0))
	ensure(g.cells[0].k == "wall" and g.glows()[0] == 9 and g.ripe == 0, "and it keeps that")

## Luna: lights up a column for a night.
func shine() -> void:
	var g := with_moth("luna")
	await create_timer(0.4).timeout
	await shot("82_luna")
	var at: Vector2 = game._perch().get_center()
	game._down(at)
	for i in 5: game._drag(at.lerp(plot(17) + Vector2(0, game.DRAG_LIFT), (i + 1) / 5.0))
	await create_timer(0.2).timeout
	var said: Array = game._glows_ahead()
	ensure(said[7] == 12 and said[12] == 10 and said[11] == 4 and g.total() < 20, "held over a plot, its column shows twice the glow")
	await shot("83_luna_shown")
	game._drag(at)
	game._up(at)
	ensure(g.can_help() and game.picked == 8, "put back beside the pot, it has not helped yet")
	await touch(plot(2))
	ensure(game.armed == 2 and g.can_help() and game._glows_ahead() == said, "a tap on a bare plot asks first, because it works only once")
	await touch(plot(3))
	ensure(game.armed == 3 and g.can_help(), "a tap on another column asks again")
	await touch(plot(22))
	await touch(plot(2))
	ensure(not g.can_help() and g.shines == 2 and g.glows() == said and g.seeds_left == game.C.SEEDS_PER_NIGHT, "a second tap anywhere in the column lights it up, for no seed")
	await create_timer(0.8).timeout
	await shot("84_luna_shines")
	ensure(color(plot(2)).get_luminance() > color(plot(3)).get_luminance() + 0.1, "the light can be seen on its plots")
	await touch(at)
	ensure(game.asked != "" and game.picked < 0, "then it can't be picked up any more")
	await end_garden(true)
	ensure(g.phase == "won", "a garden can be finished with it")

## Holds something over a plot, from a card or the moth, and leaves it there.
func hold(from: Vector2, i: int) -> void:
	game._down(from)
	for k in 5: game._drag(from.lerp(plot(i) + Vector2(0, game.DRAG_LIFT), (k + 1) / 5.0))
	await create_timer(0.2).timeout

func let_go(i: int) -> void:
	game._up(plot(i) + Vector2(0, game.DRAG_LIFT))
	await process_frame

## Ghost: a plant goes, and half its glow stays.
func haunt() -> void:
	var g := with_moth("ghost")
	g.cells[7].age = 1
	g.cells[13] = {"k": "elder", "age": 6, "bonus": 0}
	await create_timer(0.4).timeout
	await shot("90_ghost")
	var at: Vector2 = game._perch().get_center()
	await touch(at)
	await touch(plot(24))
	ensure(game.note_text == "It needs a plant." and g.can_help(), "a moth that takes a plant away needs one")
	# The green leaves of the Eldermoss.
	var leaves: Vector2 = plot(13) + Vector2(0, 0.07) * game.plot_size
	var alive: Color = await around(leaves)
	await touch(plot(13))
	ensure(game.armed == 13 and g.cells[13] != null and game._glows_ahead()[13] == 8, "a tap on one asks first, and shows what would stay")
	var asked: Color = await around(leaves)
	await shot("91_ghost_asks")
	await touch(at)
	await touch(at)
	await hold(at, 13)
	var said: Array = game._glows_ahead()
	await shot("92_ghost_shown")
	ensure(said[13] == 8 and said[12] == 5 and g.cells[13] != null, "so do the numbers while it is held over one")
	await let_go(13)
	ensure(g.cells[13] == null and g.glows() == said and g.seeds_left == game.C.SEEDS_PER_NIGHT and not g.can_help(), "letting go takes the plant away, for no seed")
	await create_timer(1.6).timeout
	await shot("93_ghost_left")
	var left: Color = await around(leaves)
	ensure(alive.g > alive.b and asked.b > asked.g and left.b > left.g, "its ghost is blue, and was shown like that before")
	ensure(brightest(plot(13) + Vector2(0.3, 0.32) * game.plot_size) > 0.8, "and has a number")
	await touch(plot(13))
	ensure(game.note_text == "A plant left 8 glow here.", "a tap on it says what it is")
	g.offer = ["candle", "wall", "elder"]
	await hold(game._card(0).get_center(), 13)
	ensure(game._glows_ahead()[13] == 12, "a seed held over it glows on top of it")
	await let_go(13)
	await create_timer(0.7).timeout
	await shot("94_ghost_behind")
	g.cells[13] = null
	await end_garden(false)
	ensure(game._glowing(13) and 13 in game.dusk_order, "at dusk a moth comes to it too")

## Truelove: ties two plants with a thread.
func tie() -> void:
	var g := with_moth("truelove")
	g.cells[24] = {"k": "mirror", "age": 0, "bonus": 0}
	g.cells[20] = {"k": "wall", "age": 0, "bonus": 0}
	await create_timer(0.4).timeout
	await shot("95_truelove")
	# Where the knot will be, away from the middle of the garden.
	var knot: Vector2 = (plot(24) + plot(7)) / 2 + (plot(7) - plot(24)).orthogonal() * 0.13
	if knot.distance_to(plot(12)) < ((plot(24) + plot(7)) - knot).distance_to(plot(12)): knot = plot(24) + plot(7) - knot
	var before: Color = await around(knot)
	game._down(plot(24))
	for i in 5: game._drag(plot(24).lerp(plot(8), (i + 1) / 5.0))
	await create_timer(0.2).timeout
	ensure(game._lifting() and game.hover < 0 and g.cells[24] != null, "a held plant stays where it is, and a thread follows the thumb")
	await shot("96_thread_held")
	for i in 5: game._drag(plot(8).lerp(plot(7), (i + 1) / 5.0))
	await create_timer(0.2).timeout
	var said: Array = game._glows_ahead()
	ensure(said[24] == 3 and said[7] == 3 and g.glows()[24] == 0, "held over another plant, the numbers show what they would be together")
	await shot("97_thread_shown")
	var line: Vector2 = game._info_room().get_center() - Vector2(0, 28)
	var red: float = range(1000).map(func(i): var c := color(line + Vector2(i % 50 - 25, i / 50 - 10) * 2); return c.r - c.g).max()
	ensure(g.total() == said.reduce(func(sum, v): return sum + v) and red < 0.2, "a change of +0 is not said in red (%.2f)" % red)
	ensure(apart(before, await around(knot)) > 0.1, "and the thread is there already")
	game._up(plot(7))
	ensure(g.ties == [[24, 7]] and g.glows() == said and g.seeds_left == game.C.SEEDS_PER_NIGHT - 1 and g.cells[24].k == "mirror", "letting go ties them, for one seed")
	await create_timer(1.6).timeout
	await shot("98_tied")
	var middle: Color = await around(knot)
	await touch(plot(20), plot(12))
	ensure(g.ties.size() == 1 and game.note_text == "One thread a night.", "one a night has to be enough")
	g.helpers[g.helper] = 0
	await touch(plot(24), plot(20))
	ensure(g.ties.size() == 1 and game.note_text == "A plant can be tied only once.", "it says why a plant can't be tied again")
	game.note_until = 0.0
	await touch(plot(12), plot(11))
	ensure(g.ties.size() == 1 and game.note_text == "Those two touch already.", "or why two neighbors can't")
	game.note_until = 0.0
	await touch(plot(20))
	ensure(game.armed == 20 and game.note_until < game.t, "a tap on a plant still only says what that does")
	await touch(plot(20), plot(12))
	ensure(g.ties == [[24, 7], [20, 12]], "the next night two others can be tied")
	g.offer = ["candle", "wall", "elder"]
	await hold(game._card(0).get_center(), 24)
	ensure(game._planned(func(): return g.ties.duplicate()) == [[20, 12]], "a seed held over one of them shows the thread gone")
	await let_go(24)
	ensure(g.ties == [[20, 12]], "and then it is")
	ensure(apart(middle, await around(knot)) > 0.1, "a thread can be seen")
	await end_garden(true)
	ensure(g.phase == "won", "a garden can be finished with threads in it")
	await shot("99_tied_at_the_end")

## Old Lady: any kind there is, once a night.
func choose() -> void:
	var g := with_moth("oldlady")
	await create_timer(0.4).timeout
	await shot("100_oldlady")
	var at: Vector2 = game._perch().get_center()
	await touch(at)
	ensure(game._choosing() and not game._planning(), "a tap on the moth shows nine kinds where the cards were")
	await shot("101_nine_kinds")
	game._down(plot(3))
	ensure(not game._planning() and game.note_text == "Choose a kind below first.", "nothing can be planted before one is chosen")
	game._up(plot(3))
	await touch(game._tile(9).get_center())
	ensure(not game._choosing() and g.can_help(), "the last tile leads back to the cards")
	await touch(at)
	await touch(at)
	ensure(not game._choosing(), "and so does another tap on the moth")
	await touch(at)
	var last: int = game.r.choices().find("mirror")
	await touch(game._tile(last).get_center())
	ensure(game._choosing() and game.chosen == "mirror", "a tap on a kind chooses it, even if its seeds only come later")
	game._down(plot(8))
	await create_timer(0.2).timeout
	var said: Array = game._glows_ahead()
	ensure(said[8] == 3 and said[7] == 3 and g.cells[8] == null, "held over a plot, it shows what it would be")
	await shot("102_kind_shown")
	game._up(plot(8))
	ensure(g.cells[8].k == "mirror" and g.glows() == said and g.seeds_left == game.C.SEEDS_PER_NIGHT - 1 and not game._choosing() and game.chosen == "", "letting go plants it for one seed, and the cards are back")
	await create_timer(1.6).timeout
	await touch(at)
	ensure(game.asked != "" and game.picked < 0, "then the moth rests")
	g.helpers[g.helper] = 0
	await touch(at)
	await hold(game._tile(0).get_center(), 24)
	await shot("103_kind_dragged")
	ensure(game._glows_ahead()[24] == 4, "a kind can be dragged as well")
	await let_go(24)
	ensure(g.cells[24].k == "candle", "and planted that way")
	g.helpers[g.helper] = 0
	await touch(at)
	await touch(game._tile(3).get_center())
	await touch(plot(24))
	ensure(game.armed == 24 and g.cells[24].k == "candle", "a tap on a plant asks before it is dug up")
	await touch(plot(24))
	ensure(g.cells[24].k == "wall" and g.seeds_left == game.C.SEEDS_PER_NIGHT - 3, "and a second tap does it")
	g.helpers[g.helper] = 0
	g.seeds_left = 1
	await touch(at)
	await touch(game._tile(0).get_center(), plot(20) + Vector2(0, game.DRAG_LIFT))
	ensure(g.phase == "dusk" and g.cells[20] != null, "with the last seed, dusk falls")
	while g.phase == "dusk": await touch(Vector2(360, game.top + 180))
	await create_timer(game.SETTLE + 0.2).timeout

## Alchymist: two plants share a plot.
func join() -> void:
	var g := with_moth("alchymist")
	g.traveler = "candle"
	g.home = 11
	g.cells[24] = {"k": "mirror", "age": 0, "bonus": 0}
	await create_timer(0.4).timeout
	await shot("110_alchymist")
	await touch(plot(24), plot(12))
	ensure(g.cells[24] != null and g.can_help() and game.note_text == "Those two don't touch.", "it says why two plants can't be joined")
	game.note_text = ""
	await touch(plot(11), plot(7))
	ensure(g.cells[11] != null and g.can_help() and game.note_text == "Those two don't touch.", "also when the first one could be joined with another")
	game.note_until = 0.0
	var side: Vector2 = plot(12) + Vector2(0.28, -0.08) * game.plot_size
	var alone: Color = await around(side)
	game._down(plot(7))
	for i in 5: game._drag(plot(7).lerp(plot(8), (i + 1) / 5.0))
	await create_timer(0.2).timeout
	ensure(game._lifting() and game.hover < 0, "a plant beside another can be lifted")
	await shot("111_join_held")
	for i in 5: game._drag(plot(8).lerp(plot(12), (i + 1) / 5.0))
	await create_timer(0.2).timeout
	var said: Array = game._glows_ahead()
	ensure(said[7] == 0 and said[12] == 3 + 6 and g.glows()[12] == 5 and g.cells[7] != null, "held over the other one, the numbers show what they would be together")
	await shot("112_join_shown")
	ensure(apart(alone, await around(side)) > 0.1, "and both can be seen there already")
	game._up(plot(12))
	ensure(g.cells[7] == null and g.cells[12]["with"].k == "hermit" and g.glows() == said and g.seeds_left == game.C.SEEDS_PER_NIGHT - 1, "letting go joins them, for one seed")
	await create_timer(1.6).timeout
	await shot("113_joined")
	ensure(apart(alone, await around(side)) > 0.1, "and there they stay")
	await touch(plot(11), plot(12))
	ensure(g.cells[11] != null and game.note_text == "Only once a night.", "one pair a night has to be enough")
	game.note_until = 0.0
	g.helpers[g.helper] = 0
	await touch(plot(11), plot(12))
	ensure(g.cells[11] != null and g.can_help(), "a third plant has no room there")
	await touch(plot(12))
	ensure(game.armed == 12 and game._name_at(12) == "Huddlebud and Hermit Lily", "a tap on them says what both do")
	await shot("114_joined_asked")
	g.cells[13] = {"k": "elder", "age": 2, "bonus": 0}
	g.cells[10] = {"k": "candle", "age": 0, "bonus": 0}
	await touch(plot(11), plot(10))
	ensure(g.home == 10 and game._name_at(10) == "Candlecap and another", "one that came along can move in with another")
	await create_timer(1.6).timeout
	await shot("115_joined_twins")
	g.offer = ["candle", "wall", "elder"]
	await touch(game._card(1).get_center())
	await touch(plot(12))
	ensure(game.armed == 12 and g.cells[12].k == "huddle", "a seed asks before it replaces both")
	await touch(plot(12))
	ensure(g.cells[12] == {"k": "wall", "age": 0, "bonus": 0}, "and then both are gone")
	g.cells[12] = {"k": "huddle", "age": 0, "bonus": 0, "with": {"k": "hermit", "age": 1, "bonus": 0}}
	game._to_menu()
	game._continue()
	g = game.r
	ensure(game._name_at(12) == "Huddlebud and Hermit Lily", "closing the game keeps two together")
	game.data.road = {}
	await end_garden(true)
	ensure(g.phase == "won" and game.data.road.meadow["with"][12] == "hermit" and game.data.road.meadow["with"][13] == "", "a garden can be finished with them, and the map remembers both")
	await shot("116_joined_at_the_end")
	await press_go()
	await create_timer(3.2).timeout
	await touch(game.Road.spot(game, "meadow"))
	await shot("117_joined_on_the_map")
	var bed: float = game.Road.LOOK - 72
	var there: Vector2 = Vector2(40, game.bottom - 134 - game.Road.LOOK + 36) + Vector2(0.5, 0.5) * bed
	var both: Color = await around(there)
	game.data.road.meadow.erase("with")
	await process_frame
	ensure(apart(both, await around(there)) > 0.1, "the closer look at a place shows both")

## Sallow: digs a pond.
func dig() -> void:
	var g := with_moth("sallow")
	g.cells[17] = {"k": "huddle", "age": 0, "bonus": 0}
	g.cells[8] = {"k": "huddle", "age": 0, "bonus": 0}
	await create_timer(0.4).timeout
	await shot("120_sallow")
	var at: Vector2 = game._perch().get_center()
	var soil: Color = await around(plot(13))
	await hold(at, 13)
	var said: Array = game._glows_ahead()
	ensure(said[12] == 7 + 2 and said[8] == 3 + 2 and g.ground == game.Rules.PLAIN, "held over a plot, the numbers show who would touch across the water")
	await shot("121_pond_shown")
	ensure((await around(plot(13))).b > soil.b + 0.1, "and the water is there already")
	game._drag(at)
	game._up(at)
	ensure(g.can_help() and g.ground == game.Rules.PLAIN and game.picked == 8, "put back beside the pot, it has dug nothing")
	await touch(plot(13))
	ensure(game.armed == 13 and g.can_help() and game._glows_ahead() == said, "a tap on a plot asks first, because it works only once")
	await touch(plot(12))
	ensure(game.armed == 12 and g.can_help() and game._glows_ahead()[12] == 0, "a tap on another asks again, and shows that a plant would go")
	await shot("122_pond_asks")
	await touch(plot(13))
	await touch(plot(13))
	ensure(g.ground[13] == game.Rules.POND and g.glows() == said and g.seeds_left == game.C.SEEDS_PER_NIGHT - 1 and not g.can_help(), "a second tap digs the pond, for one seed")
	await create_timer(1.6).timeout
	await shot("123_pond_dug")
	ensure((await around(plot(13))).b > soil.b + 0.1, "and it can be seen")
	await touch(at)
	ensure(game.asked != "" and game.picked < 0, "then the moth rests")
	await touch(plot(13))
	ensure(game.note_text == game.C.GROUND.o.text, "a tap on the water says what it does")
	game.note_until = 0.0
	game._to_menu()
	game._continue()
	g = game.r
	ensure(g.ground[13] == game.Rules.POND and g.glows() == said, "closing the game keeps it")
	game.data.road = {}
	await end_garden(true)
	ensure(g.phase == "won" and game.data.road.meadow.ground[13] == game.Rules.POND, "the map remembers the pond too")
	await shot("124_pond_at_the_end")
	# Off the road, a pond of one's own is no way to a record.
	game.data.best = {}
	g = with_moth("sallow", "")
	g._lay("............o............")
	g.cells[12] = null
	await end_garden(true)
	ensure(g.phase == "won" and game.data.best.is_empty() and not game.new_best, "a garden with a pond is no record")
	await shot("125_pond_off_the_road")

## Emperor: two charms at once.
func reign() -> void:
	var g := with_moth("emperor")
	await create_timer(0.4).timeout
	await shot("130_emperor")
	var at: Vector2 = game._perch().get_center()
	await touch(at)
	ensure(game.asked != "" and game.picked < 0 and g.can_help(), "while planting, a tap on the moth only says what it does")
	g.charms = []
	g.phase = "charm"
	g.charm_offer = ["cornerstone", "warm_soil", "solitude"]
	for i in 2: await process_frame
	await shot("131_two_charms_offered")
	await touch(game._card(1).get_center())
	await touch(game._card(2).get_center())
	ensure(game._aimed_charms() == ["solitude"], "without asking the moth, one charm is looked at after the other")
	await touch(at)
	ensure(game.reigning and game._aimed_charms() == ["solitude"], "a tap on the moth asks for two")
	await touch(game._card(2).get_center())
	ensure(g.phase == "charm" and g.charms.is_empty(), "then one alone isn't kept")
	game.note_until = 0.0
	await shot("132_one_of_two")
	await touch(game._card(1).get_center())
	ensure(game._aimed_charms() == ["solitude", "warm_soil"] and game._glows_ahead()[11] == 4 + 3 and game._glows_ahead()[7] == 9 - 2, "the garden shows what both would do")
	await shot("133_both_shown")
	await touch(game._card(0).get_center())
	ensure(game._aimed_charms() == ["warm_soil", "cornerstone"], "a third one takes the place of the first")
	await touch(at)
	ensure(not game.reigning and game._aimed_charms() == ["warm_soil"], "another tap on the moth, and it's one again")
	await touch(at)
	await touch(game._card(2).get_center())
	await touch(game._card(1).get_center())
	ensure(g.charms == ["warm_soil", "solitude"] and g.night == 3 and g.phase == "plant" and not g.can_help(), "a tap on either keeps both")
	await touch(at)
	ensure(game.asked != "", "then the moth rests")
	await shot("134_emperor_rests")
	g.phase = "charm"
	g.charm_offer = ["cornerstone", "compost", "ivy_brick"]
	for i in 2: await process_frame
	await touch(at)
	ensure(not game.reigning, "the next time there is only one again")
	await touch(game._card(0).get_center())
	await touch(game._card(0).get_center())
	ensure(g.charms.size() == 3 and g.night == 4, "and that one is kept as always")

## The same garden with many moths along.
func with_many(moths: Array) -> Object:
	var g := with_moth(moths[0])
	game.data.moths = moths
	game.data.seen.erase("swarm")
	g.invite(moths)
	game._enter()
	return g

## The middle of a moth's tile, once they are all shown where the cards are.
func tile_of(moth: String) -> Vector2:
	return game._tile(game.r.helpers.keys().find(moth), game._columns()).get_center()

## Turns to one of many moths, with two taps.
func turn_to(moth: String) -> void:
	if not game._gathering(): await touch(game._perch().get_center())
	await touch(tile_of(moth))

## Where a moth is on the screen, or both places if a pale one stays behind.
func seen_at(moth: String) -> Array:
	return game._friends().filter(func(f): return f[0] == moth).map(func(f): return f[1])

func in_garden(moth: String) -> bool:
	return seen_at(moth).any(func(p): return game.board.has_point(p))

## Many moths at once: they wait together beside the pot, and you turn to one of them at a time.
func swarm() -> void:
	var all: Array = game.C.MOTHS.keys()
	var g := with_many(all)
	var at: Vector2 = game._perch().get_center()
	var tonight: int = game.C.SEEDS_PER_NIGHT
	ensure(g.helper == "" and game._beside() == "" and game._perched(), "many moths wait beside the pot together")
	ensure(all.all(func(m): return seen_at(m).size() == 1 and game._perch().grow(8).has_point(seen_at(m)[0])), "each of them can be seen there")
	await create_timer(0.4).timeout
	await shot("150_many_moths")
	ensure(game.said[1] == "Tap your moths, and one will help.", "the first time, it says how to turn to one")
	await touch(plot(7), plot(3))
	ensure(g.cells[7] != null and g.cells[3] == null, "before you turn to one, dragging a plant does nothing")
	await touch(at)
	ensure(game._gathering() and game.picked < 0, "a tap on them shows everyone where the cards were")
	await create_timer(0.4).timeout
	await shot("151_moths_gathered")
	ensure(game.said == ["Who helps?", "Tap one of your moths."], "it asks who should help")
	var tiles := all.map(tile_of) + [game._tile(game._columns() * 2 - 1, game._columns()).get_center()]
	ensure(all.all(func(m): return seen_at(m).size() == 1 and seen_at(m)[0].distance_to(tile_of(m)) < 20), "each sits on a tile of its own")
	ensure(brightest(tiles[-1]) > 0.8 and range(all.size()).all(func(i): return brightest(tiles[i] + Vector2(0, 41)) > 0.35), "with its name, and a way back beside them")
	await touch(plot(3))
	ensure(game._gathering() and game.note_text == "Choose a moth below first." and g.cells[3] == null, "a bare plot says to choose one first")
	for m in ["herald", "footman", "emperor"]:
		await touch(tile_of(m))
		ensure(game._gathering() and game.asked == m and g.helper == "", "%s helps without being sent, and only says how" % m)
	await shot("152_moth_says")
	await touch(tiles[-1])
	ensure(not game._gathering() and g.offer.size() == 3, "the last tile leads back to the cards")
	await touch(at)
	game._back()
	ensure(not game._gathering() and game.screen == "play", "so does back")
	await touch(at)
	await touch(at)
	ensure(not game._gathering(), "and another tap beside the pot")
	# Magpie: a plant is dragged, once the moth was asked.
	await turn_to("magpie")
	ensure(not game._gathering() and g.helper == "magpie" and game._beside() == "magpie" and game.asked == "magpie" and game.picked < 0, "a tap on one brings it beside the pot, and it says what it does")
	await create_timer(0.4).timeout
	await shot("153_turned_to_one")
	ensure(game.said == ["Magpie", game.C.MOTHS.magpie.text] and game.data.seen.has("swarm"), "and nothing has to say how to turn to one again")
	await touch(game._card(0).get_center())
	ensure(game.picked == 0 and g.helper == "magpie" and game.said[1] == game.C.MOTHS.magpie.text, "it waits while you pick a seed")
	await touch(at)
	ensure(game._gathering() and g.helper == "" and game.picked < 0, "a tap on it calls the others back")
	await touch(tile_of("magpie"))
	game._down(plot(7))
	for i in 5: game._drag(plot(7).lerp(plot(3), (i + 1) / 5.0))
	var said: Array = game._glows_ahead()
	game._up(plot(3))
	ensure(g.cells[3].k == "hermit" and g.cells[7] == null and g.glows() == said, "then a plant can be dragged its way")
	ensure(g.helper == "" and game._beside() == "" and not g.can_help("magpie") and g.can_help("drinker"), "after that it is one of many again, and rests alone")
	await create_timer(0.5).timeout
	await shot("154_flies_back")
	ensure(all.filter(in_garden) == ["magpie"], "it flies there and back, and the others stay")
	await create_timer(1.0).timeout
	await turn_to("magpie")
	ensure(game._gathering() and game.asked == "magpie" and g.helper == "", "one that rests can't be turned to")
	await create_timer(0.4).timeout
	await shot("155_one_rests")
	# Brick: from its tile to a plant in one go, and on from there.
	await hold(tile_of("brick"), 12)
	ensure(game.hover == 12 and game._planned(func(): return g.rests) == 12 and game._glows_ahead() == g.if_sent(12, g.glows), "one that is sent somewhere can be dragged right from its tile")
	await shot("156_dragged_from_its_tile")
	ensure(all.filter(in_garden) == ["brick"], "only that one is in your hand")
	await let_go(12)
	ensure(g.rests == 12 and g.helper == "" and not game._gathering(), "and helps there")
	await touch(plot(12))
	ensure(game.armed == 12 and g.rests == 12 and game._beside() == "", "a tap on its plant says what that does")
	await touch(plot(12), plot(11))
	ensure(g.rests == 11 and g.helper == "", "it can be dragged on from there without asking for it")
	await touch(at)
	await create_timer(0.4).timeout
	ensure(seen_at("brick").size() == 2 and seen_at("brick").any(func(p): return p.distance_to(tile_of("brick")) < 20), "its tile isn't empty meanwhile")
	await touch(plot(11), plot(12))
	ensure(g.rests == 12 and not game._gathering(), "that works while everyone is shown as well, and brings the cards back")
	# Luna: in your hand until you do something else.
	await turn_to("luna")
	ensure(game.picked == 8 and g.helper == "luna", "after a tap on its tile it is in your hand")
	await touch(game._card(1).get_center())
	ensure(game.picked == 1 and game._beside() == "" and g.can_help("luna") and game.said[1] != game.C.MOTHS.luna.text, "a seed takes its place there")
	await touch(plot(24))
	await touch(plot(12), plot(11))
	ensure(g.cells[24] != null and g.rests == 11, "and once that is planted, Brick can be dragged again")
	g.cells[24] = null
	g.seeds_left = tonight
	await turn_to("luna")
	await touch(at)
	ensure(game._gathering() and g.helper == "", "a tap on it beside the pot calls the others back too")
	await touch(tile_of("luna"))
	await touch(at, plot(22) + Vector2(0, game.DRAG_LIFT))
	ensure(g.shines == 2 and g.helpers.luna == g.night, "and from there it can be dragged as well")
	# Those that take a seed.
	g.offer = ["wall", "candle", "elder"]
	g.saved = "wall"
	await touch(at)
	await touch(game.pot.get_center())
	ensure(game.picked == 9 and not game._gathering(), "the seed in the pot can be picked while everyone is shown")
	await turn_to("oldlady")
	ensure(game._choosing() and game.asked == "oldlady", "Old Lady shows her nine kinds")
	await touch(game._tile(9).get_center())
	ensure(game._gathering() and not game._choosing(), "from there the way back leads to the others")
	await touch(tile_of("oldlady"))
	await touch(game._tile(game.r.choices().find("mirror")).get_center())
	await touch(plot(2))
	ensure(g.cells[2].k == "mirror" and g.seeds_left == tonight - 1 and not game._gathering() and not game._choosing(), "and one of them can be planted")
	await turn_to("truelove")
	await touch(plot(12), plot(2))
	ensure(g.ties == [[12, 2]] and g.seeds_left == tonight - 2, "a thread is tied after that")
	await create_timer(1.5).timeout
	# Brick flies along the same way, and the thread is not tied anew.
	var knot := (plot(12) + plot(2)) / 2 + (plot(2) - plot(12)).orthogonal().abs() * -0.13
	var tied: Color = await around(knot)
	g.rests = 12
	await touch(plot(12), plot(2))
	ensure(g.rests == 2 and game.helped_on == g.ties[0] and apart(tied, await around(knot)) < 0.05, "a thread stays when another moth flies along it")
	g.ties = []
	ensure(apart(tied, await around(knot)) > 0.1, "that was the thread")
	g.ties = [[12, 2]]
	g.rests = 11
	await turn_to("lackey")
	await touch(plot(17))
	ensure(g.cells[17].k == "stray" and g.seeds_left == tonight - 3, "and a Strayberry planted")
	await turn_to("ghost")
	await touch(plot(3))
	ensure(game.armed == 3 and g.cells[3] != null, "a tap still asks before a plant goes")
	await touch(plot(3))
	ensure(g.cells[3] == null and g.haunting(3) > 0 and g.seeds_left == tonight - 3, "and then it goes, for no seed")
	await create_timer(0.8).timeout
	await shot("157_many_helped")
	ensure(color(plot(22)).get_luminance() > color(plot(23)).get_luminance() + 0.1, "the column still shines, whoever helped since")
	var seat: Color = await around(game._seat(11))
	var rested: int = g.rests
	g.rests = -1
	ensure(apart(seat, await around(game._seat(11))) > 0.15, "and Brick still sits on its plant")
	g.rests = rested
	await touch(at)
	await create_timer(0.4).timeout
	await shot("158_most_rest")
	ensure(game.said[1] == "The pale ones rest.", "it says that some rest")
	# Sallow with the seed before the last, in the middle of everything. Closing the game changes nothing.
	await hold(tile_of("sallow"), 3)
	await let_go(3)
	ensure(g.ground[3] == "o" and g.haunting(3) > 0 and g.seeds_left == tonight - 4, "a pond can be dug under what a ghost left")
	await turn_to("drinker")
	var was: Dictionary = g.to_dict()
	game._to_menu()
	game._continue()
	g = game.r
	ensure(g.helper == "" and g.helpers == was.helpers and g.ties == [[12, 2]] and g.rests == 11 and g.shines == 2, "closing the game keeps what they did, and they wait together again")
	await shot("159_pond_with_a_ghost")
	await turn_to("drinker")
	await touch(plot(17), plot(18))
	ensure(g.cells[18].k == "stray" and g.phase == "dusk", "the last seed can be theirs")
	ensure(game.data.seen.has("herald") and game.data.seen.has("footman"), "those that help by themselves have been read about by then")
	while g.phase == "dusk": await touch(Vector2(360, game.top + 180))
	g.phase = "charm"
	g.charm_offer = ["cornerstone", "warm_soil", "solitude"]
	await create_timer(game.SETTLE + 0.2).timeout
	await shot("160_many_and_a_charm")
	ensure(game._beside() == "emperor" and seen_at("ghost") == [], "while a charm is chosen, only the moth for that is there")
	await touch(at)
	ensure(game.said[1] == "Emperor rests after that.", "a tap on it asks for two")
	g.helper = "alchymist"
	await touch(game._card(1).get_center())
	await touch(game._card(2).get_center())
	await touch(game._card(1).get_center())
	ensure(g.charms == ["warm_soil", "solitude"] and not g.can_help("emperor") and g.night == 3, "and two can be kept")
	ensure(g.helper == "" and game._beside() == "", "a new night begins with everyone together")
	ensure(game.helped_by == "footman" and g.ripe == 2, "Footman flies to the pot overnight, though nobody turned to it")
	ensure(g.can_help("magpie") and g.can_help("truelove") and not g.can_help("luna") and not g.can_help("sallow"), "tomorrow most can help again, and some never in this garden")
	await create_timer(0.7).timeout
	await shot("161_many_next_night")
	for win in [true, false]:
		g = with_many(all)
		g.rests = 7
		await end_garden(win)
		await create_timer(2.6).timeout
		await shot("162_many_at_the_end" if win else "163_many_lost")
		var there: Array = game._friends().map(func(f): return f[1])
		var near := there.filter(func(p): return there.any(func(q): return q != p and p.distance_to(q) < 10))
		ensure(there.size() == 13 and there.all(func(p): return game.board.grow(10).has_point(p)) and near.size() < 4, "all of them are still there when a garden is %s" % g.phase)
	# The end of a real garden in which everyone helped, with as much on the screen as there can be.
	g = load("res://tests/bots.gd").play(12, "gentle", "with 13", "bells")
	ensure(g.phase == "won" and g.night == 7, "the bot finishes a garden with everyone")
	g.phase = "plant"
	g.seeds_left = 4
	g._deal()
	for m in all: g.helpers[m] = 0
	game.r = g
	game._enter()
	await create_timer(1.2).timeout
	await shot("166_everyone_helped")
	await touch(at)
	await create_timer(0.4).timeout
	await shot("167_everyone_gathered")
	await hold(tile_of("sallow"), range(25).filter(g.can_send)[-1] if g.helper != "" else 24)
	await shot("168_one_more_pond")
	game._drag(at)
	game._up(at)
	# With only a few, there are fewer and larger tiles.
	g = with_many(["ghost", "truelove", "magpie"])
	await create_timer(0.4).timeout
	await shot("164_three_moths")
	await touch(at)
	await create_timer(0.4).timeout
	await shot("165_three_gathered")
	ensure([tile_of("magpie"), tile_of("ghost"), tile_of("truelove")] == range(3).map(func(i): return game._tile(i, 3).get_center()), "they always sit in the same order, and fewer have larger tiles")
	var crowded := range(2, 14).filter(func(n):
		g.invite(all.slice(0, n))
		var room := Rect2(20, game.pot.end.y, game.size.x - 40, game.bottom - game.pot.end.y)
		return game._columns() * 2 <= n or not range(game._columns() * 2).all(func(i): return room.encloses(game._tile(i, game._columns()))))
	ensure(crowded == [], "there is room for any number of moths and the way back %s" % [crowded])
	# Only one: nobody to choose from, and no word about it.
	g = with_many(["magpie"])
	game._saw("magpie")
	for i in 3: await process_frame
	ensure(g.helper == "magpie" and game._beside() == "magpie" and not "moths" in game.said[1], "one moth alone is always the one you turned to")
	await touch(at)
	ensure(not game._gathering() and game.asked == "magpie", "and a tap on it only says what it does")

## Keeps the middle charm at the end of a night, with two taps.
func next_night() -> void:
	game.r.phase = "charm"
	game.r.charm_offer = ["compost", "warm_soil", "long_dusk"]
	for i in 2: await process_frame
	await touch(game._card(1).get_center())
	await touch(game._card(1).get_center())

## What the picture shows around a point.
func around(at: Vector2) -> Color:
	await look()
	var sum := Color(0, 0, 0)
	for i in 49: sum += color(at + Vector2(i % 7 - 3, i / 7 - 3) * 4) / 49.0
	return sum

## The brightest point of the last picture around there. White, if something is written.
func brightest(at: Vector2) -> float:
	return range(225).map(func(i): return color(at + Vector2(i % 15 - 7, i / 15 - 7) * 2).get_luminance()).max()

func apart(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)

## A new night shows what grew since the last one.
func overnight() -> void:
	var g := with_moth("footman")
	g.cells[3] = {"k": "elder", "age": 0, "bonus": 0}
	g.cells[17] = {"k": "stray", "age": 0, "bonus": 0}
	g.cells[21] = {"k": "hermit", "age": 0, "bonus": 0}
	g.saved = "wall"
	await create_timer(0.3).timeout
	await next_night()
	# A bare plot beside the Strayberry gets a new one, between it and the Hermit Lily.
	ensure(g.night == 3 and game.dawn_runs == [[17, 16, "stray"]] and game.pops[16] > game.t, "a runner sets out to a new Strayberry")
	ensure(game._dawning() and game.dawn_was[3] == 3 and g.glows()[3] == 5, "the numbers still know the last night")
	ensure(game.dawn_was[11] == 7 and game.dawn_gain == g.total() - game.dawn_was.reduce(func(a, b): return a + b) and game.dawn_gain != 0, "a charm that was just kept is not what grew")
	ensure(g.ripe == 2 and game.t < game.helped_at + game.FLIGHT, "the moth flies to the pot")
	var middle: Vector2 = (plot(16) + plot(17)) / 2 + Vector2(0, 0.16 - 0.22) * game.plot_size
	var bare: Color = await around(middle)
	while game.t < game.dawn_at + 0.8: await process_frame
	await shot("85_overnight")
	ensure(apart(bare, await around(middle)) > 0.1, "the runner can be seen")
	var number: Vector2 = plot(3) + Vector2(0.3, 0.32) * game.plot_size
	var green: Color = await around(number)
	await touch(game._card(0).get_center())
	ensure(game._dawning(), "a seed can be picked meanwhile")
	game._down(plot(24))
	ensure(not game._dawning() and game._glows_ahead()[3] == 5, "but one held over the garden comes first")
	game._up(plot(24))
	ensure(g.cells[24] != null and not game._dawning(), "and once it is planted, the night has begun")
	ensure(apart(green, await around(number)) > 0.05, "what grew had a number in another color")
	await next_night()
	game._to_menu()
	game._continue()
	ensure(not game._dawning() and game.dawn_runs.is_empty(), "a garden that is opened again shows nothing of it")
	g = game.r
	await next_night()
	await create_timer(game.DAWN + 0.1).timeout
	ensure(not game._dawning(), "after a moment it is over by itself")

## The moth that helped is there when the garden ends.
func company() -> void:
	for win in [false, true]:
		var g := with_moth("magpie")
		await end_garden(win)
		await create_timer(3.8).timeout
		await shot("87_company" if win else "86_company_lost")
		var at: Vector2 = game._company_at()
		var there: Color = await around(at)
		g.invite([])
		await process_frame
		ensure(game.board.has_point(at) and apart(there, await around(at)) > 0.15, "the moth is still there when a garden is %s" % g.phase)

## The page behind the button on the map.
func choose_moth() -> void:
	light_road(1)
	game.data.moths = []
	game.data.helper = ""
	game._to_road()
	await process_frame
	await process_frame
	await touch(Vector2(game.size.x - 100, game.top + 33))
	ensure(game.screen == "moths", "a button on the map leads to the moths")
	await shot("62_no_moth_yet")
	game.data.moths = ["magpie", "drinker"]
	game.data.helper = "magpie"
	game.data.run = game.r.to_dict()
	game._to_moths()
	await shot("63_moths")
	var all: Array = game.C.MOTHS.keys()
	var tiles: Array = game.areas.slice(0, all.size()).map(func(a): return a[0].get_center())
	ensure(game.moth_at == "magpie" and game.areas.size() == all.size() + 1, "it opens with the one that flies along")
	await touch(tiles[all.find("drinker")])
	ensure(game.moth_at == "drinker" and game.data.helper == "magpie" and game.screen == "moths", "a tap on another one only shows it")
	await shot("67_moth_looked_at")
	await press_go()
	ensure(game.data.helper == "drinker" and game.Save.read().helper == "drinker" and game.screen == "moths", "the button takes it along")
	await shot("64_moth_chosen")
	await touch(tiles[all.find("herald")])
	await shot("68_moth_far_away")
	await press_go()
	ensure(game.data.helper == "drinker" and game.screen == "road" and game.place != "pillars", "one that is further down the road stays a secret")
	game._to_moths()
	await touch(tiles[all.find("brick")])
	await shot("69_moth_waits")
	await press_go()
	ensure(game.data.helper == "drinker" and game.screen == "road" and game.place == "wall", "the button of one that waits shows its place")
	await create_timer(1.0).timeout
	await shot("65_wish_at_the_wall")
	await touch(game.Road.spot(game, "meadow"))
	await shot("66_moth_stays_behind")
	game._to_moths()
	await process_frame
	await process_frame
	await press_go()
	ensure(game.screen == "road" and game.place == "meadow", "the big button leads back to the map when there is nothing to choose")
	light_road(game.C.PLACES.size())
	game.data.moths = all.duplicate()
	game._to_road()
	game._to_moths()
	await process_frame
	await process_frame
	var low: float = game.areas[all.size() - 1][0].end.y
	ensure(low < game.bottom - 110 and game.areas.slice(0, all.size()).all(func(a): return a[0].position.x >= 0 and a[0].end.x <= game.size.x), "everyone has room on the page")
	await shot("70_all_moths")
	game._back()
	ensure(game.screen == "road", "so does back")
	game.data.run = {}
	game._new_run("meadow")
	ensure(game.r.helper == "drinker", "whoever was chosen comes along")
	game.data.moths = []
	game.data.helper = ""

## How yellow the light in the windows of a house is, from 0 to 1. at is its middle, and r its size.
func windows(at: Vector2, r: float) -> float:
	await look()
	var there := color(at + Vector2(-0.36, 0.22) * r)
	return clampf(there.r - there.b, 0, 1)

## The windows of the one in the garden.
func garden_windows() -> float:
	return await windows(plot(12) + Vector2(0, game.plot_size * 0.05), game.plot_size * 0.5)

## The last place: closed without enough moths, then a garden where all of them help, and the end of the road.
func home() -> void:
	var all: Array = game.C.MOTHS.keys()
	light_road(14)
	game.data.moths = all.slice(0, 4)
	game.data.helper = "brick"
	game._to_road()
	game.map_y = game.Road.reach(game)
	var house: Vector2 = game.Road._house(game) + Vector2(0, game.map_y)
	await shot("170_home_is_secret")
	await touch(game.Road.spot(game, "home"))
	ensure(game.place == "gate", "home is a secret until the gate is lit")
	light_road(15)
	game._to_road()
	game.map_y = game.Road.reach(game)
	game.data.level = "gentle"
	await shot("171_home_closed")
	ensure(game.place == "home" and in_view("home") and house.y > game.top + 104, "then the road leads there, and the house can be seen")
	ensure(await windows(house, game.Road._side(game) * 0.5) < 0.1, "its windows are dark")
	await press_go()
	ensure(game.screen == "moths" and game.data.run.is_empty(), "four moths are too few, and the button shows where the others are")
	await shot("172_way_home")
	game.data.moths = all.slice(0, 5)
	game._back()
	await process_frame
	await process_frame
	await shot("173_home_open")
	await press_go()
	ensure(game.screen == "pack", "with five it can be tried, and a plant comes along as always")
	await shot("174_pack_for_home")
	await touch(packed(5))
	await press_go()
	var g: Object = game.r
	ensure(g.place == "home" and g.helpers.keys() == all.slice(0, 5) and g.helper == "" and game._many(), "all five come along")
	await create_timer(0.4).timeout
	await shot("175_home_begins")
	var corner: Vector2 = Vector2(-0.38, -0.38) * game.plot_size
	var gap := color((plot(12) + plot(6)) / 2)
	ensure(apart(gap, color(plot(12) + corner)) < 0.02 and apart(gap, color(plot(6) + corner)) > 0.05, "the house stands on the grass and not in a plot")
	var left: int = g.seeds_left
	await touch(game._card(0).get_center())
	await touch(plot(12))
	ensure(g.seeds_left == left and game.note_text == game.C.GROUND["H"].text, "a tap on the house says what it does, and plants nothing")
	await touch(plot(7))
	ensure(g.cells[7] != null, "around it seeds grow as anywhere")
	ensure(game.said[1] == "Tap your moths, and one will help." and await garden_windows() < 0.1, "there isn't enough light for the windows yet")
	g.cells[1] = {"k": "candle", "age": 0, "bonus": g.target() - 4}
	await create_timer(1.5).timeout
	ensure(game.shown_glow >= g.target() - 1 and await garden_windows() > 0.3, "they light up once there is enough for tonight")
	await shot("176_enough_for_tonight")
	game._to_moths()
	await process_frame
	ensure(game.data.run.helpers.has("brick"), "the moths help in the garden in progress")
	game._to_menu()
	game._continue()
	g = game.r
	ensure(g.place == "home" and g.helpers.size() == 5 and g.ground[12] == "H", "closing the game keeps all that")
	await end_garden(false)
	await create_timer(1.0).timeout
	ensure(g.phase == "lost" and not game.data.road.has("home") and await garden_windows() < 0.1, "when the garden is lost the house stays dark")
	await shot("177_home_lost")
	await press_go()
	g = game.r
	ensure(g.place == "home" and g.night == 1 and g.helpers.size() == 5, "and trying again brings all of them again")
	await end_garden(true)
	await create_timer(3.0).timeout
	ensure(g.phase == "won" and game.new_light and game.data.road.has("home"), "a finished garden lights the last place")
	await shot("178_home_lit")
	await press_go()
	await create_timer(0.8).timeout
	ensure(game.Road.walking(game) and in_view("home"), "everyone flies home along the road")
	await shot("179_flying_home")
	await create_timer(3.4).timeout
	ensure(game.place == "home" and await windows(house, game.Road._side(game) * 0.5) > 0.3, "and then there is light in the house")
	await shot("180_five_at_home")
	game.data.moths = all.duplicate()
	game.data.helper = "luna"
	await create_timer(0.3).timeout
	await shot("181_all_at_home")
	var ring := range(13).map(func(i): return game.Road.spot(game, "home") + game.Road._ring(game, i, 13))
	var seen := []
	for at in ring: seen.append(await around(at))
	game.data.moths = []
	var gone := 0
	for i in 13: gone += int(apart(seen[i], await around(ring[i])) > 0.1)
	ensure(gone > 10, "all thirteen fly around the house (%d)" % gone)
	game.data.moths = all.duplicate()
	await touch(game.Road.spot(game, "gate"))
	await shot("182_emperor_lives_at_home")
	game._to_moths()
	game.moth_at = "brick"
	await shot("183_brick_lives_at_home")
	game._to_menu()
	await shot("184_menu_at_home")
	ensure(await windows(Vector2(game.size.x / 2, game.top + (game.bottom - game.top) * 0.37 - 60), 112) > 0.3, "the house is on the menu from then on")
	game._new_run("meadow")
	ensure(game.r.helpers.keys() == ["luna"], "anywhere else, one moth at a time still helps")
	# Once more, with all thirteen.
	game._new_run("home", "elder")
	await end_garden(true)
	await create_timer(2.0).timeout
	await shot("185_everyone_is_home")
	ensure(not game.new_light and game.r.helpers.size() == 13, "it can be grown again, with everyone")
	game.data.moths = []
	game.data.helper = ""
	game.data.road = {}

## The place where weeds grow: what they are, closing them in, and what the night does to them.
func murk() -> void:
	light_road(6)
	game._to_road()
	ensure(game.place == "well", "the road goes on to the Moon Well")
	await create_timer(0.1).timeout
	await touch(game.Road.spot(game, "hollow"))
	ensure(game.place == "hollow" and game.Road.is_open("hollow", game.data.road), "and there is another way")
	await create_timer(0.3).timeout
	await shot("190_hollow_on_the_map")
	var step: float = (game.Road.LOOK - 72) / 5
	var bed := Vector2(22 + 18, game.bottom - 134 - game.Road.LOOK + 36)
	ensure(apart(color(bed + Vector2(0.14, 0.14) * step), color(bed + Vector2(2.14, 0.14) * step)) < 0.06, "a weed stands on plain soil and not on moss")
	await press_go()
	await touch(packed(1))
	await shot("191_pack_for_the_hollow")
	game.data.seen = ["pot"]
	await press_go()
	var g: Object = game.r
	ensure(g.place == "hollow" and range(25).filter(g.is_weed) == [0, 4, 20, 24], "a weed grows in every corner")
	await shot("192_murkweed")
	ensure(color(game._in_plot(4, 0.86, 0.3)).get_luminance() < color(game._in_plot(2, 0.86, 0.3)).get_luminance() - 0.005, "it is darker around a weed, not brighter")
	var small: Color = await around(game._in_plot(1, 0.5, 0.6))
	ensure(small.b > small.g and apart(small, await around(game._in_plot(2, 0.5, 0.6))) > 0.05, "a small weed shows where it will spread")
	await touch(plot(4))
	ensure(game.armed == 4 and game.said[0] == "Murkweed" and game.said[1] == game.C.PLANTS.murk.text, "a tap on one says what it does")
	await shot("193_what_it_does")
	g.saved = ""
	g.home = game.Rules.NOWHERE
	g.offer = ["huddle", "wall", "candle"]
	var before: Dictionary = g.to_dict()
	await touch(game._card(0).get_center())
	await touch(plot(4))
	ensure(game.note_text == game.C.WEED_TEXT and g.to_dict() == before, "a seed can't replace it")
	await touch(game._card(0).get_center(), plot(4) + Vector2(0, game.DRAG_LIFT))
	ensure(g.to_dict() == before, "nor can one that is dragged there")
	game.note_until = 0.0
	await touch(game._card(1).get_center())
	await touch(plot(1))
	ensure(g.withering().is_empty() and g.runners()[0] == [0, 5], "with one way left, it will go there")
	g.offer = ["huddle", "wall", "candle"]
	await touch(game._card(1).get_center())
	game._down(plot(5))
	await process_frame
	await process_frame
	ensure(game._planned(g.withering) == [0] and g.withering().is_empty() and game.said[1] == "The murkweed is closed in.", "a seed held over the last bare plot shows that this closes it in")
	await shot("194_closing_it_in")
	ensure(apart(color(game._in_plot(0, 0.2, 0.2)), game.LEAF) < 0.2 and apart(color(game._in_plot(4, 0.2, 0.2)), game.LEAF) > 0.5, "a green star says which weed will wither")
	ensure(range(225).any(func(i): return apart(color(game._in_plot(4, 0.8, 0.82) + Vector2(i % 15 - 7, i / 15 - 7) * 1.5), game.ROSE) < 0.15), "what it takes is written in red")
	ensure(game._planned(g.total) < 0 and apart(color(Vector2(34, game.top + 159)), game.SOIL) < 0.06, "less than nothing fills no bar")
	game._up(plot(5))
	ensure(g.withering() == [0], "and it does")
	g.offer = ["huddle", "wall", "candle"]
	await touch(game._card(2).get_center())
	await touch(plot(3))
	g.seeds_left = 1
	await touch(game._card(0).get_center())
	await touch(plot(12))
	ensure(g.phase == "dusk" and not 0 in game.dusk_order and 1 in game.dusk_order, "at dusk no moth comes to a weed")
	await create_timer(0.3).timeout
	ensure(game.shown_glow == [0, 4, 20, 24].reduce(func(sum, i): return sum + g.glows()[i], 0) and game.shown_glow < 0, "the glow it takes comes first (%d)" % game.shown_glow)
	await shot("195_dusk_with_weeds")
	while g.phase == "dusk": await process_frame
	await create_timer(game.SETTLE + 0.1).timeout
	ensure(g.last_glow == g.total(), "and the rest as always")
	await next_night()
	ensure(g.cells[0] == null and g.ground[0] == game.Rules.RICH and game.dawn_gone == [0], "the one that was closed in is gone, and leaves rich soil")
	ensure(game.dawn_runs == [[4, 9, "murk"], [20, 15, "murk"], [24, 19, "murk"]], "the others spread")
	while game.t < game.dawn_at + 0.45: await process_frame
	await shot("196_withering")
	var going: Color = await around(plot(0))
	game.dawn_gone = []
	await process_frame
	ensure(apart(going, await around(plot(0))) > 0.05, "it can be seen withering")
	game.dawn_gone = [0]
	while game.t < game.dawn_at + 1.4: await process_frame
	await shot("197_rich_soil")
	await create_timer(game.DAWN).timeout
	await process_frame
	ensure(game.said[1] == game.C.GROUND["+"].text, "what rich soil does is said until something grows there")
	var dark: Color = await around(plot(6) + Vector2(0.36, 0.36) * game.plot_size)
	ensure(apart(await around(plot(0) + Vector2(0.36, 0.36) * game.plot_size), dark) > 0.12, "it looks different from other soil")
	await touch(plot(0))
	ensure(game.note_text == game.C.GROUND["+"].text, "and says so when tapped")
	g.offer = ["candle", "wall", "huddle"]
	await touch(game._card(0).get_center())
	await touch(plot(0))
	ensure(g.charms == ["warm_soil"] and g.glows()[0] == 7 + 4 and "rich" in game.data.seen, "a Candlecap glows 4 more there, and nothing more needs to be said")
	# A patch with one bare plot left, and moths that want nothing to do with it.
	g.invite(["magpie", "truelove", "brick", "ghost"])
	g.night = 4
	for i in [2, 6, 7, 8, 11, 13, 14, 16, 17, 21, 22]: g.cells[i] = {"k": ["huddle", "gossip", "lantern"][i % 3], "age": 1, "bonus": 0}
	g.cells[23] = {"k": "murk", "age": 0, "bonus": 0}
	g.cells[18] = {"k": "murk", "age": 0, "bonus": 0}
	g.cells[10] = null
	ensure(g.withering() == [4, 9, 18, 19, 23, 24] and g.runners() == [[15, 10]], "two patches are closed in, and the third has one plot left")
	g.helper = "magpie"
	await touch(plot(9), plot(10))
	ensure(g.is_weed(9) and g.cells[10] == null, "it can't be carried away")
	g.helper = "truelove"
	game.note_until = 0.0
	await touch(plot(7), plot(9))
	ensure(g.ties.is_empty() and game.note_text == "No moth will touch murkweed.", "or be tied to anything")
	game.note_until = 0.0
	g.invite([])
	await touch(plot(12))
	await shot("198_three_patches")
	# With the last seed of a garden, and then on the map.
	for i in 25:
		if g.can_grow(i): g.cells[i] = {"k": "elder", "age": 4, "bonus": 9}
	g._lay("+..++.......+...........+")
	g.offer = ["candle"]
	g.night = 7
	g.seeds_left = 1
	await touch(game._card(0).get_center(), plot(12) + Vector2(0, game.DRAG_LIFT))
	if g.phase == "plant":
		game.armed = 12
		game.picked = 0
		game._plant(12)
	while g.phase == "dusk": await touch(Vector2(360, game.top + 180))
	await create_timer(game.SETTLE + 1.5).timeout
	ensure(g.phase == "won" and game.new_light and game.data.best.get(g.difficulty, {}).get("glow", 0) != g.last_glow, "the garden can be finished with weeds in it, and is no record")
	await shot("199_hollow_lit")
	await press_go()
	await create_timer(game.Road.WALK + game.Road.BLOOM + 1.0).timeout
	await touch(game.Road.spot(game, "hollow"))
	await shot("200_hollow_on_the_map_lit")
	ensure(game.Road.ground_of("hollow", game.data.road).count("+") == 5 and not "murk" in game.Road.planted(game.data.road.hollow), "the map keeps the rich soil, and no weed grows on into the land")
	await touch(game.Road.spot(game, "well"))
	await press_go()
	await touch(packed(9))
	ensure(game.screen == "pack" and game.along_at < 0 and game.note_text == game.C.WEED_TEXT, "a weed doesn't come along")
	await shot("201_weeds_stay")
	# Without rich soil the ground is plain, but it is no garden to compare with others.
	game.data.best = {}
	game._new_run("hollow")
	game.note_until = 0.0
	await create_timer(0.1).timeout
	ensure(game.said == ["Murk Hollow", game.C.PLACES.hollow.about], "without a plant that came along, the first line is about the weeds")
	game.r.night = 2
	game.r.seeds_left = 1
	game.picked = 0
	game._plant(12)
	while game.r.phase == "dusk": await touch(Vector2(360, game.top + 180))
	ensure(game.r.phase == "lost" and game.r.ground == game.Rules.PLAIN and game.data.best.is_empty(), "a lost garden with weeds is no record either")
	game._to_menu()
	game.data.road = {}

## Lights the first places on the road, each with a full garden, and leaves for the menu.
func light_road(n: int) -> void:
	game.data.road = {}
	for p in game.C.PLACES.keys().slice(0, n):
		game._new_run(p)
		for i in 25:
			if game.r.can_grow(i): game.r.cells[i] = {"k": game.C.PLANTS.keys()[(i * 5 + p.length()) % 9], "age": 0, "bonus": 0}
		game.r.last_glow = 400
		game.Road.remember(game.data.road, game.r)
	game.data.run = {}
	game.screen = "menu"
	seed(1)  # So that a new place on the road doesn't change what is dealt in the pictures after this.

func in_view(place: String) -> bool:
	var y: float = game.Road.spot(game, place).y
	return y > game.Road._window(game).x and y < game.Road._window(game).y

## The map follows the thumb, and past the Moon Well there are mounds and old plants.
func far_road() -> void:
	light_road(7)
	game._to_road()
	ensure(game.place == "barrows" and in_view("barrows") and in_view("well"), "the map opens where the road goes on")
	await shot("32_far_road")
	var at: Vector2 = game.Road.spot(game, "barrows")
	var was: float = game.map_y
	game._down(at)
	for i in 5:
		game._drag(at - Vector2(0, 40 * (i + 1)))
		await process_frame
	ensure(absf(game.map_y - (was - 200)) < 1.0 and game.Road.spot(game, "barrows").distance_to(at - Vector2(0, 200)) < 1.0, "the map moves with the thumb")
	at = game.Road.spot(game, "ford")
	game._up(at)
	ensure(game.place == "barrows", "letting go after that chooses nothing")
	was = game.map_y
	await create_timer(0.15).timeout
	ensure(game.map_y < was, "it glides on a little")
	await create_timer(2.5).timeout
	was = game.map_y
	await create_timer(0.2).timeout
	ensure(game.map_y == was and game.map_speed == 0, "and comes to rest")
	await touch(game.Road.spot(game, "ford"))
	ensure(game.place == "ford", "a tap on a moved map chooses what is under the thumb")
	for far in [4000.0, -4000.0]:
		await touch(Vector2(300, 400), Vector2(300, 400 + far))
		await create_timer(0.1).timeout
		ensure(game.map_y == (game.Road.reach(game) if far > 0 else 0.0) and in_view("home" if far > 0 else "meadow"), "it stops at the %s of the road" % ("end" if far > 0 else "start"))
	# Move the pond behind the closer look, and try to tap it there.
	game.map_y += game.bottom - 340 - game.Road.spot(game, "pond").y
	var place_was: String = game.place
	await process_frame
	await process_frame
	await touch(game.Road.spot(game, "pond"))
	ensure(game.place == place_was and place_was != "pond" and game.Road.spot(game, "pond").y > game.bottom - 372, "a place behind the closer look can't be touched")
	game.data.road.erase("well")
	game.data.level = "gentle"
	game._new_run("well", "candle")
	await end_garden(true)
	await press_go()
	await create_timer(0.8).timeout
	ensure(game.Road.walking(game) and in_view("well"), "the moths stay in view on their way")
	var light: float = await land("ford")
	ensure(light > 0.5 and await land("well") < 0.35, "the places behind them keep their plants meanwhile (%.2f)" % light)
	was = game.map_y
	await create_timer(2.6).timeout
	ensure(game.place == "barrows" and in_view("barrows") and game.map_y > was + 50 and game.map_goal < 0, "then the map shows the next place")
	# Mounds.
	game._new_run("barrows")
	await touch(plot(6))
	ensure(game.note_text == game.C.GROUND["^"].text, "tapping a bare mound says what it does")
	game.r.offer = ["hermit", "candle", "wall"]
	for i in [7, 11, 12, 5]: game.r.cells[i] = {"k": "huddle", "age": 0, "bonus": 0}
	await touch(game._card(0).get_center())
	await touch(plot(6))
	ensure(game.r.glows()[6] == 9 and game.r.glows()[7] == 1, "a plant on a mound touches nothing")
	await shot("33_mounds")
	# Old plants.
	light_road(10)
	game._to_road()
	await touch(game.Road.spot(game, "court"))
	await press_go()
	await touch(packed(6))
	ensure(game.screen == "pack" and game.along_at < 0 and game.note_text == game.C.OLD_TEXT, "an old plant doesn't come along")
	await touch(packed(5))
	ensure(game.along_at == 5, "the ones you planted do")
	await shot("34_pack_old")
	game._new_run("bells", "candle")
	var left: int = game.r.seeds_left
	await touch(game._card(0).get_center())
	await touch(plot(6))
	ensure(game.r.cells[6].k == "choir" and game.r.seeds_left == left and game.note_text == game.C.OLD_TEXT, "an old plant can't be replaced")
	await touch(game._card(1).get_center(), plot(8) + Vector2(0, game.DRAG_LIFT))
	ensure(game.r.cells[8].k == "choir" and game.r.seeds_left == left, "nor by dragging a seed onto it")
	game.picked = -1
	game.note_until = 0.0
	await touch(plot(6))
	ensure(game.armed == 6 and game._glows_ahead() == game.r.glows(), "a tap on it says what it does")
	await shot("35_old_plant")
	game.r.offer = ["choir", "candle", "wall"]
	await touch(game._card(0).get_center())
	game._down(plot(7))
	ensure(game._glows_ahead()[6] == 6 and game._glows_ahead()[7] == 6 and game._glows_ahead()[8] == 6, "a seed between two old bells links them")
	await shot("36_old_bells")
	game._up(plot(7))
	await end_garden(true)
	ensure(game.r.phase == "won", "a garden with old plants can be finished")
	await shot("37_old_bells_lit")

## How bright the picture is where the plants are, from 0 to 1.
func garden_light() -> float:
	await look()
	var sum := 0.0
	for i in 25:
		for d in [Vector2(-9, 0), Vector2(0, -9), Vector2(9, 0), Vector2(0, 9)]: sum += color(plot(i) + d).get_luminance()
	return sum / 100.0

## Ends a full garden for real, with impatient taps where the new garden button comes up.
func finish(level: String, name: String) -> void:
	game._to_menu()
	game.data.level = level
	game._new_run()
	# Night 2 on Wild with too little, or night 7 on Gentle with plenty.
	var win := level == "gentle"
	var best: bool = win or not game.data.best.is_empty()
	game.r.night = 7 if win else 2
	game.r.moons[6] = "beam"
	for i in 25: game.r.cells[i] = {"k": game.C.PLANTS.keys()[(i * 4 + i / 5) % 9], "age": 0, "bonus": 6 if win else 0}
	if not win:
		for i in [0, 1, 2, 3, 5, 8, 9, 10, 14, 15, 17, 20, 21, 23, 24]: game.r.cells[i] = null
	game.r.seeds_left = 1
	game.r.offer = ["candle"]
	game.picked = 0
	var before: float = await garden_light()
	game._plant(12)
	var garden: Array = game.r.cells
	var button := Vector2(game.size.x * 0.6, game.bottom - 55)
	var stop: float = game.t + 8.0
	while game.t < stop:
		await touch(button)
		await create_timer(0.1).timeout
		# Until just before touches count, when the button is already there.
		if game.r.phase != "dusk": stop = minf(stop, game.ready_at - 0.1)
	ensure(game.r.phase == ("won" if win else "lost"), "%s ends the garden" % name)
	ensure(is_same(garden, game.r.cells), "impatient taps don't throw it away")
	await create_timer(0.5).timeout
	await shot(name + "_early")
	await create_timer(3.2).timeout
	# About 0.9 to 1 of it here. A lost garden is a little dimmer, and moths come and go.
	ensure(await garden_light() > before * 0.6, "the finished garden can still be seen")
	await shot(name)
	await touch(game.areas[0][0].get_center())
	ensure(game.overlay == "charms", "the charms can be looked up at the end")
	game._back()
	ensure(game.new_best == best, "it is called a best only when it beats an earlier one")
	await touch(button)
	ensure(game.r.phase == "plant" and game.r.night == 1, "a tap after that starts a new garden")

## Closes the game and opens it again with this save.
func reopen(save: Dictionary) -> void:
	game.queue_free()
	await process_frame
	Save.write(save)
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.3).timeout
	game.sound.on = false

## A new version that waits: said on the menu, hinted at elsewhere, never in a garden, and one tap starts it.
func updates() -> void:
	var u: Node = game.updates
	var script := GDScript.new()
	script.source_code = "extends 'res://game/update.gd'\nvar restarts := 0\nfunc restart(): restarts += 1"
	script.reload()
	game.updates = script.new()
	game.add_child(game.updates)
	ensure(u.shell == null and u.version > 0 and u.status() == "Version %d" % u.version, "without a shell the menu shows just the version")
	var next: int = u.version + 1
	Packs.write({"current": next, "previous": 0, "bad": [], "tries": 0})
	FileAccess.open(Packs.path(next), FileAccess.WRITE).store_string("pack")
	game._new_run()
	game.r.start(5, "gentle")
	await touch(game._card(0).get_center())
	await touch(plot(12))
	await create_timer(1.0).timeout
	ensure(game.updates.waiting == next, "the game notices a new version while you play")
	var spot := Vector2(game.size.x / 2, game.bottom - 634)
	await touch(spot)
	ensure(game.overlay == "" and game.screen == "play", "but a garden is not interrupted")
	game.note_until = 0.0
	game._to_road()
	await shot("140_update_hint")
	await touch(Vector2(107, game.bottom - 55))
	ensure(game.screen == "menu" and game.updates.restarts == 0, "the way from the map to the menu is the same")
	await shot("141_update_ready")
	var kept: Dictionary = game.data.run.duplicate(true)
	await touch(spot)
	await shot("142_update_starts")
	game._back()
	await touch(Vector2(game.size.x / 2, game.bottom - 508))
	ensure(game.overlay == "update" and game.screen == "menu", "nothing else happens while it starts")
	await create_timer(1.2).timeout
	ensure(game.updates.restarts == 1, "one tap starts the new version")
	ensure(kept.cells[12] != null and JSON.stringify(Save.read().run) == JSON.stringify(JSON.parse_string(JSON.stringify(kept))), "the garden is in the save by then")
	for f in DirAccess.get_files_at(Packs.DIR): DirAccess.remove_absolute(Packs.DIR + f)
	game.updates.queue_free()
	# The next version opens that save. Here it has nothing new to do, see whats_new.
	var save := Save.read()
	ensure(int(save.version) == u.version, "the save knows which version wrote it")
	save.version = u.version - 1
	save.news = u.version
	await reopen(save)
	ensure(game.just_updated and game.updates.waiting == 0, "a version that is new here says so")
	await shot("143_updated")
	await press(0)
	ensure(game.screen == "play" and game.r.cells[12] != null, "and the garden goes on")
	game._to_menu()
	ensure(not game.just_updated, "it says so until you leave the menu")
	var again: Control = load("res://game/main.tscn").instantiate()
	root.add_child(again)
	ensure(not again.just_updated, "and only once")
	again.queue_free()

## After an update the menu says what there is to do now, and leads there.
func whats_new() -> void:
	var now: int = game.updates.version
	var spot := Vector2(game.size.x / 2, game.bottom - 634)
	var names := func(): return game.news.map(game.Road.news_name)
	var tap_box := func():
		for i in 2: await process_frame  # What can be touched is worked out when the menu is drawn.
		await touch(spot)
	var fits := func(text: String, px: int, room: float): return game.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room
	light_road(6)
	game.data.moths = []
	game.data.helper = ""
	game.data.won = 6
	var save: Dictionary = game.data.duplicate(true)
	save.version = 26
	save.erase("news")
	await reopen(save)
	ensure(game.data.news == 0 and names.call() == ["Murk Hollow", "Moths with a wish"] and game.news_ahead, "a save from before knows of no news, and what is further on stays a secret")
	await shot("210_whats_new")
	ensure(apart(color(spot + Vector2(0, -50.5)), game.LEAF) < 0.1, "a green box says that there is something new")
	await tap_box.call()
	ensure(game.screen == "news" and Save.read().news == now, "a tap tells more, and the save remembers that")
	await shot("211_news")
	# What is drawn on the left of a card, from its middle, in parts of its height.
	var drawn := func(card: int, at: Vector2):
		var box: Rect2 = game.areas[card][0]
		return box.position + Vector2(box.size.y, box.size.y) / 2 + at * (box.size.y - 44)
	ensure(brightest(drawn.call(0, Vector2(-0.4, -0.4))) > brightest(drawn.call(0, Vector2.ZERO)) + 0.1, "a card shows the ground of its place, here with a weed in the corner")
	ensure(range(3).all(func(i): return brightest(drawn.call(1, Vector2.from_angle(TAU * i / 3 - PI / 2) * 0.41)) > 0.4), "three moths fly on the card about them")
	game._back()
	ensure(game.screen == "menu", "back leads to the menu")
	await tap_box.call()
	await press(0)
	ensure(game.screen == "road" and game.place == "hollow", "a tap on a place leads there")
	await create_timer(2.5).timeout
	ensure(game.Road._window(game).x < game.Road.spot(game, "hollow").y and game.Road.spot(game, "hollow").y < game.Road._window(game).y, "and the map shows it")
	await shot("212_shown_on_the_map")
	game._back()
	ensure(game.screen == "menu" and game.news.size() == 2, "the other one can still be looked at")
	await shot("213_news_were_read")
	ensure(apart(color(spot + Vector2(0, -50.5)), game.LEAF) > 0.3, "but the box is quiet now")
	ensure(brightest(spot + Vector2(0, -19)) > 0.6, "and still says what it is")
	await tap_box.call()
	await press(1)
	ensure(game.screen == "moths", "the moths have a page of their own")
	game._back()
	ensure(game.screen == "road" and game.place == "well", "from where the road goes on")
	game.data.road.hollow = game.data.road.meadow
	game._back()
	ensure(names.call() == ["Moths with a wish"], "what was done is no news any more")
	await reopen(Save.read())
	ensure(game.news.is_empty() and not game.just_updated, "what was read isn't told again")
	await tap_box.call()
	ensure(game.screen == "menu", "and nothing is there to tap")
	# All of it at once, for someone who comes back after a long time.
	light_road(game.C.PLACES.size())
	for p in ["hollow", "home"]: game.data.road.erase(p)
	save = game.data.duplicate(true)
	save.version = 0
	save.news = 0
	await reopen(save)
	ensure(game.just_updated and not game.news_ahead and game.news == game.C.NEWS, "someone who comes back after a long time hears of everything")
	await shot("214_all_the_news_on_the_menu")
	var line: String = "New: " + ", ".join(names.call())
	ensure(line.ends_with(game._news_names(game.size.x - 210)) and fits.call(line, 27, game.size.x - 130), "the names of it all fit on the box")
	ensure(brightest(spot + Vector2(-game.FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x / 2, 24)) > 0.6, "and are called new")
	await tap_box.call()
	await shot("215_all_the_news")
	var rest := Vector2(24 + game.FONT.get_string_size("Tap one to go there. More", HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x, game.top + 72)
	var bare := brightest(rest)
	game.news.append(game.C.NEWS[0])
	ensure(game._news_names(game.size.x - 210) == "Murk Hollow and 3 more", "and where they don't, it says how many more")
	game.news.pop_back()
	game.news_ahead = true
	await shot("216_more_news_ahead")
	ensure(brightest(rest) > bare + 0.3, "it says if there is more further down the road")
	ensure(fits.call("Tap one to go there. More waits down the road.", 26, game.size.x - 48), "and so does the line above them")
	ensure(game.areas[game.C.NEWS.size() - 1][0].end.y < game.areas[-1][0].position.y and game.areas[0][0].position.y > game.top + 90 and range(1, game.C.NEWS.size()).all(func(i): return game.areas[i - 1][0].end.y < game.areas[i][0].position.y), "every card has its place")
	# Someone who has not come far, and has found a moth already.
	light_road(1)
	save = game.data.duplicate(true)
	save.moths = ["magpie"]
	save.version = 26
	save.news = 0
	await reopen(save)
	ensure(game.news.is_empty() and game.news_ahead, "a place that can't be reached yet is only hinted at")
	await shot("217_news_ahead")
	ensure(brightest(spot + Vector2(0, 24)) > 0.4, "in a line under the version")
	# Nothing gets between the player and the next version.
	save.moths = []
	await reopen(save)
	ensure(game.news.size() == 1, "news again")
	game.data.road = {}
	game._read_news()
	await shot("219_one_moth_near")
	var side := range(-20, 21).map(func(i): return color(drawn.call(0, Vector2(-0.47, i * 0.01))).get_luminance())
	ensure(brightest(drawn.call(0, Vector2.ZERO)) > 0.4 and side.max() < 0.3, "moths that are still far away aren't shown")
	game._back()
	game.data.news = 0
	game.updates.waiting = now + 1
	await shot("218_one_after_the_other")
	ensure(not game.areas.any(func(a): return a[1] == game._read_news) and game.areas.any(func(a): return a[1] == game._start_update), "a version that waits comes first")
	game.updates.waiting = 0
	save.played = 0
	await reopen(save)
	ensure(game.news.is_empty() and not game.news_ahead and game.data.news == now, "for someone who never played nothing is new")

## Plants from the road, in a garden that has all four. No garden starts with them yet.
func found() -> void:
	var g := with_moth("oldlady")
	game.data.seen.append("oldlady")
	g.start(5, "steady", "", "", ["oldlady"], {"candle": "shade", "choir": "bean", "gossip": "echo", "elder": "arch"})
	game._enter()
	for k in [[0, "huddle"], [1, "shade"], [6, "wall"], [7, "arch"], [8, "wall"], [10, "bean"], [11, "lantern"], [13, "mirror"], [18, "huddle"]]:
		g.cells[k[0]] = {"k": k[1], "age": 0, "bonus": 0}
	g.night = 3
	g.offer = ["echo", "shade", "bean"]
	await shot("220_plants_from_the_road")
	ensure([1, 7, 10].map(func(i): return g.glows()[i]) == [13, 12, 2 * 3 + 2], "each of them glows by its own rule")
	await touch(game._card(0).get_center())
	game._down(plot(14))
	await process_frame
	var said: Array = game._glows_ahead()
	ensure(said[10] == 8 + 2 and said[14] == said[10] and game.said[0] == "+12 glow", "an Echo across from a bean shows beforehand that both gain")
	await shot("221_echo_shown")
	game._up(plot(14))
	ensure(g.cells[14].k == "echo" and g.glows() == said, "and then they do")
	for i in [1, 7, 10, 14]:
		await touch(plot(i))
		var p: Dictionary = game.C.PLANTS[g.cells[i].k]
		ensure(game.said == [p.name, p.text], "a tap says what it does: " + p.name)
		if i == 10: await shot("222_what_a_bean_does")
	g.charms = ["deep_pockets"]
	g.offer = game.C.FOUND.keys()
	game.armed = -1
	await shot("223_four_of_them")
	for i in 4:
		var room: float = game._card(i).size.x - 20
		ensure(game._split(game.C.PLANTS[g.offer[i]].text, 22, room).size() <= 4, "its rule fits on a small card: " + g.offer[i])
	var at: Vector2 = game._perch().get_center()
	await touch(at)
	await shot("224_nine_with_them")
	ensure(color(game._tile(6).get_center() + Vector2(-4.8, -21.8)).get_luminance() > 0.95, "a tile shows what is dealt, and not what stayed behind")
	var side: Rect2 = game._tile(4)
	ensure(range(94, 108, 2).all(func(y): return apart(color(Vector2(side.end.x - 5, side.position.y + y)), color(Vector2(side.end.x - 5, side.position.y + 70))) < 0.05), "and a long name stays inside of it")
	await touch(game._tile(0).get_center())
	ensure(game.chosen == "shade" and not "candle" in g.choices(), "the moth with every kind has them, and none that stayed behind")
	await touch(game._tile(8).get_center())
	ensure(game.chosen == "arch", "each in the place of another")
	await touch(at)
	# The next morning, and what a charm of their own does.
	g.night = 1
	g.charms = []
	g.phase = "charm"
	g.charm_offer = ["soft_dark", "keystone", "bean_poles"]
	await create_timer(0.1).timeout
	ensure(game.said[1] == "Keep one charm. New seeds tomorrow: Runner Bean, Lanternroot, Arch.", "the evening before, they are said to come instead of the others")
	await shot("225_their_charms")
	await touch(game._card(1).get_center())
	ensure(game._glows_ahead()[7] == g.glows()[7] + 4, "a charm about one of them shows on it")
	await touch(game._card(1).get_center())
	ensure(g.charms == ["keystone"] and g.night == 2, "and can be kept")
	ensure(g.offer.all(func(k): return k in g.choices(2)), "then they are dealt")
	game._store()
	await reopen(Save.read())
	game._continue()
	ensure(game.r.to_dict() == g.to_dict() and game.r.choices() == g.choices(), "closing the game keeps which nine they are")
	game._to_menu()
	game.data.run = {}
	game._new_run()
	ensure(game.r.instead.is_empty(), "and the next garden has the old nine")
	game._to_menu()

## Wild plants along the road: nothing of them for players yet. Then on the map, in the garden, and yours if you keep one to the end.
func wild_plants() -> void:
	# Is a plant of this kind in the last picture, at this spot or at the corner of a place on the map?
	var shows := func(kind: String, at: Vector2) -> bool:
		return range(225).any(func(i): return apart(color(at + Vector2(i % 15 - 7, i / 15 - 7) * 2), game.Art.HUE[kind]) < 0.03)
	var sign := func(place: String) -> Vector2: return game.Road.spot(game, place) + Vector2(1, -1) * game.Road._side(game) * 0.5
	# Is this color anywhere in this part of the last picture?
	var has := func(col: Color, from: Vector2, room: Vector2) -> bool:
		return range(int(room.x / 2) * int(room.y / 2)).any(func(i): return apart(color(from + Vector2(i % int(room.x / 2), i / int(room.x / 2)) * 2), col) < 0.03)
	# Up close, a line says so beside a small picture of it, so far above the lower edge.
	var told := func(kind: String, up: float) -> Array:
		var row := Vector2(game.size.x * 0.4, game.bottom - 134 - up - 8)
		return [game.Art.HUE[kind].lightened(0.3), game.Art.HUE[kind]].map(func(col): return has.call(col, row, Vector2(game.size.x * 0.55, 16)))
	# Does it stand in tall grass here?
	var grassy := func(at: Vector2) -> bool: return has.call(game.Art.HUE.lantern, at - Vector2(50, 50), Vector2(100, 100))
	# Is this written in the middle of the screen, at this height, and nothing longer?
	var written := func(text: String, px: int, y: float) -> bool:
		var wide: float = game.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var bright := func(x: float) -> float: return range(150).map(func(i): return color(Vector2(x + i % 6 * 2, y + (i / 6 - 12) * 2)).get_luminance()).max()
		return bright.call((game.size.x - wide) / 2) > 0.4 and bright.call((game.size.x + wide) / 2 - 12) > 0.4 and bright.call((game.size.x - wide) / 2 - 16) < 0.35 and bright.call((game.size.x + wide) / 2 + 4) < 0.35
	var title := func(lines: int) -> float: return (game.board.end.y + game.bottom - 110) / 2 - 22 * lines
	ensure(not game.C.wild_ones, "players see nothing of the wild plants until the switch is on")
	light_road(3)
	game.data.moths = []
	game.data.helper = ""
	game.data.won = 3
	game.data.level = "gentle"
	game._new_run("pools")
	ensure(game.r.prize == "" and game.r.cells[8] == null, "and find none in a garden")
	game._to_menu()
	game.data.run = {}
	game._to_road()
	await touch(game.Road.spot(game, "pools"))
	await create_timer(0.5).timeout
	await look()
	ensure(not shows.call("shade", sign.call("pools")) and not shows.call("echo", sign.call("pillars")), "nor on the map")
	game.C.wild_ones = true
	await shot("230_wild_on_the_map")
	ensure(shows.call("shade", sign.call("pools")) and shows.call("echo", sign.call("pillars")), "then one stands at the corner of each place that has one and is open")
	# Its dot in the small bed on the map.
	var dot := func(place: String, i: int) -> Vector2: return game.Road.spot(game, place) + (Vector2(i % 5, i / 5) * 0.16 - Vector2(0.32, 0.32)) * game.Road._side(game)
	ensure(apart(color(dot.call("pools", 8)), game.Art.HUE.shade) < 0.03 and apart(color(dot.call("pools", 12)), game.SOIL_EDGE) < 0.03, "and as a dot in its bed there")
	var bed := Vector2(40, game.bottom - 134 - game.Road.LOOK + 36)
	var in_bed := func(i: int) -> Vector2: return bed + (Vector2(i % 5, i / 5) + Vector2(0.5, 0.5)) * (game.Road.LOOK - 72) / 5
	ensure(told.call("shade", 152) == [true, true], "and says so, over the wish of the moth there")
	ensure(shows.call("shade", in_bed.call(8)) and not shows.call("shade", in_bed.call(12)), "up close it shows which plot it stands in")
	var was: float = game.map_y
	game.map_y = game.Road.middle(game, "hollow")
	for i in 2: await process_frame
	await look()
	ensure(in_view("hollow") and not game.Road.is_open("hollow", game.data.road) and not shows.call("arch", sign.call("hollow")), "one further on is still a secret")
	game.map_y = was
	for i in 2: await process_frame
	await touch(game.Road.spot(game, "pillars"))
	await shot("231_echo_on_the_map")
	await touch(game.Road.spot(game, "pools"))
	await press_go()
	await touch(packed(0))
	await shot("232_wild_ahead")
	ensure(range(20).any(func(i): return shows.call("shade", Vector2(110 + i * 8, game.top + 14 + (clampf(game.bottom - game.top - 1070, 150, 210) - 28) * 0.3))), "and so does the way there")
	await press_go()
	var g: Object = game.r
	ensure(g.prize == "shade" and g.cells[8] == {"k": "shade", "age": 0, "bonus": 0} and g.total() == 13, "it stands in the garden from the start")
	g.moons = []
	await create_timer(0.1).timeout
	ensure(game.said[0].ends_with(" came along"), "what came along is said first")
	g.offer = ["wall", "candle", "huddle"]
	await touch(game._card(0).get_center())
	await touch(plot(0))
	ensure(game.said[0] == "Lackey wishes for", "then what the moth wants")
	g.offer = ["wall", "candle", "huddle"]
	await touch(game._card(0).get_center())
	await touch(plot(24))
	ensure(game.said == ["Nightshade grows wild here", "Keep it to the end, and its seeds are yours."], "and then what to do with the wild plant")
	await create_timer(0.5).timeout
	await shot("233_wild_in_the_garden")
	ensure(grassy.call(plot(8)) and not grassy.call(plot(24)), "it stands in tall grass")
	g.offer = ["wall", "candle", "huddle"]
	await touch(game._card(0).get_center())
	await touch(plot(20))
	ensure(not "wild" in game.said[0] and g.seeds_left == 2, "that is not said for ever")
	g.seeds_left = 3
	g.night = 2
	await create_timer(0.1).timeout
	ensure(not "wild" in game.said[0], "nor on another night")
	g.night = 1
	g.cells[20] = null
	g.cells[8] = null
	await create_timer(0.1).timeout
	ensure(not "wild" in game.said[0], "nor once it is gone")
	g.cells[8] = {"k": "shade", "age": 0, "bonus": 0}
	await touch(plot(8))
	ensure(game.said == ["Wild Nightshade", "Glows 13. Neighbors lose 3.\nKeep it to the end for its seeds."], "a tap on it says so again")
	await shot("234_wild_tapped")
	g.offer = ["wall", "candle", "huddle"]
	await touch(game._card(1).get_center())
	await touch(plot(0))
	ensure(game.said[1] == "Replaces Wallflower. Tap again.", "other plants are only plants")
	await touch(plot(8))
	ensure(game.said[1] == "Replaces the wild Nightshade. Tap again." and g.has_prize(), "but digging this one up is called what it is")
	await shot("235_wild_replaced")
	game._store()
	await reopen(Save.read())
	game._continue()
	ensure(game.r.to_dict() == g.to_dict() and game.r.prize == "shade", "closing the game keeps it")
	g = game.r
	await touch(game._card(1).get_center())
	await touch(plot(8))
	await touch(plot(8))
	ensure(g.cells[8].k == "candle" and not g.has_prize(), "it can be dug up like any other")
	await end_garden(true)
	ensure(g.phase == "won" and game.new_seeds == "" and Save.read().seeds == [] and game.Road.prize_at("pools", game.data) == "shade", "and then nothing is found, but it will stand there again")
	game._new_run("pools")
	await end_garden(false)
	ensure(game.r.phase == "lost" and game.r.has_prize() and game.new_seeds == "" and Save.read().seeds == [], "nor in a garden that was lost")
	await press_go()
	g = game.r
	ensure(g.prize == "shade" and g.has_prize(), "trying again starts with it, too")
	await end_garden(true)
	ensure(g.phase == "won" and game.new_seeds == "shade" and Save.read().seeds == ["shade"], "kept to the end of a garden that was won, its seeds are yours")
	await create_timer(0.7).timeout
	await shot("236_seeds_on_their_way")
	ensure(has.call(game.Art.HUE.shade.lightened(0.35), plot(8) - Vector2(160, 170), Vector2(320, 190)), "they rise from the plant")
	await create_timer(2.6).timeout
	await shot("237_found")
	ensure(written.call("You found Nightshade", 54, title.call(2)) and written.call("You kept it to the end, and its seeds are yours.", 31, title.call(2) + 58), "and it says so")
	await press_go()
	await create_timer(3.0).timeout
	await touch(game.Road.spot(game, "pools"))
	await shot("238_found_on_the_map")
	ensure(game.Road.prize_at("pools", game.data) == "" and not shows.call("shade", sign.call("pools")) and shows.call("echo", sign.call("pillars")), "it is gone from the map, and the other is still there")
	game._new_run("pools")
	ensure(game.r.prize == "" and game.r.cells[8] == null and game.new_seeds == "", "and from its place")
	# A wish that comes true in the same garden.
	game._new_run("pillars")
	g = game.r
	ensure(g.prize == "echo" and g.glows()[12] == 0, "an Echo in the middle copies nothing")
	await end_garden(true)
	ensure(game.new_seeds == "echo" and game.new_friend == "", "it can be kept without a wish")
	await create_timer(2.6).timeout
	await shot("239_echo_found")
	game.data.seeds = []
	game._new_run("pillars")
	g = game.r
	for i in [0, 1, 2, 3, 4]: g.cells[i] = {"k": "gossip", "age": 0, "bonus": 0}
	g.night = 7
	g.cells[10] = {"k": "candle", "age": 0, "bonus": 999}
	g.seeds_left = 1
	game.picked = 0
	game._plant(24)
	while g.phase == "dusk": await touch(Vector2(360, game.top + 180))
	await create_timer(3.4).timeout
	ensure(game.new_friend == "herald" and game.new_seeds == "echo" and Save.read().seeds == ["echo"] and Save.read().moths == ["herald"], "and together with one")
	await shot("240_found_with_a_wish")
	ensure(written.call("And the seeds of the wild Echo are yours.", 31, title.call(3) + 58 + 2 * 42), "which leaves a line for it")
	# Further on, one stands where a weed would be, and one among old plants.
	light_road(12)
	game.data.road.erase("hollow")
	game.data.seeds = []
	game.data.won = 12
	game._to_road()
	await touch(Vector2(300, 400), Vector2(300, 400 + game.Road.middle(game, "hollow") - game.map_y))
	await create_timer(1.0).timeout
	await touch(game.Road.spot(game, "hollow"))
	await shot("241_arch_on_the_map")
	ensure(game.place == "hollow" and told.call("arch", 108) == [true, true], "where no moth waits, that is said in its place")
	game._new_run("hollow")
	ensure(game.r.weeds().size() == 3 and game.r.cells[4].k == "arch" and game.r.prize == "arch", "in the Hollow it stands in a corner instead of the weed there")
	await create_timer(0.1).timeout
	await shot("242_arch_in_the_hollow")
	ensure(game.said[0] == "Murk Hollow", "where the weeds matter more at first")
	game.r.seeds_left -= 1
	await create_timer(0.1).timeout
	ensure(game.said[0] == "Arch grows wild here", "but it is said next")
	game._to_menu()
	game.data.run = {}
	light_road(game.C.PLACES.size())
	game.data.moths = game.C.MOTHS.keys()
	game._to_road()
	game.map_y = game.Road.middle(game, "ford")
	for i in 2: await process_frame
	await touch(game.Road.spot(game, "pools"))
	await shot("243_wild_at_a_lit_place")
	ensure(game.place == "pools" and shows.call("shade", sign.call("pools")) and not shows.call("shade", in_bed.call(8)) and apart(color(dot.call("pools", 8)), game.Art.HUE[game.data.road.pools.cells[8]]) < 0.03, "a place that is lit has one too, but not in the garden that grew there")
	game.data.road.pools.cells[8] = ""
	for i in 2: await process_frame
	await look()
	ensure(apart(color(dot.call("pools", 8)), game.SOIL_EDGE) < 0.03, "nor where that has a bare plot")
	game.map_y = game.Road.middle(game, "grove")
	for i in 2: await process_frame
	await touch(game.Road.spot(game, "grove"))
	await shot("244_bean_on_the_map")
	ensure(game.place == "grove" and shows.call("bean", sign.call("grove")), "and so has one far down the road")
	game._new_run("grove", "candle")
	await create_timer(0.1).timeout
	await shot("245_bean_among_old_plants")
	# Moths can carry it, and join it with another. It is still the wild one.
	game.data.seeds = []
	for moth in ["magpie", "alchymist"]:
		game.data.moths = [moth]
		game.data.helper = moth
		game._new_run("pools")
		g = game.r
		g.moons = []
		g.cells[13] = {"k": "candle", "age": 0, "bonus": 0}
		var to := 21 if moth == "magpie" else 13
		game._down(plot(8))
		for i in 3: game._drag(plot(8) + Vector2(0, -game.plot_size * 0.3 * (i + 1)))
		game._drag(Vector2(plot(8).x, game.board.position.y - 40))
		await create_timer(0.1).timeout
		await look()
		ensure(game._lifting() and grassy.call(game.finger), "the thumb takes its grass along: " + moth)
		game._drag(plot(to))
		await create_timer(0.1).timeout
		await shot("246_carried" if moth == "magpie" else "247_joined")
		ensure(grassy.call(plot(to)) and not grassy.call(plot(8) - Vector2(0, 20)), "and the plot it is held over shows it: " + moth)
		game._up(plot(to))
		await process_frame
		ensure(g.has_prize() and g.cells[8] == null, "then it is there: " + moth)
	game._to_menu()
	game.C.wild_ones = false
	game.data.moths = []
	game.data.run = {}

func _go() -> void:
	game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	await create_timer(0.3).timeout
	game.sound.on = false
	await shot("1_menu")
	ensure(not game.just_updated, "someone who never played hears nothing about versions")
	await press(0)
	ensure(game.screen == "play" and game.r.place == "meadow", "the start button opens the first garden on the road")
	game._new_run()
	await shot("2_first_turn")
	game.r.start(5, "gentle")
	await touch(game._card(1).get_center())
	ensure(game.picked == 1, "tapping a seed picks it")
	await touch(plot(12))
	ensure(game.r.cells[12] != null, "tapping a plot plants")
	await touch(game._card(0).get_center(), plot(6) + Vector2(0, game.DRAG_LIFT))
	ensure(game.r.cells[6] != null, "dragging a seed plants above the thumb")
	var left: int = game.r.seeds_left
	await touch(game._card(0).get_center())
	await touch(plot(12))
	ensure(game.r.seeds_left == left, "one tap on a living plant does not replace it")
	var said: Array = game._glows_ahead()
	ensure(said != game.r.glows(), "it shows what replacing would do")
	await shot("3_replace_check")
	await touch(plot(12))
	ensure(said == game.r.glows(), "and those numbers come true")
	ensure(game.r.seeds_left == left - 1, "a second tap replaces it")
	# Android takes a touch away when it becomes a swipe home. Sent through the engine, as on a phone.
	var scale: Vector2 = Vector2(root.size) / game.size
	left = game.r.seeds_left
	for step in 3:
		var e: InputEvent = InputEventScreenDrag.new() if step == 1 else InputEventScreenTouch.new()
		e.position = (game._card(0).get_center() if step == 0 else plot(8) + Vector2(0, game.DRAG_LIFT)) * scale
		if step != 1:
			e.pressed = step == 0
			e.canceled = step == 2
		Input.parse_input_event(e)
		for i in 2: await process_frame
		if step == 1: ensure(game.hover == 8, "a real drag shows where the seed will go")
	ensure(game.r.seeds_left == left and not game.touching, "a touch that Android cancels plants nothing")
	await touch(game._card(0).get_center())
	game._down(plot(7))
	await shot("4_preview")
	game._up(plot(7))
	# The pot: save by tapping, look at it, plant from it, then save by dragging.
	game.r.seeds_left = 4
	left = 4
	var kept: String = game.r.offer[1]
	await touch(game._card(1).get_center())
	await touch(game.pot.get_center())
	ensure(game.r.saved == kept and game.r.offer.size() == 2, "tapping the pot saves the picked seed")
	ensure(game.r.seeds_left == left, "saving a seed costs nothing")
	await touch(game.pot.get_center() - Vector2(16, 10), game.pot.get_center() + Vector2(16, 10))
	ensure(game.picked == 9 and game.r.seeds_left == left, "a shaky tap on the pot only picks its seed")
	await shot("10_pot")
	await touch(plot(24))
	ensure(game.r.cells[24] != null and game.r.cells[24].k == kept and game.r.saved == "", "the saved seed can be planted")
	kept = game.r.offer[0]
	await touch(game._card(0).get_center(), game.pot.get_center() + Vector2(0, game.DRAG_LIFT))
	ensure(game.r.saved == kept, "dragging a seed to the pot saves it")
	game._down(game._card(0).get_center())
	game._drag(game.pot.get_center() + Vector2(0, game.DRAG_LIFT))
	await shot("11_full_pot")
	game._up(game.pot.get_center() + Vector2(0, game.DRAG_LIFT))
	ensure(game.r.saved == kept and game.r.offer.size() == 2, "a full pot refuses another seed")
	await touch(game.pot.get_center(), plot(23) + Vector2(0, game.DRAG_LIFT))
	ensure(game.r.cells[23] != null and game.r.cells[23].k == kept and game.r.saved == "", "the saved seed can be dragged out")
	# On short phones the pot and the bottom row are close enough to mix up.
	kept = game.r.offer[0]
	await touch(game._card(0).get_center(), game.pot.get_center())
	ensure(game.r.saved == kept, "a thumb on the pot saves, even below the bottom row")
	kept = game.r.offer[0]
	await touch(game._card(0).get_center(), plot(24) + Vector2(0, game.DRAG_LIFT))
	ensure(game.r.cells[24].k == kept and game.r.offer.size() == 3, "a seed held over the bottom corner is planted there")
	while game.r.phase == "plant":
		var best := -1
		var bs := 0
		var bp := 0
		for s in game.r.offer.size():
			for p in 25:
				if game.r.cells[p] == null and game.r.preview(game.r.offer[s], p) > best:
					best = game.r.preview(game.r.offer[s], p); bs = s; bp = p
		await touch(game._card(bs).get_center())
		await touch(plot(bp))
	ensure(game.r.phase == "dusk", "dusk follows the last seed")
	await create_timer(1.0).timeout
	await shot("5_dusk")
	await create_timer(3.0).timeout
	ensure(game.r.phase in ["charm", "lost"], "dusk resolves by itself")
	await hurry(0.5, "just after opening the app")
	await hurry(60.0, "later")
	# A garden in progress is only replaced after a second tap.
	var night: int = game.r.night
	game._to_menu()
	await press(2)
	ensure(game.screen == "menu" and int(game.data.run.night) == night, "one tap on the menu keeps the garden")
	game.data.level = "wild"
	await shot("12_replace_garden")
	ensure(game.run_level() == "Gentle", "the menu says which level that garden is on, whatever is chosen for the next")
	game.data.level = "gentle"
	game._back()
	ensure(game.overlay == "", "back cancels it")
	await press(2)
	await press(1)
	ensure(game.screen == "play" and game.r.night == 1, "a second tap starts a new one")
	var bots = load("res://tests/bots.gd")
	# Jump to a full late garden for the busiest screens.
	for seed_value in range(1, 60):
		game.r = bots.play(seed_value, "gentle", "greedy")
		if game.r.phase == "won": break
	game.r.phase = "plant"; game.r.seeds_left = 3; game.r.charms = ["deep_pockets", "heartwood", "compost"]
	game.r._deal(); game.r.saved = "mirror"
	await shot("6_late_garden")
	# A seed held over a full garden shows what every plant would become.
	game._down(game._card(0).get_center())
	for i in 4: game._drag(game._card(0).get_center().lerp(plot(12) + Vector2(12, 10 + game.DRAG_LIFT), (i + 1) / 4.0))
	said = game._glows_ahead()
	ensure(game.hover == 12 and said != game.r.glows(), "holding a seed over the garden changes the numbers")
	await shot("14_seed_shown")
	game._drag(game._card(0).get_center())
	ensure(game._glows_ahead() == game.r.glows(), "moving it away puts them back")
	game._drag(plot(12) + Vector2(0, game.DRAG_LIFT))
	game._up(plot(12) + Vector2(0, game.DRAG_LIFT))
	ensure(said == game.r.glows(), "letting go makes them true")
	game.r.phase = "charm"; game.r.night = 2; game.r.last_glow = 61; game.r.charm_offer = ["compost", "ivy_brick", "harmony"]
	await shot("7_charm")
	await touch(game._card(1).get_center())
	await shot("13_charm_shown")
	await press(1)
	ensure(game.overlay == "charms", "the charms you have can be looked up while choosing")
	game._back()
	await moons()
	await road()
	await moths()
	await updates()
	game.data.best = {}
	await finish("wild", "9_lost")
	game.data.best = {"wild": {"night": 1, "glow": 20}}
	await finish("wild", "15_lost_best")
	ensure(game.data.best.wild.night == 2, "getting further than before is remembered")
	await finish("gentle", "8_won")
	ensure(game.data.best.gentle.night == 8, "a finished garden is remembered")
	await swarm()
	await home()
	await murk()
	await whats_new()
	await found()
	await wild_plants()
	# Time differs from one machine to the next, but this doesn't. It was about 1270 before version 9.
	ensure(busiest[0] < 250, "the busiest screen stays light for old phones (%d draw calls in %s)" % busiest)
	ensure(error() == "", "no errors on the way")
	done = true
	quit(1 if bad else 0)
