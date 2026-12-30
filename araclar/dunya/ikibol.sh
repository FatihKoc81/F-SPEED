#!/bin/bash
# Sürücüyü çökerten değişikliği bulur: her adımda bir kümeyi eski sürüme döndürüp garajda tek araç çizer
ESKI=705cdb83b083438cefc826db0e83a883a9c5fcaa; git fetch -q --depth=1 origin $ESKI
V="xvfb-run -a -s '-screen 0 2400x1080x24' godot --audio-driver Dummy --rendering-driver vulkan --rendering-method mobile --path godot"
al() { for g in $(git diff --name-only $ESKI HEAD -- "$@"); do git show $ESKI:$g > $g 2>/dev/null || rm -f $g; done; }
im() { timeout 600 godot --headless --editor --path godot --import > /dev/null 2>&1; }
dene() { s=$SECONDS; eval "GOLGE= KALITE=2 BOLUM=filo ARABA=stormline timeout 300 $V --fixed-fps 60 --script res://tools/cekim.gd" > /tmp/l.txt 2>&1; echo "IKIBOL $1: $(grep -c '^CEKIM' /tmp/l.txt) resim, $(grep -c 'signal 11' /tmp/l.txt) çökme, $((SECONDS-s)) sn"; grep -E "ERROR|at:" /tmp/l.txt | sed -n 7,12p; }
case $1 in
ik_yeni) ;;
ik_hepsi) al godot/assets godot/scripts godot/shaders;;
ik_betik) al godot/scripts;;
ik_govde) al godot/assets/cars;;
ik_golge) al godot/shaders godot/scripts/car_visual.gd;;
ik_studyo) al godot/scripts/fx.gd;;
ik_uc) for a in ironclad kaya fr1; do al godot/assets/cars/$a.glb; done;;
ik_boya) al godot/shaders/car_paint.gdshaderinc;;
esac
im; dene $1; tail -30 /tmp/l.txt
