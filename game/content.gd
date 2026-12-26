extends RefCounted
## Every plant and charm. No class_name anywhere in game/: update packs cannot
## refresh Godot's global class list, so files are always reached by preload.

const PLANTS := {
	"candle": {"name": "Candlecap", "text": "Glows 4, anywhere.", "night": 1},
	"huddle": {"name": "Huddlebud", "text": "1, plus 2 for each neighbor.", "night": 1},
	"hermit": {"name": "Hermit Lily", "text": "9, minus 3 for each neighbor.", "night": 1},
	"wall": {"name": "Wallflower", "text": "5 on an edge, 7 in a corner, 1 inside.", "night": 1},
	"choir": {"name": "Choirbell", "text": "2, plus 2 each for up to 4 linked bells.", "night": 2},
	"lantern": {"name": "Lanternroot", "text": "Glows 1. Neighbors get +2.", "night": 2},
	"gossip": {"name": "Gossipvine", "text": "3 for each different kind beside it.", "night": 3},
	"mirror": {"name": "Mirrorleaf", "text": "Copies its brightest neighbor.", "night": 3},
	"elder": {"name": "Eldermoss", "text": "Glows 3, and 2 more every night it lives.", "night": 2},
	"stray": {"name": "Strayberry", "text": "Glows 4. Every night one more grows beside it.", "night": NEVER},
	"murk": {"name": "Murkweed", "text": "Takes 4 glow, and spreads every night. Closed in, it withers and leaves rich soil.", "night": NEVER},
	"shade": {"name": "Nightshade", "text": "Glows 13. Neighbors lose 3.", "night": NEVER},
	"echo": {"name": "Echo", "text": "Glows like the plant across the middle.", "night": NEVER},
	"arch": {"name": "Arch", "text": "12 between two of a kind, else 2.", "night": NEVER},
	"bean": {"name": "Runner Bean", "text": "Glows 2 for each plant in its row.", "night": NEVER},
}
## Not dealt with the other seeds: a moth brings it, it was there before you, or it is one of FOUND. Keep these last in the list.
const NEVER := 99
## Plants to find on the road. Each stands wild in the garden at its place, "at" this plot, one that doesn't suit it.
## Whoever keeps it to the end of a won garden has its seeds: see Rules.prize. From then on it can be dealt in place of
## one of the nine, from the same night on: see Rules.instead.
const FOUND := {
	"shade": {"place": "pools", "at": 8},
	"echo": {"place": "pillars", "at": 12},
	"arch": {"place": "hollow", "at": 4},
	"bean": {"place": "grove", "at": 7},
}
## Do they stand there yet? Off for players until they can also choose which nine come along, see "Seeds from the road"
## in ROADMAP.md. A variable and not a constant, so that the tests can play with it on and off.
static var wild_ones := false
## This one can't be dug up, and no moth will move it. Every night one more grows beside each of them. A patch of them
## with no bare plot beside it is gone the next day, and whatever grows there from then on glows more.
const WEED := "murk"
const WEED_GLOW := -4
const RICH_GLOW := 4
const WEED_TEXT := "Murkweed can't be dug up. Close it in."

const CHARMS := {
	"warm_soil": {"name": "Warm Soil", "text": "Candlecaps glow 3 more."},
	"close_knit": {"name": "Close Knit", "text": "Huddlebuds gain 1 more per neighbor."},
	"solitude": {"name": "Solitude", "text": "Hermit Lilies lose 1 less per neighbor."},
	"ivy_brick": {"name": "Ivy Brick", "text": "Wallflowers glow 3 more on edges and corners."},
	"harmony": {"name": "Harmony", "text": "Choirbells gain 1 more per linked bell."},
	"long_wick": {"name": "Long Wick", "text": "Lanternroots give neighbors 1 more."},
	"deep_time": {"name": "Deep Time", "text": "Eldermoss grows 1 more each night."},
	"compost": {"name": "Compost", "text": "A plant that replaces another glows 4 more, for good."},
	"heartwood": {"name": "Heartwood", "text": "The middle plot glows double."},
	"cornerstone": {"name": "Cornerstones", "text": "Plants in corners glow 4 more."},
	"tidy_rows": {"name": "Tidy Rows", "text": "Each full row adds 5 glow."},
	"wild_mix": {"name": "Wild Mix", "text": "Each different kind in the garden adds 2 glow."},
	"long_dusk": {"name": "Long Dusk", "text": "Plant 1 more seed each night."},
	"deep_pockets": {"name": "Deep Pockets", "text": "Choose from 4 seeds instead of 3."},
	"soft_dark": {"name": "Soft Dark", "text": "Neighbors of Nightshades lose 1 less."},
	"long_echo": {"name": "Long Echo", "text": "Echoes glow 3 more."},
	"keystone": {"name": "Keystone", "text": "Arches glow 4 more between two of a kind."},
	"bean_poles": {"name": "Bean Poles", "text": "Runner Beans in a full row glow 3 more."},
}

## More linked bells than this change nothing. Without an end, bells beat every other garden: see entry 12 in JOURNAL.md.
const MOST_BELLS := 4

## Which plant a charm is about. It is only offered if that one can be there tomorrow. Every plant in FOUND needs a charm,
## so that there are always enough to choose from.
const CHARM_NEEDS := {
	"warm_soil": "candle", "close_knit": "huddle", "solitude": "hermit", "ivy_brick": "wall",
	"harmony": "choir", "long_wick": "lantern", "deep_time": "elder",
	"soft_dark": "shade", "long_echo": "echo", "keystone": "arch", "bean_poles": "bean",
}

## A moon bends one rule for one night. "needs" is how many times the usual glow that night asks for,
## first on the earlier moon night, then on the last. The bots set these: see entry 9 in JOURNAL.md.
const MOONS := {
	"harvest": {"name": "Harvest Moon", "text": "Plants glow double on their first night.", "needs": [1.3, 1.25]},
	"wide": {"name": "Wide Moon", "text": "Plants touch at the corners too.", "needs": [1.1, 1.45]},
	"beam": {"name": "Moonbeam", "text": "Plants in the light glow double.", "needs": [1.2, 1.2]},
}
const MOON_NIGHTS := [4, 7]

const NIGHTS := 7
const SEEDS_PER_NIGHT := 5
## Glow needed at the end of each night, on Steady.
const TARGETS := [30, 60, 98, 142, 190, 238, 290]
const DIFFICULTY := {
	"gentle": {"name": "Gentle", "scale": 0.8},
	"steady": {"name": "Steady", "scale": 1.0},
	"wild": {"name": "Wild", "scale": 1.07},
}

## One plant comes along from a lit garden to the next place on the road.
## "glow" is what it adds to each plant of its kind, itself included, for as long as it grows.
const TRAVELER := {"text": "While it lives, each %s glows %d more.", "glow": 2}

## Each waits at its place for a certain garden. Finish one there that has "count" of what it wishes for,
## and it flies along from then on. On the road one moth at a time helps, each in its own way: see Rules.help.
## "hint" is what to try the first time, if "text" doesn't say it.
const MOTHS := {
	"magpie": {"name": "Magpie", "place": "meadow", "wish": "kinds", "count": 9, "wants": "all nine kinds",
		"help": "trade", "text": "Once a night, drag a plant to another plot."},
	"brick": {"name": "Brick", "place": "wall", "wish": "apart", "count": 21, "wants": "a full garden, no twins side by side",
		"help": "rest", "text": "The plant it rests on touches at the corners, not the sides.", "hint": "Drag Brick to a plant."},
	"drinker": {"name": "Drinker", "place": "pond", "wish": "kind", "kind": "choir", "count": 6, "wants": "6 Choirbells",
		"help": "sow", "text": "Once a night, drag a plant to grow a twin, just as old, for one seed."},
	"herald": {"name": "Herald", "place": "pillars", "wish": "kind", "kind": "gossip", "count": 5, "wants": "5 Gossipvines",
		"help": "tell", "text": "Shows on each card which seed comes next."},
	"lackey": {"name": "Lackey", "place": "pools", "wish": "kind", "kind": "huddle", "count": 7, "wants": "7 Huddlebuds",
		"help": "bring", "brings": "stray", "text": "Once a night, drag it to a plot to plant a Strayberry, for one seed."},
	"footman": {"name": "Footman", "place": "ford", "wish": "first", "count": 5, "wants": "5 plants from the first two nights",
		"help": "keep", "glow": 2, "text": "A seed in the pot gains 2 glow every night, for good."},
	"luna": {"name": "Luna", "place": "well", "wish": "moonlit", "count": 9, "wants": "9 plants from nights with a moon",
		"help": "shine", "text": "Once a garden, drag it to a column. That glows double for the night."},
	"ghost": {"name": "Ghost", "place": "barrows", "wish": "kind", "kind": "elder", "count": 7, "wants": "7 Eldermosses",
		"help": "haunt", "text": "Once a night, drag it to a plant. That goes, but half its glow stays."},
	"truelove": {"name": "Truelove", "place": "bells", "wish": "together", "count": 20, "wants": "20 plants beside one of their kind",
		"help": "tie", "text": "Once a night, drag a plant to another, for one seed. They touch while both live."},
	"oldlady": {"name": "Old Lady", "place": "hill", "wish": "kind", "kind": "wall", "count": 7, "wants": "7 Wallflowers",
		"help": "choose", "text": "Once a night, plant any kind you like, for one seed.", "hint": "Tap Old Lady for a seed of any kind."},
	"alchymist": {"name": "Alchymist", "place": "court", "wish": "corners", "count": 4, "wants": "one kind in all four corners",
		"help": "join", "text": "Once a night, drag a plant onto one it touches, for one seed. They grow as one."},
	"sallow": {"name": "Sallow", "place": "causeway", "wish": "kind", "kind": "lantern", "count": 6, "wants": "6 Lanternroots",
		"help": "dig", "text": "Once a garden, drag it to a plot to dig a pond, for one seed."},
	"emperor": {"name": "Emperor", "place": "gate", "wish": "line", "count": 5, "wants": "5 of one kind in a row or column",
		"help": "reign", "text": "Once a garden, keep two charms of a night and not just one."},
}

## Ground that isn't soil, by its letter in PLACES. A "w" there is soil too, with a weed on it when the garden starts.
const GROUND := {
	"#": {"name": "Stones", "text": "Stones count as an edge."},
	"o": {"name": "Pond", "text": "Plants around a pond all touch."},
	"^": {"name": "Mound", "text": "Mounds touch nothing."},
	"+": {"name": "Rich soil", "text": "Plants on rich soil glow 4 more."},
	"H": {"name": "House", "text": "The house counts as an edge."},
}

## Plants that were there long before you, by their letter in PLACES. They follow the same rules as any other.
## "age" is how many nights they have lived when the garden starts.
const OLD := {
	"B": {"k": "choir"},
	"M": {"k": "mirror"},
	"E": {"k": "elder", "age": 4},
	"L": {"k": "lantern"},
}
const OLD_TEXT := "Old plants can't be dug up."

## Every place on the road is a garden with ground of its own. The first one is where the road starts.
## "to" is where it leads. "at" is its spot on the map: across from the left, and up from the bottom.
## "needs" is how many times the usual glow it asks for in the end, and "first" on the first night. The bots set both,
## with every kind of plant coming along in turn. "about" is what to know before going there, if the ground doesn't say it all.
## With "moths", all of yours help there at once, and the way is closed until you have that many.
const PLACES := {
	"meadow": {"name": "Old Meadow", "to": ["wall", "pond"], "at": Vector2(0.42, 0.0), "needs": 1.0, "about": "A good place to begin.",
		"ground": [".....", ".....", ".....", ".....", "....."]},
	"wall": {"name": "Fallen Wall", "to": ["pillars"], "at": Vector2(0.1, 0.27), "needs": 0.91,
		"ground": ["..#..", "..#..", ".....", "..#..", "..#.."]},
	"pond": {"name": "Still Pond", "to": ["pools"], "at": Vector2(0.86, 0.22), "needs": 1.38,
		"ground": [".....", "..o..", "..o..", ".....", "....."]},
	"pillars": {"name": "Standing Stones", "to": ["ford"], "at": Vector2(0.2, 0.56), "needs": 0.89,
		"ground": [".....", ".#.#.", ".....", ".#.#.", "....."]},
	"pools": {"name": "Twin Pools", "to": ["ford"], "at": Vector2(0.92, 0.51), "needs": 1.27,
		"ground": [".....", ".o...", ".....", "...o.", "....."]},
	"ford": {"name": "The Ford", "to": ["well", "hollow"], "at": Vector2(0.6, 0.75), "needs": 1.41,
		"ground": ["..o..", "..o..", ".....", "..o..", "..o.."]},
	"well": {"name": "Moon Well", "to": ["barrows"], "at": Vector2(0.36, 1.0), "needs": 1.61,
		"ground": ["#...#", "..o..", ".ooo.", "..o..", "#...#"]},
	"hollow": {"name": "Murk Hollow", "to": ["barrows"], "at": Vector2(0.94, 1.02), "needs": 1.2, "first": 0.5, "about": "Murkweed spreads every night.\nClose it in, and it withers.",
		"ground": ["w...w", ".....", ".....", ".....", "w...w"]},
	"barrows": {"name": "Green Barrows", "to": ["bells", "hill"], "at": Vector2(0.62, 1.27), "needs": 0.88,
		"ground": [".....", ".^.^.", "..^..", ".^.^.", "....."]},
	"bells": {"name": "Old Bells", "to": ["court", "causeway"], "at": Vector2(0.12, 1.5), "needs": 1.17,
		"ground": [".....", ".B.B.", ".....", "..B..", "....."]},
	"hill": {"name": "Hermit Hill", "to": ["causeway"], "at": Vector2(0.94, 1.55), "needs": 0.83,
		"ground": ["..^..", ".^^^.", "^^^^^", ".^^^.", "..^.."]},
	"court": {"name": "Mirror Court", "to": ["grove"], "at": Vector2(0.16, 1.82), "needs": 1.15,
		"ground": [".....", "..M..", ".M.M.", "..M..", "....."]},
	"causeway": {"name": "The Causeway", "to": ["grove"], "at": Vector2(0.84, 1.86), "needs": 0.91,
		"ground": [".....", ".oo^.", ".o^o.", ".^oo.", "....."]},
	"grove": {"name": "Elder Grove", "to": ["gate"], "at": Vector2(0.42, 2.12), "needs": 1.48,
		"ground": [".....", ".E...", ".....", "...E.", "....."]},
	"gate": {"name": "Lantern Gate", "to": ["home"], "at": Vector2(0.64, 2.4), "needs": 1.05,
		"ground": ["#.L.#", ".....", "L...L", ".....", "#.L.#"]},
	"home": {"name": "Home", "to": [], "at": Vector2(0.36, 2.76), "needs": 1.4, "moths": 5, "about": "All your moths help here at once.\nThe house counts as an edge.",
		"ground": [".....", ".....", "..H..", ".....", "....."]},
}
## What the menu tells after an update, the newest first: something to do that wasn't there before "version". "to" is a place,
## or "moths" for their page. It says so only to those who can go there now and haven't yet. A new entry goes on top.
const NEWS := [
	{"version": 26, "to": "hollow", "text": "Murkweed takes light and spreads every night. Close it in, and it leaves rich soil."},
	{"version": 25, "to": "home", "text": "The end of the road. All your moths help here at once. It opens with 5 of them."},
	{"version": 20, "to": "moths", "name": "Moths with a wish", "text": "They wait along the road. Grow the garden one wishes for, and it flies along and helps."},
]
## How much of "needs" counts each night. The ground hardly matters while the garden is small.
const GROUND_COUNTS := [0.0, 0.0, 0.15, 0.7, 1.0, 1.0, 1.0]
## And how much of "first" does, where a garden has a slow start.
const START_COUNTS := [1.0, 0.8, 0.45, 0.0, 0.0, 0.0, 0.0]
