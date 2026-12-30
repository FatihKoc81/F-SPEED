#!/bin/bash
# bütün gövdeleri oyuna koyar: üretilmiş glb + normal + ortam gölgesi
set -e
A=/home/claude/f-speed/godot/assets/cars; cd /home/claude/f-speed/araclar/arac
cp /home/user/w/yeni2/*.glb $A/; for a in meridian vanguard stormline aerion; do cp /tmp/ham/$a.glb $A/; done
for a in meridian vanguard stormline aerion asteron9r fr1 goliath ironclad kaya pasa zevran riva58 heritage72 norvex; do echo $A/$a.glb; done | xargs -P4 -n3 python3 normal.py > /dev/null
ls $A/*.glb | xargs -P2 -n6 python3 ao.py | cut -c1-60
