extends RefCounted
## Reuse Godot's imported simplification indices from each original garage model.
## No substitute shapes and no changes to the selected player's or garage mesh.
static var _cache := {}

static func _indices(data: Dictionary, arrays: Array, edge_max: float) -> PackedInt32Array:
	var original: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if original.is_empty():
		var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		original.resize(positions.size())
		for j in original.size():
			original[j] = j
		return original
	# Imported LODs have the original positions/normals/UVs, only a reduced index list.
	var bytes: PackedByteArray = data.get("index_data",PackedByteArray())
	var width := int(bytes.size()/original.size())
	if width != 2 and width != 4:
		return original
	var best := original
	var lods: Array = data.get("lods",[])
	# ArrayMesh's serialised form is [edge_length, index_bytes] pairs.
	# This is needed on 4.3: RenderingServer.mesh_get_surface() returns a
	# malformed nested LOD list on the dummy renderer and some drivers.
	for n in range(0,lods.size()-1,2):
		if not lods[n] is float or not lods[n+1] is PackedByteArray:
			continue
		var packed: PackedByteArray = lods[n+1]
		var size := int(packed.size()/width)
		if size < 12 or size >= best.size() or float(lods[n]) > edge_max:
			continue
		var selected := PackedInt32Array()
		selected.resize(size)
		for j in size:
			selected[j] = packed.decode_u16(j*width) if width == 2 else packed.decode_u32(j*width)
		best = selected
	return best

static func _group(name: String) -> String:
	match name:
		"paint": return "paint"
		"glass","glassd","clear": return "glass"
		"tail","lens": return "tail"
		"led","drl","amber","glow": return "led"
		"chrome","plate","plateb": return "chrome"
		_: return "black"

static func _edge(name: String, far: bool, low: bool) -> float:
	# Preserve silhouette-bearing paint, glass and light geometry. Repeated grille/
	# trim detail can simplify more aggressively, but still with imported vertices.
	if name in ["paint","glass","glassd","clear"]:
		return (0.92 if low else .68) if far else (.19 if low else .12)
	if name in ["tail","lens","led","drl","amber","glow"]:
		return .30 if far else .075
	if name in ["trim","mesh","black","carbon","under","liner"]:
		return 3.2 if far else (1.5 if low else .80)
	return .85 if far else .20

static func _compact(source: Array, indices: PackedInt32Array) -> Array:
	var vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL] if source[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var uv: PackedVector2Array = source[Mesh.ARRAY_TEX_UV] if source[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var result := [PackedVector3Array(),PackedVector3Array(),PackedVector2Array(),PackedInt32Array()]
	var lookup := {}
	for i in indices:
		if not lookup.has(i):
			lookup[i] = result[0].size()
			result[0].append(vertices[i])
			result[1].append(normals[i] if not normals.is_empty() else Vector3.UP)
			result[2].append(uv[i] if not uv.is_empty() else Vector2.ZERO)
		result[3].append(lookup[i])
	return result

static func _surface(m: ArrayMesh, data: Array, mat: Material, name: String) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data[0]
	arrays[Mesh.ARRAY_NORMAL] = data[1]
	arrays[Mesh.ARRAY_TEX_UV] = data[2]
	arrays[Mesh.ARRAY_INDEX] = data[3]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var index := m.get_surface_count()-1
	m.surface_set_name(index,name)
	if mat != null:
		m.surface_set_material(index,mat)

static func variants(source: Mesh, low: bool, model_id: String) -> Array:
	# Stable GLB path bounds the cache across repeated races where the source
	# resource can be released and reloaded with another instance ID.
	var key := model_id+":"+str(low)
	if _cache.has(key):
		return _cache[key]
	var near := ArrayMesh.new()
	var far := ArrayMesh.new()
	var groups := {}
	var original_count := 0
	var near_count := 0
	var far_count := 0
	var stored: Array = source.get("_surfaces") if source is ArrayMesh else []
	for i in source.get_surface_count():
		var arrays := source.surface_get_arrays(i)
		var mat := source.surface_get_material(i)
		var name := String(mat.resource_name) if mat != null else "black"
		var data: Dictionary = stored[i] if i < stored.size() and stored[i] is Dictionary else {}
		var idx := _indices(data,arrays,_edge(name,false,low))
		var simple := _indices(data,arrays,_edge(name,true,low))
		var source_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		original_count += (source_indices.size() if not source_indices.is_empty() else arrays[Mesh.ARRAY_VERTEX].size())/3
		near_count += idx.size()/3
		far_count += simple.size()/3
		_surface(near,_compact(arrays,idx),mat,name)
		var grp := _group(name)
		if not groups.has(grp):
			groups[grp] = [PackedVector3Array(),PackedVector3Array(),PackedVector2Array(),PackedInt32Array()]
		var g: Array = groups[grp]
		var piece := _compact(arrays,simple)
		var offset: int = g[0].size()
		g[0].append_array(piece[0]); g[1].append_array(piece[1]); g[2].append_array(piece[2])
		for x in piece[3]:
			g[3].append(x+offset)
		groups[grp] = g
	for name in groups:
		_surface(far,groups[name],null,name)
	near.custom_aabb = source.get_aabb()
	far.custom_aabb = source.get_aabb()
	_cache[key] = [near,far,original_count,near_count,far_count]
	return _cache[key]
