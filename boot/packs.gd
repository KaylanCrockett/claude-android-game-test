extends RefCounted
## Decides which game pack to start. Kept free of network and screen code so it can be tested.
## State: {"current": n, "previous": n, "bad": [n], "tries": n}. 0 means the built-in game.

const DIR := "user://packs/"
const STATE := "user://packs/state.json"
const MAX_TRIES := 2

static func path(version: int) -> String:
	return DIR + "%d.pck" % version

static func read() -> Dictionary:
	var out := {"current": 0, "previous": 0, "bad": [], "tries": 0}
	if FileAccess.file_exists(STATE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(STATE))
		if d is Dictionary:
			for k in ["current", "previous", "tries"]: out[k] = int(d.get(k, 0))
			out.bad = Array(d.get("bad", [])).map(func(v): return int(v))
	return out

static func write(s: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(STATE + ".new", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(s))
	f.close()
	DirAccess.rename_absolute(STATE + ".new", STATE)

static func give_up_on_current(s: Dictionary) -> void:
	if s.current > 0 and not s.bad.has(s.current): s.bad.append(s.current)
	s.current = s.previous if not s.bad.has(s.previous) else 0
	s.previous = 0
	s.tries = 0

## The version to start now (0 = built in). Counts the attempt; healthy() clears it.
static func choose(builtin: int) -> int:
	var s := read()
	if s.current > 0 and s.tries >= MAX_TRIES: give_up_on_current(s)
	if s.current > 0 and not FileAccess.file_exists(path(s.current)): give_up_on_current(s)
	if s.current <= builtin:
		s.current = 0
		s.previous = 0
	if s.current > 0: s.tries += 1
	write(s)
	return s.current

static func healthy() -> void:
	var s := read()
	if s.tries != 0:
		s.tries = 0
		write(s)

static func wants(version: int, builtin: int) -> bool:
	var s := read()
	return version > maxi(builtin, s.current) and not s.bad.has(version)

static func install(version: int, data: PackedByteArray, sha256: String) -> bool:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	if data.is_empty(): return false
	h.update(data)
	if h.finish().hex_encode() != sha256.to_lower(): return false
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(path(version), FileAccess.WRITE)
	if f == null or not f.store_buffer(data): return false
	f.close()
	var s := read()
	# Only a pack that has run properly is worth falling back to.
	if s.tries == 0: s.previous = s.current
	s.current = version
	s.tries = 0
	write(s)
	for name in DirAccess.get_files_at(DIR):
		if name.ends_with(".pck") and not int(name) in [s.current, s.previous]:
			DirAccess.remove_absolute(DIR + name)
	return true
