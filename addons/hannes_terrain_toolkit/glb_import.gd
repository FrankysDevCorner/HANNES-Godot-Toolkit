@tool
extends RefCounted

# Validate the external file before copying. The native Godot importer still
# handles all actual mesh/material import. We only copy self-contained GLBs.
static func validate(path: String) -> String:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return "Cannot read the selected GLB."
	if file.get_length() < 20 or file.get_32() != 0x46546c67 or file.get_32() != 2 or file.get_32() != file.get_length():
		return "Choose a valid glTF 2.0 binary (.glb)."
	var json_size := file.get_32()
	if file.get_32() != 0x4e4f534a or json_size > file.get_length()-20 or json_size > 64*1024*1024:
		return "The GLB contains invalid or oversized metadata."
	var data: Variant = JSON.parse_string(file.get_buffer(json_size).get_string_from_utf8())
	if not data is Dictionary:
		return "The GLB contains invalid metadata."
	for key in ["buffers","images"]:
		var entries: Variant = data.get(key,[])
		if not entries is Array:
			return "The GLB contains invalid asset references."
		for entry in entries:
			if not entry is Dictionary:
				return "The GLB contains invalid asset references."
			if entry.has("uri"):
				if not entry.uri is String or not entry.uri.begins_with("data:"):
					return "External assets detected. Copy the GLB and its linked files into your project and use Project GLB."
	return ""
