#!/bin/bash
# Sürücüyü çökerten değişikliği bulur: her adımda bir parçayı sadeleştirip garajda tek araç çizer
ESKI=705cdb8; git fetch -q --depth=1 origin $ESKI || true
V="xvfb-run -a -s '-screen 0 2400x1080x24' godot --audio-driver Dummy --rendering-driver vulkan --rendering-method mobile --path godot"
sade() { printf 'shader_type spatial;\nvoid fragment(){ ALBEDO = vec3(0.2); }\n' > godot/shaders/$1.gdshader; }
dene() { rm -f out/*.jpg; eval "GOLGE= KALITE=2 BOLUM=filo ARABA=stormline timeout 240 $V --fixed-fps 60 --script res://tools/cekim.gd" > /tmp/l.txt 2>&1; echo "IKIBOL $1: $(grep -c '^CEKIM' /tmp/l.txt) resim, $(grep -c 'signal 11' /tmp/l.txt) çökme"; git checkout -q -- godot; }
dene hepsi
sade jant; dene jant-sade
sade cam; sade cam_saydam; dene cam-sade
sade cam_saydam; dene saydam-sade
git show $ESKI:godot/shaders/car_paint.gdshaderinc > godot/shaders/car_paint.gdshaderinc; dene boya-eski
git show $ESKI:godot/scripts/fx.gd > godot/scripts/fx.gd; dene studyo-eski
sed -i 's/CLEARCOAT[A-Z_]* = .*//' godot/shaders/cam.gdshaderinc; dene cam-verniksiz
sed -i 's/CLEARCOAT[A-Z_]* = .*//' godot/shaders/jant.gdshader; dene jant-verniksiz
for g in $(git diff --name-only $ESKI HEAD -- godot/assets/cars); do git show $ESKI:$g > $g; done; timeout 600 godot --headless --editor --path godot --import > /dev/null 2>&1; dene govdeler-eski
