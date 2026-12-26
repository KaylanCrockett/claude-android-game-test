extends RefCounted
## One file on the phone. Rules: only ever add keys, always read with a default,
## and raise FORMAT with a step in _upgrade if a meaning changes.

const PATH := "user://garden.json"
const FORMAT := 1

static func blank() -> Dictionary:
	return {"format": FORMAT, "run": {}, "best": {}, "played": 0, "won": 0, "level": "gentle",
		"sound": true, "buzz": true, "seen": [], "road": {},
		"moths": [], "helper": "",  # The moths whose wish came true, and the one that flies along.
		"seeds": [],  # The plants from the road that were found.
		"version": 0,  # The game that wrote this, to notice when a newer one runs. 0 before version 22.
		"news": 0}  # The newest version whose news were read. 0 before version 27.

static func parse(text: String) -> Dictionary:
	var out := blank()
	var d = JSON.parse_string(text)
	if not (d is Dictionary): return {}
	d = _upgrade(d)
	for key in d:
		# Keep unknown keys: they may belong to a newer version.
		if not out.has(key) or typeof(out[key]) == typeof(d[key]) or (out[key] is int and d[key] is float):
			out[key] = int(d[key]) if out.has(key) and out[key] is int else d[key]
	return out

static func _upgrade(d: Dictionary) -> Dictionary:
	return d

static func read(path := PATH) -> Dictionary:
	for p in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			var d := parse(FileAccess.get_file_as_string(p))
			if not d.is_empty(): return d
	return blank()

static func write(data: Dictionary, path := PATH) -> void:
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(data))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	DirAccess.rename_absolute(path + ".new", path)
