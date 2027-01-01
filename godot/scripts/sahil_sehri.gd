extends RefCounted
## Veyra. Static mesh, driving surface and the collision rails come from the
## same sampled route. Only reusable props, animated details and signs live here.
const OFF := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const ON := GeometryInstance3D.SHADOW_CASTING_SETTING_ON

static func materials(m: Dictionary) -> void:
	var night := GameState.race_tod() == GameState.TOD_NIGHT
	var cheap := GameState.quality == 0 or GameState.low_gpu
	m["yol"] = Dunya._sm("sahil_yol", {
		"doku": Dunya._tx("asfalt.jpg"), "doku_n": Dunya._tx("asfalt_n.jpg"),
		"gur": Dunya._tx("gurultu.png"), "night": night, "cheap": cheap,
		"golge_uzak": 0.5 if cheap else Dunya.golge_uzakligi()})
	m["promenade"] = Dunya._sm("dokulu", {"doku": Dunya._tx("kaldirim.jpg"),
		"olcek": 0.32, "ton": Vector3(0.94,0.95,0.98), "puruz": 0.88})
	m["arazi"].set_shader_parameter("cim_ton",Vector3(.65,.72,.60))
	m["sand"] = Dunya._sm("dokulu", {"doku": Dunya._tx("kuru.jpg"),
		"olcek": 0.25, "ton": Vector3(1.28,1.17,1.04), "puruz": 0.96})
	m["su"] = Dunya._sm("su", {"gur": Dunya._tx("gurultu.png"),
		"sig": Vector3(0.039,0.44,0.48), "derin": Vector3(0.008,0.092,0.18)})
	m["rail"] = Dunya._sm("renk", {"gur": Dunya._tx("gurultu.png"), "ton": Vector3(.34,.36,.37)})
	m["terrace"] = m["renk"]
	m["glassdetail"] = Dunya._sm("renk", {"gur":Dunya._tx("gurultu.png"),"puruz":.16,"metal":.38,"kir":.05})
	m["balconyglass"] = Dunya._sm("renk", {"gur":Dunya._tx("gurultu.png"),"puruz":.26,"metal":.24,"kir":.08})
	var fabric := StandardMaterial3D.new()
	fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
	fabric.vertex_color_use_as_albedo = true
	m["fabric"] = fabric
	for i in [0,1,2,4,5]:
		var base := "cephe%d" % i
		m[base] = Dunya._sm("sahil_cephe", {"doku": Dunya._tx(base+".jpg"), "doku_n": Dunya._tx(base+"_n.jpg"),
			"doku_r": Dunya._tx(base+"_r.jpg"), "golge_uzak": Dunya.golge_uzakligi(),
			"gece": 1.25 if night else 0.0})

static func build(t: Track, scene: Node3D, q: int) -> void:
	t.building_count = int(Dunya.veri("sahil_sehri")["bina"])
	q = clampi(q,0,2)
	var far_range: float = [360., 550., 820.][q]
	var near_range: float = [110., 175., 270.][q]
	for mi: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		var kind := mi.name.get_slice("_",0)
		match kind:
			"pano","terrace","glassdetail","balconyglass":
				mi.visibility_range_end = near_range
			"seyirci":
				mi.visible = false # replaced by 3D bodies in _spectators()
			"renk","cambina","promenade","fabric","rail","yol":
				mi.visibility_range_end = far_range
			"cephe0","cephe1","cephe2","cephe4","cephe5":
				mi.visibility_range_end = far_range+205.0
		if q == 0 or kind in ["rail","promenade","sand","fabric","glassdetail","balconyglass","terrace"]:
			mi.cast_shadow = OFF
	_palms(t,scene,q)
	_pedestrians(t,q)
	_spectators(t,q)
	_sign(t,"SahilStart","FK GAME    /    VEYRA",t.points[0]+Vector3(0,7.0,.61),Vector3.BACK,.015,265.)
	for i in range(4):
		var txt: String = ["VEYRIX   •   FK GAME","F-SPEED   /   VEYRA","FK GAME   RACING","KORVYRA   •   FK GAME"][i]
		_sign(t,"StandSign"+str(i),txt,t.points[0]+Vector3(-9.465,8.,-42.+28.*i),Vector3.RIGHT,.0085,150.)
	if GameState.race_tod() == GameState.TOD_NIGHT:
		_fireworks(t,q)
		_lamps(t,q)

static func _sign(t: Track, node_name: String, text: String, p: Vector3, normal: Vector3, scale: float, distance: float) -> void:
	var label := Label3D.new()
	label.name = node_name
	label.text = text
	label.font = GameState.ui_font(900,true)
	label.font_size = 96
	label.pixel_size = scale
	label.outline_size = 6
	label.modulate = Color(1.0,0.99,0.92)
	label.position = p
	label.basis = Basis.looking_at(-normal,Vector3.UP)
	label.visibility_range_end = distance
	label.cast_shadow = OFF
	t.add_child(label)

static func finish_gate(t: Track) -> void:
	var frame := Node3D.new()
	frame.name = "SprintFinish"
	frame.transform = t.transform_at(t.sprint_end)
	t.add_child(frame)
	var w := t.wall_at(t.sprint_end,1.)+.36
	for side in [-1,0,1]:
		var beam := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(.52,6.5,.67) if side else Vector3(2*w+.56,1.7,.69)
		beam.mesh = mesh
		beam.position = Vector3(w*side,3.25 if side else 6.5,0.)
		beam.material_override = Track.pbr(Color("#e83d17") if side else Color("#102341"),.4,.28)
		frame.add_child(beam)
	_sign(t,"SprintSign","FİNİŞ    /    VEYRA",frame.transform*Vector3(0,6.5,-.42),-frame.basis.z,.012,245.)

static func _batch(parent: Node3D, node_name: String, mesh: Mesh, mat: Material, transforms: Array,
		custom: Array, colors: Array, begin: float, end: float, shadow: bool, extra := 0.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not custom.is_empty()
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for k in transforms.size():
		mm.set_instance_transform(k,transforms[k])
		if mm.use_custom_data:
			mm.set_instance_custom_data(k,custom[k])
		if mm.use_colors:
			mm.set_instance_color(k,colors[k])
	var mi := MultiMeshInstance3D.new()
	mi.name = node_name
	mi.multimesh = mm
	mi.material_override = mat
	mi.visibility_range_begin = begin
	mi.visibility_range_end = end
	mi.extra_cull_margin = extra
	mi.cast_shadow = ON if shadow else OFF
	parent.add_child(mi)
	return mi

static func _palms(t: Track, scene: Node3D, q: int) -> void:
	var mat := Dunya._sm("sahil_palm", {"bark": Dunya._tx("kabuk.jpg")})
	var high := scene.find_child("palm_model",true,false) as MeshInstance3D
	var low := scene.find_child("crown_model",true,false) as MeshInstance3D
	high.visible = false
	low.visible = false
	var cut: float = [72.,114.,170.][q]
	var rng := RandomNumberGenerator.new()
	rng.seed = 81271
	var cells := {}
	for i in range(-90,200,9):
		for s: int in [-1,1]:
			if (s == -1 and absi(i) < 30) or (s == 1 and i % 16 == 0):
				continue
			var j := t.widx(i)
			var p := t.points[j]+t.rights[j]*s*(t.wall_at(i,s)+rng.randf_range(1.2,2.0))
			var basis := Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*rng.randf_range(.8,1.34))
			var key := floori(p.z/92.)
			if not cells.has(key):
				cells[key] = []
			cells[key].append(Transform3D(basis,p))
	for k in cells:
		var a := _batch(t,"Palms"+str(k),high.mesh,mat,cells[k],[],[],0.,cut,q>0)
		var b := _batch(t,"Crowns"+str(k),low.mesh,mat,cells[k],[],[],cut,440.+q*120.,false)
		# Matching bounds make the near/far representations switch together.
		var bounds := a.multimesh.get_aabb().merge(b.multimesh.get_aabb())
		a.custom_aabb = bounds
		b.custom_aabb = bounds

# Cross sections run from feet to head: height, half width, depth and forward offset.
# Shared rings keep knees, elbows and shoulders continuous, with no collapsed poles.
static func _profile(st: SurfaceTool, x: float, sections: Array, colors: Array,
		sides: int, joint := Vector2.ZERO) -> void:
	for band in range(sections.size()-1):
		var lo: Vector4 = sections[band]
		var hi: Vector4 = sections[band+1]
		for slice in sides:
			for idx: int in [0,1,2,1,3,2]:
				var a := (slice+idx%2)*TAU/sides
				var row := lo if idx < 2 else hi
				var normal := Vector3(cos(a)*row.z, 0., sin(a)*row.y)
				normal.y = -(normal.x*cos(a)*(hi.y-lo.y)+normal.z*(sin(a)*(hi.z-lo.z)+hi.w-lo.w))/(hi.x-lo.x)
				st.set_normal(normal.normalized())
				st.set_color(colors[mini(band,colors.size()-1)])
				st.set_uv(joint)
				st.add_vertex(Vector3(x+cos(a)*row.y,row.x,row.w+sin(a)*row.z))

static func _person_mesh(low: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skin := Color(.70,.46,.30,.75)
	var dark := Color(.057,.077,.12)
	var shirt := Color(1,1,1,0)
	var hair := Color(.050,.031,.022)
	var shoes := Color(.62,.63,.60)
	var sides := 4 if low else 7
	var torso := [Vector4(.81,.17,.108,0),Vector4(.96,.18,.115,0),
		Vector4(1.37,.224,.129,.008),Vector4(1.46,.071,.072,0)]
	if not low:
		torso.insert(2,Vector4(1.08,.158,.106,0))
	_profile(st,0.,torso,[dark,shirt],sides)
	_profile(st,0.,[Vector4(1.45,.065,.064,0),Vector4(1.54,.071,.087,.024),
		Vector4(1.69,.118,.127,.009),Vector4(1.78,.083,.103,-.018),
		Vector4(1.81,.001,.001,0)],[skin,skin,hair],sides)
	for side: int in [-1,1]:
		var leg := [Vector4(.01,.075,.14,.065),Vector4(.12,.058,.073,0),
			Vector4(.48,.073,.075,.025),Vector4(.90,.098,.113,0)]
		var arm := [Vector4(.79,.022,.027,.09),Vector4(1.10,.052,.054,-.006),
			Vector4(1.22,.07,.067,0),Vector4(1.38,.074,.083,0),Vector4(1.425,.014,.02,0)]
		if not low:
			leg.insert(1,Vector4(.068,.077,.145,.065))
			arm.insert(1,Vector4(.87,.049,.057,.079))
			arm.insert(2,Vector4(.945,.035,.04,.045))
		_profile(st,.094*side,leg,[shoes,dark] if low else [shoes,shoes,dark],sides,Vector2(side,.91))
		_profile(st,.232*side,arm,[skin,skin,shirt] if low else [skin,skin,skin,skin,shirt],sides,Vector2(-side,1.38))
	st.index()
	return st.commit()

static func _spectators(t: Track,q: int) -> void:
	var far_mesh := _person_mesh(true)
	var near_mesh := _person_mesh(false)
	var material := Dunya._sm("sahil_walk",{"spectator":true})
	var rng := RandomNumberGenerator.new()
	rng.seed = 81736
	var shirts := [Color("#deb945"),Color("#c84245"),Color("#4d7baf"),Color("#dce3d8"),Color("#477664"),Color("#685b91"),Color("#a58b70")]
	for k in 4:
		var center: float = [-42.,-14.,14.,42.][k]
		var poses := []
		var data := []
		for row in 7:
			for col in (15 if q == 0 else 23):
				if (row*13+col*7+k)%19 == 0:
					continue
				var pos := Vector3(-11.85-row*.93,2.8+row*.52+.025,center+lerpf(-12.9,12.9,float(col)/(14. if q == 0 else 22.)))
				var body_size := rng.randf_range(.78,1.04)
				var orient := Basis(Vector3.UP,PI*.5+rng.randf_range(-.10,.10)).scaled(Vector3.ONE*body_size)
				poses.append(Transform3D(orient,pos))
				var colr: Color = shirts[rng.randi_range(0,shirts.size()-1)]
				data.append(Color(rng.randf_range(0.,60.),colr.r,colr.g,colr.b))
		var cut: float = [23.,34.,48.][q]
		var near_group := _batch(t,"Spectators"+str(k),near_mesh,material,poses,data,[],0.,cut,false)
		var far_group := _batch(t,"StandCrowd"+str(k),far_mesh,material,poses,data,[],cut,[96.,145.,210.][q],false)
		var bounds := near_group.multimesh.get_aabb().grow(.65)
		near_group.custom_aabb = bounds
		far_group.custom_aabb = bounds

static func _pedestrians(t: Track, q: int) -> void:
	var mesh := _person_mesh(q==0)
	var material := Dunya._sm("sahil_walk")
	var rng := RandomNumberGenerator.new()
	rng.seed = 81176
	var palette := [Color("#fac04c"),Color("#f57354"),Color("#12a4be"),Color("#54488d"),Color.WHITE,Color(.057,.077,.12)]
	for block in range(-4,11):
		for s: int in [-1,1]:
			if s < 0 and absi(block) <= 2:
				continue
			var idx := t.widx(block*16)
			var tr := []
			var data := []
			for j in 3+q*2:
				var size := rng.randf_range(.86,1.12)
				var b := Basis.looking_at(-t.tangents[idx],Vector3.UP).scaled(Vector3.ONE*size)
				var base := t.points[idx]+t.rights[idx]*s*(t.wall_at(idx,s)+2.65+float(j%3)*.69)
				tr.append(Transform3D(b,base+Vector3.UP*.13+t.tangents[idx]*((j/3)*1.45)))
				var col: Color = palette[rng.randi_range(0,palette.size()-1)]
				data.append(Color(fposmod(float(j)*7.3+block*17.2+float(s)*11.0,60.0),col.r,col.g,col.b))
			_batch(t,"Walkers%d_%d" % [block,s],mesh,material,tr,data,[],0.,[70.,112.,155.][q],q>0,17.)

static func _lamps(t: Track, q: int) -> void:
	# Halos are a single draw per road section. Pools are baked in road coordinates.
	var quad := QuadMesh.new()
	quad.size = Vector2(1.85,1.85)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(1.,.7,.36,.52)
	mat.albedo_texture = FX.mist_texture()
	for i in range(0,t.count(),112):
		var positions := []
		for j in range(i,mini(i+112,t.count()),16):
			for side: int in [-1,1]:
				var p := t.points[j]+t.rights[j]*side*(t.wall_at(j,side)-2.73)+Vector3.UP*8.86
				positions.append(Transform3D(Basis.IDENTITY,p))
		_batch(t,"Lamps"+str(i),quad,mat,positions,[],[],0.,245.+q*60.,false)

static func _fireworks(t: Track, q: int) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var mat := Dunya._sm("sahil_fireworks")
	var colors := [Color(1.,.3,.08),Color(.08,.67,1.),Color(1.,.12,.38),Color(1.,.74,.28)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 12487
	for k in 6:
		var pos := []
		var data := []
		var color := []
		var center := Vector3(52.+fposmod(k*71.,92.),51.+float(k%3)*10.,-258.+k*86.)
		if k == 0:
			center = Vector3(58.,39.,-284.)
		elif k == 2:
			center = Vector3(115.,48.,-336.)
		for j in 36+22*q:
			var angle := j*2.39996
			var h := rng.randf_range(-1.,1.)
			var r := sqrt(1.-h*h)
			var v := Vector3(cos(angle)*r,h,sin(angle)*r)*rng.randf_range(14.,23.)
			for trail in 3:
				pos.append(Transform3D(Basis.IDENTITY,center))
				data.append(Color(v.x,v.y,v.z,k*.271-trail*.023))
				color.append(colors[k%4]*(1.-trail*.28))
		_batch(t,"Fireworks"+str(k),quad,mat,pos,data,color,0.,580.,false,48.)
