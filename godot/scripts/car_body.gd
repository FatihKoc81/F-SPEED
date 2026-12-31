class_name CarBody
extends RefCounted
## 4.3 (sahip 2026-12-13: "Bu mu araba. Düzgün araç tasarla."): tek parça gövde üreteci.
## Her z istasyonunda kesit: alt taban → marşpiyel → yan yüzey → omuz çizgisi → üst yüzey. Üst yüzey iki yüzeyin
## büyüğüdür: güverte (kaput/arka güverte: ortası alçak, çamurluk tepeleri tekerleklerin üstünde) ve kabin (ön cam,
## tavan, fastback). İkisinin kesiştiği yer ön cam tabanı ve yan cam alt çizgisi olur (gerçek arabadaki gibi keskin).
## Tekerlek kavisleri tekerlek çemberinden kesilir. Kabin köşeleri COLOR.r = 1 ile işaretlenir; camlar, farlar, stoplar,
## hava girişleri ve kapı çizgileri car_paint.gdshader içinde yüzeye çizilir. Yerel koordinat: ön +Z, sol +X.

const Z_F := 2.30
const Z_R := -2.28
const WHEEL_ZF := 1.38
const WHEEL_ZR := -1.33

var L := 1.0
var W := 1.0
var hs := 1.0
var cab := 0.0
var cab_h := 1.0
var cab_len := 1.0
var nose := 0.0
var tail := 0.0
var ws := 1.0       # 5.0: tekerlek boyu çarpanı (SUV büyük jant/lastik)
var box := 0.0      # 5.0: 0 fastback, 1 SUV/sedan dik tavan ve bagaj
var zb := 0.98      # ön cam tabanı
var ze := -1.9      # kabin (fastback) sonu
var yc := 0.335     # tekerlek merkezi (yerel)
var _hw_t: Array
var _sh_t: Array
var _dc_t: Array
var _fl_t: Array
var _rf_t: Array
var _rf_lookup: Array = []
var _axles: Array[float] = []
var _shape := Vector4(0.86,0.84,1.0,0.08)
var _roof_w := 1.0
var _waist := 0.06
var _arch := 0.045
# FK GAME original visual forms. IDs, prices, physics and ownership stay unchanged.
# [cab shift, cabin rise, cabin length, nose, tail, box, nose width, tail width, roof width, shoulder accent, waist]
const FORMS := {
	"meridian": [-0.08,0.91,0.98,0.13,0.04,0.0,0.87,0.95,0.94,0.09,0.085],
	"vanguard": [-0.28,0.97,0.82,0.01,-0.03,0.12,0.93,0.86,0.94,0.04,0.07],
	"stormline": [0.17,0.84,1.05,0.22,0.08,0.0,0.79,0.98,0.88,0.13,0.10],
	"aerion": [0.09,0.91,1.05,0.17,0.02,0.0,0.88,0.90,0.95,0.08,0.09],
	"heritage72": [-0.31,1.02,0.86,-0.08,0.13,0.38,0.96,0.92,0.96,0.02,0.04],
	"regents": [-0.03,1.22,1.13,-0.02,0.04,0.63,0.92,0.9,1.09,0.03,0.04],
	"zevran": [-0.03,0.83,0.87,0.25,0.15,0.05,0.77,0.99,0.86,0.13,0.12],
	"asteron9r": [0.18,1.03,0.97,0.12,0.12,0.16,0.83,0.94,1.06,0.08,0.045],
	"fr1": [0.13,0.77,0.90,0.28,0.15,0.0,0.77,1.00,0.85,0.15,0.13],
	"trailforge": [0.05,1.26,1.20,-0.12,0.01,1.0,0.98,0.98,1.12,0.045,0.018],
	"ironclad": [-0.17,1.28,0.77,-0.06,0.05,0.92,0.99,0.96,1.03,0.09,0.03],
	"goliath": [-0.02,1.22,0.80,-0.05,0.08,0.82,0.96,0.98,1.07,0.06,0.022],
	"norvex": [-0.20,0.9,0.88,0.18,0.06,0.05,0.87,0.96,0.91,0.11,0.115],
	"riva58": [-0.34,0.83,0.68,-0.06,-0.10,0.2,0.88,0.82,0.82,0.035,0.03],
	"grandtour": [-0.02,1.26,1.16,-0.14,0.04,0.62,0.96,0.96,1.08,0.018,0.018],
	"kaya": [0.06,1.39,1.21,-0.20,0.08,1.0,0.99,0.97,1.13,0.02,0.018],
	"hunkar": [-0.05,1.42,1.21,-0.12,0.09,0.91,0.97,0.97,1.10,0.018,0.025],
	"pasa": [-0.08,1.43,1.27,-0.17,0.10,0.96,1.0,0.98,1.12,0.017,0.027],
	"atmaca": [0.11,1.28,1.11,-0.03,0.12,0.78,0.93,0.97,1.06,0.05,0.04],
	"bozkir": [0.18,1.36,1.09,-0.08,0.06,0.93,0.97,0.96,1.10,0.07,0.03],
	"kale": [0.23,1.34,1.14,-0.02,0.04,0.85,0.92,0.97,1.09,0.035,0.045],
	"norvexe": [0.24,0.92,1.11,0.21,0.015,0.0,0.82,0.89,0.96,0.075,0.08]
}

static func quality_body(original: Dictionary) -> Dictionary:
	var b := original.duplicate(true)
	var id := str(b.get("profile_id", b.get("model", "")))
	if FORMS.has(id):
		var f: Array = FORMS[id]
		var gt := b.has("gt_variant")
		if not gt:
			for pair in [["cab",0],["cab_h",1],["cab_len",2],["nose",3],["tail",4],["box",5]]:
				b[pair[0]]=f[pair[1]]
		b["nose_width"]=f[6]
		b["tail_width"]=f[7]
		b["roof_width"]=f[8]
		b["shoulder_accent"]=f[9]
		b["waist"]=f[10]
		if gt:
			var variant := int(b["gt_variant"])/6
			b["nose_width"]=float(f[6])-0.045*variant
			b["roof_width"]=float(f[8])+0.045*variant
			b["waist"]=float(f[10])+0.02*variant
		if float(b.get("box",0.0)) < 0.55:
			b["splitter"]=maxf(float(b.get("splitter",0.0)),0.22)
			b["fins"]=maxi(int(b.get("fins",0)),3)
		if str(b.get("profile_id",b.get("model",""))) == "norvexe":
			b["ex"]=3
	return b

func _init(body: Dictionary) -> void:
	body = quality_body(body)
	L = body.get("L", 1.0)
	W = body.get("W", 1.0)
	hs = maxf(float(body.get("H", 1.0)), 0.95)
	cab = body.get("cab", 0.0)
	cab_h = body.get("cab_h", 1.0)
	cab_len = body.get("cab_len", 1.0)
	nose = body.get("nose", 0.0)
	tail = body.get("tail", 0.0)
	ws = body.get("ws", 1.0)
	box = body.get("box", 0.0)
	yc = 0.335 / hs
	_shape = Vector4(float(body.get("nose_width",0.86)),float(body.get("tail_width",0.84)),1.0,float(body.get("shoulder_accent",0.08)))
	_roof_w = float(body.get("roof_width",1.0))
	_waist = float(body.get("waist",0.06))
	var offset := float(body.get("axle_offset",0.0))/L
	_axles = [WHEEL_ZF+offset,WHEEL_ZR+offset]
	if body.get("six",false):
		_axles.append(WHEEL_ZR+offset+(2.3*0.35*ws+0.08)/L)
	var mid := -0.45 + cab
	zb = clampf(mid + 1.3 * cab_len, 0.5, 1.12)
	ze = clampf(mid - 1.32 * cab_len, -1.95 - box * 0.15, -1.25)
	var hwf := 0.93 + 0.135 / W
	var hwr := 0.95 + 0.15 / W
	_hw_t = [[2.30, _shape.x], [2.05, lerpf(_shape.x,hwf,0.58)], [1.38, hwf], [0.75, hwf - _waist], [0.1, hwf - _waist*1.26], [-0.55, hwr - _waist],
		[-1.33, hwr], [-1.9, lerpf(hwr,_shape.y,0.28)], [-2.28, _shape.y]]
	_sh_t = [[2.30, 0.44+box*0.10], [1.95, 0.52+box*0.07], [1.38, 0.585+_shape.w], [0.4, 0.60+box*0.05], [-0.6, 0.635+_shape.w*0.6], [-1.33, 0.67+_shape.w], [-2.28, 0.69 + tail * 0.4]]
	var y_n := 0.49 - nose * 0.35 + box * 0.23
	var y_zb := 0.765 + box * 0.03
	_dc_t = [[2.30, y_n], [2.1, y_n + 0.13 - box * 0.02], [1.7, y_n + 0.27 - box * 0.15], [zb + 0.25, 0.735 + box * 0.05], [zb, y_zb], [ze, 0.82],
		[-2.05, 0.81 + tail * 0.5], [-2.28, 0.79 + tail * 0.6]]
	_dc_t = _sorted(_dc_t)
	_fl_t = [[2.30, 0.24], [2.12, 0.15], [1.9, 0.135], [-1.85, 0.135], [-2.1, 0.2], [-2.28, 0.27]]
	# Tavan çizgisi: u = 0 ön cam tabanı, 1 kabin sonu
	var ch := 0.92 * cab_h / hs * 1.05
	var rise := func(v: float) -> float: return y_zb + v * ch * 0.38
	var dome := [0.0, 0.33, 0.66, 0.86, 0.97, 1.0, 0.96, 0.85, 0.68, 0.45]
	var flat := [0.0, 0.5, 0.86, 0.97, 1.0, 1.0, 0.99, 0.97, 0.94, 0.86]
	var us := [0.0, 0.08, 0.18, 0.28, 0.38, 0.5, 0.6, 0.7, 0.8, 0.9]
	_rf_t = []
	for k in us.size():
		_rf_t.append([us[k], y_zb if k == 0 else rise.call(lerpf(dome[k], flat[k], box))])
	_rf_t.append([1.0, lerpf(0.82, rise.call(0.62), box)])
	for pt in _rf_t:
		_rf_lookup.append([-pt[0],pt[1]])

static func _sorted(t: Array) -> Array:
	# z azalan sıra; çakışanları ayır
	t.sort_custom(func(a, b): return a[0] > b[0])
	for i in range(1, t.size()):
		if t[i][0] > t[i - 1][0] - 0.05:
			t[i][0] = t[i - 1][0] - 0.05
	return t

## z azalan tabloda Catmull-Rom ara değer
static func _cr(t: Array, z: float) -> float:
	var n := t.size()
	if z >= t[0][0]:
		return t[0][1]
	if z <= t[n - 1][0]:
		return t[n - 1][1]
	var i := 0
	while i < n - 2 and z < t[i + 1][0]:
		i += 1
	var p0: float = t[maxi(i - 1, 0)][1]
	var p1: float = t[i][1]
	var p2: float = t[i + 1][1]
	var p3: float = t[mini(i + 2, n - 1)][1]
	var s: float = (t[i][0] - z) / maxf(t[i][0] - t[i + 1][0], 0.0001)
	var s2 := s * s
	var s3 := s2 * s
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s3)

static func _smax(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (a - b) / k, 0.0, 1.0)
	return lerpf(b, a, h) + k * h * (1.0 - h)

func half_width(z: float) -> float:
	return _cr(_hw_t, z)

func shoulder_y(z: float) -> float:
	return _cr(_sh_t, z)

func deck_center(z: float) -> float:
	return _cr(_dc_t, z)

## Tekerlek kavisinin üst noktası (kavis dışında -1)
func arch_top(z: float) -> float:
	var best := -1.0
	for zw: float in _axles:
		var dz := (z - zw) * L
		var ra := 0.35 * ws + _arch
		if absf(dz) < ra:
			best = maxf(best, (0.335 + sqrt(ra * ra - dz * dz)) / hs)
	return best

func bottom_y(z: float) -> float:
	return maxf(_cr(_fl_t, z), arch_top(z))

## Çamurluk tepesi: tekerleklerin üstünde uzun yumuşak tümsek
func fender_y(z: float) -> float:
	var base := deck_center(z) + 0.03
	var hump := -1.0
	for zw in _axles:
		var spec := [zw,0.07 if zw>0.0 else 0.11,0.72]
		var dz: float = (z - spec[0]) * L
		var r: float = spec[2] * (0.8 if dz > 0.0 and spec[0] > 0.0 else 1.0)
		if absf(dz) < r:
			var q := 1.0 - (dz / r) * (dz / r)
			hump = maxf(hump, (0.335 + (0.35 * ws + spec[1]) * pow(q, 0.42)) / hs)
	return _smax(base, hump, 0.05)

func roof_y(z: float) -> float:
	if z > zb or z < ze:
		return -1.0
	return _cr_u((zb - z) / (zb - ze))

## 5.0: kabin yüzeyinin cam kabukları dışına sürekli uzatılmış hali (yalnız işaret alanı için; ön cam tabanı
## ve kabin sonunda güverteye dik iner). Böylece cam sınırı köşeli değil, düz bir çizgi olur.
func roof_ext(z: float) -> float:
	if z > zb:
		return _cr_u(0.0) - (z - zb) * 3.0
	if z < ze:
		return _cr_u(1.0) - (ze - z) * 3.0
	return _cr_u((zb - z) / (zb - ze))

func _cr_u(u: float) -> float:
	# _rf_t artan u; _cr z azalan bekler: -u ile çağır
	return _cr(_rf_lookup, -u)

func roof_half(z: float) -> float:
	var u := clampf((zb - z) / (zb - ze), 0.0, 1.0)
	return lerpf(0.62, 0.56, smoothstep(0.0, 0.25, u)) * lerpf(1.0, lerpf(0.72, 0.95, box), smoothstep(0.6, 1.0, u)) * (1.0 + box * 0.1) * _roof_w

## Üst yüzey: x (0 orta) konumundaki yükseklik ve kabin mi
func top_at(z: float, x: float) -> Vector2:
	var v := top_full(z, x)
	return Vector2(v.x, v.y)

## x: yükseklik, y: kabin (0/1), z: kabin yüzeyi - güverte (işaretli, sürekli; cam sınırı için)
func top_full(z: float, x: float) -> Vector3:
	var hw := half_width(z) * 0.985
	var ysh := shoulder_y(z)
	var ydc := deck_center(z)
	var yfp := maxf(fender_y(z), ydc + 0.02)
	var xf := 0.7 * hw
	var deck: float
	if x <= xf:
		deck = ydc + (yfp - ydc) * smoothstep(0.35, 0.92, x / xf)
	else:
		var s := clampf((x - xf) / maxf(hw - xf, 0.01), 0.0, 1.0)
		deck = ysh + (yfp - ysh) * pow(1.0 - pow(s, 2.3), 1.0 / 2.3)
	var yr := roof_ext(z)
	var wr := roof_half(z)
	var gb := hw * 0.9
	var c: float
	if x <= wr:
		c = yr - 0.045 * (x / wr) * (x / wr)
	else:
		c = yr - 0.045 - (x - wr) * (roof_ext(clampf(z, ze, zb)) - 0.045 - ydc) / maxf(gb - wr, 0.05)
	var d := c - deck
	if d > 0.0 and z <= zb and z >= ze:
		return Vector3(c, 1.0, d)
	return Vector3(deck, 0.0, minf(d, -0.0005))

## Uçlarda yuvarlatma çarpanları (plan genişliği, düşey)
func _end(z: float) -> Vector3:
	# 6.0: daha keskin uçlar (yumru burun yerine preslenmiş tampon köşesi)
	var lf := 0.2
	var lr := 0.2
	if z > Z_F - lf:
		var t := clampf((z - (Z_F - lf)) / lf, 0.0, 1.0)
		var ep := 4.4 + box * 3.0
		return Vector3(lerpf(0.78,1.0,pow(1.0-pow(t,ep),1.0/ep)),lerpf(0.72,1.0,pow(1.0-pow(t,4.0+box*3.0),1.0/(4.0+box*3.0))),0.36)
	if z < Z_R + lr:
		var t := clampf(((Z_R + lr) - z) / lr, 0.0, 1.0)
		return Vector3(lerpf(0.80,1.0,pow(1.0-pow(t,4.5),1.0/4.5)),lerpf(0.78,1.0,pow(1.0-pow(t,6.0),1.0/6.0)),0.42)
	return Vector3(1, 1, 0)

## Kesit: sağ yarı noktalar (alt ortadan üst ortaya) ve kabin bayrakları
func section(z: float, deck_n: int) -> Array:
	var hw := half_width(z)
	var yb := bottom_y(z)
	var ysh := maxf(shoulder_y(z), yb + 0.02)
	var pts: Array[Vector2] = []
	var flags: Array[float] = []
	var dist: Array[float] = []
	# 5.0: yan yüzey heykelsi: alt etek içe, belirgin karakter çizgisi (en geniş nokta), omuza doğru içe eğim
	var side := [[0.0, yb], [hw * 0.86, yb], [hw * 0.935, yb + 0.025], [hw * 0.965, lerpf(yb, ysh, 0.3)],
		[hw * 0.992, lerpf(yb, ysh, 0.6)], [hw, lerpf(yb, ysh, 0.72)], [hw * 0.975, lerpf(yb, ysh, 0.9)], [hw * 0.955, ysh]]
	# 5.1: kapılarda içe oyuk (arka tekerleğe doğru derinleşen yan hava kanalı yüzeyi) ışık-gölge verir
	var sc := smoothstep(0.95, 0.35, z * L) * smoothstep(-1.02, -0.62, z * L) * (1.0 - box * 0.6) * (_waist/0.06)
	var wy := [0.0, 0.0, 0.3, 1.0, 0.75, 0.25, 0.0, 0.0]
	for k in side.size():
		var p: Array = side[k]
		pts.append(Vector2(p[0] * (1.0 - 0.045 * sc * wy[k]), maxf(p[1], yb)))
		flags.append(0.0)
		dist.append(-0.3)
	for i in range(1, deck_n + 1):
		var x := hw * 0.955 * (1.0 - float(i) / deck_n)
		var tv := top_full(z, x)
		pts.append(Vector2(x, maxf(tv.x, yb + 0.02)))
		flags.append(tv.y)
		dist.append(clampf(tv.z, -0.3, 0.3))
	var e := _end(z)
	if e.z > 0.0:
		# 5.1: tampon (pivot altı) dik kalır ve plan daralması az olur; yalnız üst kısım yuvarlanır (blob burun olmasın)
		for i in pts.size():
			var py: float = pts[i].y
			var lo := clampf((e.z + 0.06 - py) / 0.18, 0.0, 1.0)
			var px: float = pts[i].x * lerpf(e.x, lerpf(1.0, e.x, 0.55), lo)
			if py > e.z:
				py = e.z + (py - e.z) * e.y
			pts[i] = Vector2(px, py)
	return [pts, flags, dist]

## Gövde ağı. Halkalar: uçlarda sıklaşan z dağılımı.
## 6.0: keskin çizgiler — omuz ve karakter çizgisi sütunları ile ön cam tabanı halkası çift köşeyle üretilir (her iki
## yanın normali ayrı), böylece gövde "şişirilmiş" değil preslenmiş sac gibi ışık kırar. part: 0 tam gövde,
## 1 kabin hariç (iç mekânlı araçta cam yerine ayrı kabin ağı), 2 yalnız kabin (camlı üst gövde).
const CREASES := [5, 7]

func build_mesh(rings: int, deck_n: int, part := 0) -> ArrayMesh:
	var zs: Array[float] = []
	for i in rings + 1:
		var s := float(i) / rings
		# uçlarda sık: cos dağılımı + doğrusal karışım
		var c := 0.5 - 0.5 * cos(PI * s)
		zs.append(lerpf(Z_F, Z_R, lerpf(s, c, 0.55)))
	# ön cam tabanı: aynı z'de iki halka (kırık çizgi)
	var dup_row := -1
	for i in range(1, zs.size()):
		if zs[i] < zb:
			zs.insert(i, zb)
			zs.insert(i, zb)
			dup_row = i + 1
			break
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 0
	var cab_rows: Array = []
	var row_i := 0
	var cap_rings:Array=[]
	for z in zs:
		var sec := section(z, deck_n)
		var pts: Array = sec[0]
		var fl: Array = sec[1]
		var ds: Array = sec[2]
		# tam halka: sağ yarı + sol yarı (ayna, uçlar hariç); kırık sütunlar iki kez
		var ring: Array[Vector3] = []
		var rf: Array[float] = []
		var rd: Array[float] = []
		var idx: Array[int] = []
		var sec_copy: Array[int] = []
		for i in pts.size():
			idx.append(i)
			sec_copy.append(0)
			if i in CREASES:
				idx.append(i)
				sec_copy.append(1)
		for i in range(pts.size() - 2, 0, -1):
			if i in CREASES:
				idx.append(-i)
				sec_copy.append(0)
			idx.append(-i)
			sec_copy.append(1 if i in CREASES else 0)
		var grp: Array[int] = []
		for j in idx:
			var i := absi(j)
			var sx := -1.0 if (j > 0 or (j == 0)) else 1.0
			ring.append(Vector3(sx * pts[i].x, pts[i].y, z))
			rf.append(fl[i])
			rd.append(ds[i])
			grp.append(sec_copy[grp.size()] + (2 if row_i == dup_row else 0))
		if row_i==0 or row_i==zs.size()-1:
			cap_rings.append(ring.duplicate())
		row_i += 1
		cols = ring.size()
		cab_rows.append(rf)
		for i in cols:
			st.set_color(Color(rf[i], 0, 0))
			st.set_uv(Vector2(float(i) / cols, z))
			st.set_uv2(Vector2(rd[i], 0.0))
			st.set_smooth_group(grp[i])
			st.add_vertex(ring[i])
	var rows := zs.size()
	for r in rows - 1:
		if r + 1 == dup_row:
			continue
		for k in cols:
			var k2 := (k + 1) % cols
			if part != 0:
				var all_cab: bool = cab_rows[r][k] > 0.5 and cab_rows[r][k2] > 0.5 and cab_rows[r + 1][k] > 0.5 and cab_rows[r + 1][k2] > 0.5
				if all_cab != (part == 2):
					continue
			var a := r * cols + k
			var b := r * cols + k2
			var c := a + cols
			var d := b + cols
			st.add_index(a); st.add_index(c); st.add_index(b)
			st.add_index(b); st.add_index(c); st.add_index(d)
	if part != 2:
		# Separate cap vertices keep real bumper face normals and close both end surfaces.
		var base_idx:=rows*cols
		for i in 2:
			var row := 0 if i==0 else rows-1
			var z := zs[row]
			st.set_color(Color(0,0,0))
			st.set_uv2(Vector2(-0.3,0))
			st.set_smooth_group(3+i)
			st.add_vertex(Vector3(0,(bottom_y(z)+deck_center(z))*0.5,z))
			for pt in cap_rings[i]:
				st.add_vertex(pt)
			for k in cols:
				var a := base_idx+1+k
				var b := base_idx+1+(k+1)%cols
				if i==0:
					st.add_index(base_idx); st.add_index(a); st.add_index(b)
				else:
					st.add_index(base_idx); st.add_index(b); st.add_index(a)
			base_idx+=cols+1

	st.generate_normals()
	return st.commit()

## 6.0: kesitin (sağ yarı) y yüksekliğindeki en dış x'i; kesit o yüksekliğe ulaşmıyorsa -1
func outline_x(z: float, y: float) -> float:
	var pts: Array = section(z, 10)[0]
	var best := -1.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if (a.y - y) * (b.y - y) <= 0.0 and absf(b.y - a.y) > 1e-5:
			best = maxf(best, lerpf(a.x, b.x, (y - a.y) / (b.y - a.y)))
	return best

## 6.0: ön (front) ya da arka uç yüzeyinde (x, y) noktası: uçtan içeri doğru kesit o x'e ilk ulaştığı z (ikili arama)
func end_point(x: float, y: float, front: bool) -> Vector3:
	var tip := Z_F if front else Z_R
	var inner := tip - 0.7 if front else tip + 0.7
	if outline_x(inner, y) < x:
		return Vector3(x, y, inner)
	var lo := tip
	var hi := inner
	for k in 18:
		var m := (lo + hi) * 0.5
		if outline_x(m, y) >= x:
			hi = m
		else:
			lo = m
	return Vector3(x, y, hi)
