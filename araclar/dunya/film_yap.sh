#!/bin/bash
# film_yap.sh cikti.mp4 muzik.ogg "dosya|BAŞLIK" ...
O=$1; M=$2; shift 2; F=/home/claude/f-speed/godot/assets/fonts/BarlowCondensed-ExtraBoldItalic.ttf; T=$(mktemp -d); n=0
for x in "$@"; do f=${x%%|*}; b=${x##*|}; ffmpeg -loglevel error -y -i $f -vf "scale=1280:576:flags=lanczos,drawbox=x=40:y=470:w=0:h=0,drawtext=fontfile=$F:text='$b':fontsize=54:fontcolor=white:borderw=4:bordercolor=black@0.75:x=(w-text_w)/2:y=112:enable='lt(t,2.6)',fade=in:0:8,fade=out:st=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $f | awk '{print $1-.27}'):d=.27" -an -c:v libx264 -crf 17 -preset fast -pix_fmt yuv420p $T/$n.mp4 & echo "file '$T/$n.mp4'" >> $T/l; n=$((n+1)); done; wait
ffmpeg -loglevel error -y -f concat -safe 0 -i $T/l -i $M -map 0:v -map 1:a -shortest -c:v libx264 -crf 19 -preset fast -pix_fmt yuv420p -c:a aac -b:a 160k -af "afade=in:d=.4,volume=.9" -movflags +faststart $O; rm -r "$T"
