#!/bin/bash
# Sürücüyü çökerten değişikliği bulur: her adımda bir kümeyi eski sürüme döndürüp garajda tek araç çizer
ESKI=705cdb83b083438cefc826db0e83a883a9c5fcaa; git fetch -q --depth=1 origin $ESKI
V="xvfb-run -a -s '-screen 0 2400x1080x24' godot --audio-driver Dummy --rendering-driver vulkan --rendering-method mobile --path godot"
al() { for g in $(git diff --name-only $ESKI HEAD -- "$@"); do git show $ESKI:$g > $g 2>/dev/null || rm -f $g; done; }
im() { timeout 600 godot --headless --editor --path godot --import > /dev/null 2>&1; }
dene() { s=$SECONDS; eval "GOLGE= KALITE=${KAL:-2} BOLUM=filo ARABA=stormline timeout 300 $V --fixed-fps 60 --script res://tools/cekim.gd" > /tmp/l.txt 2>&1; echo "IKIBOL $1: $(grep -c '^CEKIM' /tmp/l.txt) resim, $(grep -c 'signal 11' /tmp/l.txt) çökme, $((SECONDS-s)) sn"; grep -E "ERROR|at:" /tmp/l.txt | sed -n 7,12p; }
KAL=2; J=godot/shaders/jant.gdshader
case $1 in
ik_ayri) ;;
ik_uvli) sed -i 's/ln = NORMAL;/ln = NORMAL + vec3(UV, COLOR.r) * 0.0001;/' $J;;
ik_ortakstd) python3 - <<'P'
p='godot/scripts/car_visual.gd'; s=open(p).read()
s=s.replace('static func jant_malzeme(renk: Color, id: String, jr := 0.8) -> ShaderMaterial:','static var _oz: StandardMaterial3D\nstatic func jant_malzeme(renk: Color, id: String, jr := 0.8) -> StandardMaterial3D:\n\tif _oz == null:\n\t\t_oz = StandardMaterial3D.new()\n\t\t_oz.metallic = 1.0\n\treturn _oz\nstatic func _jx(renk: Color, id: String, jr := 0.8) -> ShaderMaterial:')
s=s.replace('(rim.get_shader_parameter("renk") as Color)','rim.albedo_color'); open(p,'w').write(s)
P
;;
ik_tepesiz) sed -i 's/ln = NORMAL;/ln = vec3(1.0);/; s/lr = length(VERTEX.yz);/lr = 0.5;/' $J;;
esac
git diff --stat -- godot
im; dene $1; tail -30 /tmp/l.txt
