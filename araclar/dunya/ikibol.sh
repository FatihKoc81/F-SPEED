#!/bin/bash
# Sürücüyü çökerten değişikliği bulur: her adımda bir kümeyi eski sürüme döndürüp garajda tek araç çizer
ESKI=705cdb83b083438cefc826db0e83a883a9c5fcaa; git fetch -q --depth=1 origin $ESKI
V="xvfb-run -a -s '-screen 0 2400x1080x24' godot --audio-driver Dummy --rendering-driver vulkan --rendering-method mobile --path godot"
al() { for g in $(git diff --name-only $ESKI HEAD -- "$@"); do git show $ESKI:$g > $g 2>/dev/null || rm -f $g; done; }
im() { timeout 600 godot --headless --editor --path godot --import > /dev/null 2>&1; }
dene() { s=$SECONDS; eval "GOLGE= KALITE=2 BOLUM=filo ARABA=stormline timeout 300 $V --fixed-fps 60 --script res://tools/cekim.gd" > /tmp/l.txt 2>&1; echo "IKIBOL $1: $(grep -c '^CEKIM' /tmp/l.txt) resim, $(grep -c 'signal 11' /tmp/l.txt) çökme, $((SECONDS-s)) sn"; grep -E "ERROR|at:" /tmp/l.txt | sed -n 7,12p; }
sade() { for x in $*; do printf 'shader_type spatial;\nvoid fragment(){ ALBEDO = vec3(0.2); }\n' > godot/shaders/$x.gdshader; done; }
S=godot/shaders
case $1 in
ik_hepsade) sade jant cam cam_saydam;;
ik_camvernik) sade jant; sed -i 's/CLEARCOAT[A-Z_]* = .*//' $S/cam.gdshaderinc;;
ik_camyansiz) sade jant; sed -i 's/if (yansima > 0) {/if (false) {/' $S/cam.gdshaderinc;;
ik_yalnizcam) sade jant cam_saydam;;
ik_yalnizsaydam) sade jant cam;;
ik_yalnizjant) sade cam cam_saydam;;
ik_jantvernik) sade cam cam_saydam; sed -i 's/CLEARCOAT[A-Z_]* = .*//' $S/jant.gdshader;;
ik_jantduz) sade cam cam_saydam; sed -i 's/normalize(ln).x/1.0/; s/sin(lr \* 420.0)/1.0/' $S/jant.gdshader;;
esac
im; dene $1; tail -30 /tmp/l.txt
