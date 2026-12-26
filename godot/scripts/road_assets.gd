class_name RoadAssets
extends RefCounted

static var _models: Dictionary = {}
static var _fonts: Dictionary = {}
static var _images: Dictionary = {}

static func texture(path: String) -> Texture2D:
	if _images.has(path):
		return _images[path]
	var t: Texture2D
	if FileAccess.file_exists(path):
		var im := Image.new()
		var data := FileAccess.get_file_as_bytes(path)
		var err := ERR_FILE_UNRECOGNIZED
		match path.get_extension():
			"jpg": err = im.load_jpg_from_buffer(data)
			"png": err = im.load_png_from_buffer(data)
			"webp": err = im.load_webp_from_buffer(data)
			"svg": err = im.load_svg_from_buffer(data, 0.75)
		if err == OK:
			t = ImageTexture.create_from_image(im)
	elif ResourceLoader.exists(path):
		t = load(path) as Texture2D
	if t:
		_images[path] = t
	return t

static func font(path: String) -> Font:
	if not _fonts.has(path):
		if FileAccess.file_exists(path):
			var f := FontFile.new()
			f.data = FileAccess.get_file_as_bytes(path)
			_fonts[path] = f
		else:
			_fonts[path] = load(path)
	return _fonts[path]


static func _vectors(file: FileAccess, count: int) -> PackedVector3Array:
	var data := PackedByteArray()
	data.resize(8)
	data.encode_u32(0, TYPE_PACKED_VECTOR3_ARRAY)
	data.encode_u32(4, count)
	data.append_array(file.get_buffer(count * 12))
	return bytes_to_var(data)

static func read_mesh(path: String) -> Node3D:
	if _models.has(path):
		var cached: Array = _models[path]
		_models.erase(path)
		_models[path] = cached
	else:
		var file := FileAccess.open(path, FileAccess.READ)
		if file == null or file.get_buffer(4).get_string_from_ascii() != "FSC1":
			return null
		var parts := []
		for n in file.get_32():
			var part_name := file.get_pascal_string()
			var origin := Vector3(file.get_float(), file.get_float(), file.get_float())
			var mat_count := file.get_32()
			var mesh: ArrayMesh
			if mat_count > 0:
				mesh = ArrayMesh.new()
			for s in mat_count:
				var mat := StandardMaterial3D.new()
				mat.resource_name = file.get_pascal_string()
				var size_v := file.get_32()
				var size_i := file.get_32()
				if size_v > 500000 or size_i > 1500000 or file.get_position() + 24 * size_v + 4 * size_i > file.get_length():
					return null
				var arr := []
				arr.resize(Mesh.ARRAY_MAX)
				arr[Mesh.ARRAY_VERTEX] = _vectors(file, size_v)
				arr[Mesh.ARRAY_NORMAL] = _vectors(file, size_v)
				arr[Mesh.ARRAY_INDEX] = file.get_buffer(size_i * 4).to_int32_array()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				mesh.surface_set_material(s, mat)
			parts.append([part_name, origin, mesh])
		if _models.size() >= 7:
			_models.erase(_models.keys()[0])
		_models[path] = parts
	var scene := Node3D.new()
	scene.name = path.get_file().get_basename()
	for part in _models[path]:
		var n: Node3D
		if part[2] == null:
			n = Node3D.new()
		else:
			var mi := MeshInstance3D.new()
			mi.mesh = part[2]
			n = mi
		n.name = part[0]
		n.position = part[1]
		scene.add_child(n)
	return scene
