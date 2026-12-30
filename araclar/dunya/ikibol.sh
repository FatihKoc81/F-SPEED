#!/bin/bash
# Sürücüyü çökerten değişikliği bulur: her adımda bir kümeyi eski sürüme döndürüp garajda tek araç çizer
ESKI=705cdb83b083438cefc826db0e83a883a9c5fcaa; git fetch -q --depth=1 origin $ESKI
V="xvfb-run -a -s '-screen 0 2400x1080x24' godot --audio-driver Dummy --rendering-driver vulkan --rendering-method mobile --path godot"
al() { for g in $(git diff --name-only $ESKI HEAD -- "$@"); do git show $ESKI:$g > $g 2>/dev/null || rm -f $g; done; }
im() { timeout 600 godot --headless --editor --path godot --import > /dev/null 2>&1; }
dene() { s=$SECONDS; eval "GOLGE= KALITE=${KAL:-2} BOLUM=filo ARABA=stormline timeout 300 $V --fixed-fps 60 --script res://tools/cekim.gd" > /tmp/l.txt 2>&1; echo "IKIBOL $1: $(grep -c '^CEKIM' /tmp/l.txt) resim, $(grep -c 'signal 11' /tmp/l.txt) çökme, $((SECONDS-s)) sn"; grep -E "ERROR|at:" /tmp/l.txt | sed -n 7,12p; }
G=godot/scripts/car_visual.gd; KAL=2
case $1 in
ik_tekis) export LP_NUM_THREADS=1;;
ik_dar) export LP_NATIVE_VECTOR_WIDTH=128;;
ik_onbelleksiz) export MESA_SHADER_CACHE_DISABLE=true;;
ik_sade) export GALLIVM_PERF=nopt;;
ik_golgesiz) sed -i 's/shadow_enabled = not GameState.low_gpu/shadow_enabled = false/' godot/scripts/main_menu.gd;;
ik_kalite1) KAL=1;;
ik_janteski) python3 - <<'P'
p='godot/scripts/car_visual.gd'; s=open(p).read()
s=s.replace('static func jant_malzeme(renk: Color, id: String, jr := 0.8) -> ShaderMaterial:','static func jant_malzeme(renk: Color, id: String, jr := 0.8) -> StandardMaterial3D:\n\tvar z := StandardMaterial3D.new()\n\tz.albedo_color = Color(0.3, 0.3, 0.3)\n\tz.metallic = 1.0\n\treturn z\nstatic func _jx(renk: Color, id: String, jr := 0.8) -> ShaderMaterial:')
s=s.replace('(rim.get_shader_parameter("renk") as Color)','rim.albedo_color'); open(p,'w').write(s)
P
;;
ik_cameski) python3 - <<'P'
p='godot/scripts/car_visual.gd'; s=open(p).read()
s=s.replace('static func _glass_mat(see_through: bool) -> ShaderMaterial:','static func _glass_mat(see_through: bool) -> StandardMaterial3D:\n\tvar z := _std(Color(0.015, 0.02, 0.026), 0.0, 0.03, 1.0)\n\tif see_through:\n\t\tz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA\n\t\tz.albedo_color.a = 0.8\n\treturn z\nstatic func _gx(see_through: bool) -> ShaderMaterial:')
s=s.replace('for c: ShaderMaterial in [_glass_mat(true), _glass_mat(false)]','for c: ShaderMaterial in []').replace('for p: ShaderMaterial in [paint, _glass_mat(true), _glass_mat(false)]','for p: ShaderMaterial in [paint]'); open(p,'w').write(s)
P
;;
esac
git diff --stat -- godot
im; dene $1; tail -30 /tmp/l.txt
