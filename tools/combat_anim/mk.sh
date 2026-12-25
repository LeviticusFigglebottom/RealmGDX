#!/bin/bash
# mk.sh <frames dir with kit folders> <out dir> : one mp4 (30 fps) and one contact strip per kit
IN="$(cd "$1" && pwd -W)"; mkdir -p "$2"; OUT="$(cd "$2" && pwd -W)"
for d in "$IN"/*/; do
  k=$(basename "$d"); n=$(ls "$d" | grep -c jpg); [ "$n" -gt 0 ] || continue
  step=$(( (n + 23) / 24 ))
  ( cd "$d" && ls *.jpg | sort | sed "s/^/file '/; s/$/'/" > list.txt
    ffmpeg -y -loglevel error -r 30 -f concat -safe 0 -i list.txt -c:v libx264 -crf 18 -pix_fmt yuv420p -r 30 "$OUT/tp_$k.mp4"
    ffmpeg -y -loglevel error -r 30 -f concat -safe 0 -i list.txt -vf "select='not(mod(n\,$step))',crop=640:540:320:120,scale=320:270,tile=8x3" -frames:v 1 -q:v 4 "$OUT/strip_$k.jpg" )
  echo "$k: $n frames, every ${step}th in the strip"
done
