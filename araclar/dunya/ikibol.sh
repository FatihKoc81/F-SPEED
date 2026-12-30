#!/bin/bash
# Sürücüyü çökerten değişikliği bulur: her adımda bir kümeyi eski sürüme döndürüp garajda tek araç çizer
ESKI=705cdb83b083438cefc826db0e83a883a9c5fcaa; git fetch -q --depth=1 origin $ESKI
V="xvfb-run -a -s '-screen 0 2400x1080x24' godot --audio-driver Dummy --rendering-driver vulkan --rendering-method mobile --path godot"
al() { for g in $(git diff --name-only $ESKI HEAD -- "$@"); do git show $ESKI:$g > $g 2>/dev/null || rm -f $g; done; }
im() { timeout 600 godot --headless --editor --path godot --import > /dev/null 2>&1; }
dene() { s=$SECONDS; eval "GOLGE= KALITE=2 BOLUM=filo ARABA=stormline timeout 300 $V --fixed-fps 60 --script res://tools/cekim.gd" > /tmp/l.txt 2>&1; echo "IKIBOL $1: $(grep -c '^CEKIM' /tmp/l.txt) resim, $(grep -c 'signal 11' /tmp/l.txt) çökme, $((SECONDS-s)) sn"; grep -E "ERROR|at:" /tmp/l.txt | sed -n 7,12p; }
sade() { for x in $*; do printf 'shader_type spatial;\nvoid fragment(){ ALBEDO = vec3(0.2); }\n' > godot/shaders/$x.gdshader; done; }
S=godot/shaders
B=$S/car_paint.gdshaderinc; sade cam cam_saydam
case $1 in
ik_a) al $B;;
ik_b) sade jant; al $B;;
ik_c) sade jant; sed -i '/float kn = /d; /kisik/d; /vec3 nw = /d' $B;;
ik_d) sade jant; sed -i 's/SPECULAR = 0.28/SPECULAR = 0.6/' $B;;
ik_e) sade jant; sed -i 's/, 4.6)/, 4.0)/' $B;;
ik_f) sade jant; sed -i 's/metallic = 0.72/metallic = 0.45/; s/roughness = 0.34/roughness = 0.2/' $B;;
ik_g) sade jant; sed -i '/varying float kenarf/d; /kenarf = detailed/d; s/kenarf/cabf/g' $B;;
ik_h) sade jant; al $B; git checkout -q -- $S/cam.gdshader $S/cam_saydam.gdshader; sed -i 's/SPECULAR = .*/SPECULAR = 0.5;/' $S/cam.gdshaderinc;;
esac
git diff --stat -- godot/shaders
im; dene $1; tail -30 /tmp/l.txt
