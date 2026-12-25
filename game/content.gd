extends RefCounted
## Every plant and charm. No class_name anywhere in game/: update packs cannot
## refresh Godot's global class list, so files are always reached by preload.

const PLANTS := {
	"candle": {"name": "Candlecap", "text": "Glows 4, anywhere.", "night": 1},
	"huddle": {"name": "Huddlebud", "text": "1, plus 2 for each neighbor.", "night": 1},
	"hermit": {"name": "Hermit Lily", "text": "9, minus 3 for each neighbor.", "night": 1},
	"wall": {"name": "Wallflower", "text": "5 on an edge, 7 in a corner, 1 inside.", "night": 1},
	"choir": {"name": "Choirbell", "text": "2, plus 2 for each other bell linked to it.", "night": 2},
	"lantern": {"name": "Lanternroot", "text": "Glows 1. Neighbors get +2.", "night": 2},
	"gossip": {"name": "Gossipvine", "text": "3 for each different kind beside it.", "night": 3},
	"mirror": {"name": "Mirrorleaf", "text": "Copies its brightest neighbor.", "night": 3},
	"elder": {"name": "Eldermoss", "text": "Glows 3, and 2 more every night it lives.", "night": 2},
}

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
}

## Which plant a charm is about, so it is only offered once that plant can appear.
const CHARM_NEEDS := {
	"harmony": "choir", "long_wick": "lantern", "deep_time": "elder",
}

const NIGHTS := 7
const SEEDS_PER_NIGHT := 5
## Glow needed at the end of each night, on Steady.
const TARGETS := [30, 60, 98, 142, 190, 238, 290]
const DIFFICULTY := {
	"gentle": {"name": "Gentle", "scale": 0.8},
	"steady": {"name": "Steady", "scale": 1.0},
	"wild": {"name": "Wild", "scale": 1.07},
}
