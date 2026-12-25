#!/bin/bash
# mp4strip.sh <mp4> <out.jpg> <from> <to> <every> [cols] : close strip round the hero from a film (1280 or 1920 wide)
W=$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$1" | tr -d '\r'); K=$(( W / 640 ))
n=$(( ($4 - $3) / $5 + 1 )); cols=${6:-12}; rows=$(( (n + cols - 1) / cols ))
ffmpeg -y -loglevel error -i "$1" -vf "select='between(n\,$3\,$4)*not(mod(n-$3\,$5))',crop=$((160*K)):$((200*K)):$((240*K)):$((110*K)),scale=224:280,tile=${cols}x$rows" -frames:v 1 -q:v 3 "$2"; echo "$2 $n frames"
