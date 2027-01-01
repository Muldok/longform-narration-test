#!/bin/bash
set -euo pipefail
test -n "${SRC_URL:-}" || { echo "secret missing"; exit 1; }
curl -sS -L --fail --max-time 1200 -o source.mp4 "$SRC_URL"
ls -la source.mp4
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 source.mp4)
echo "duration $DUR"
VKBPS=$(python3 -c "import sys; d=float(sys.argv[1]); print(int(5.6e6*8/1000/d - 96))" "$DUR")
echo "video kbps $VKBPS"
VF="scale=720:1280:force_original_aspect_ratio=decrease,pad=720:1280:(ow-iw)/2:(oh-ih)/2,setsar=1,format=yuv420p"
ffmpeg -y -loglevel error -i source.mp4 -map 0:v:0 -vf "$VF" -c:v libx264 -preset medium -b:v ${VKBPS}k -pass 1 -passlogfile pl -an -f mp4 /dev/null
ffmpeg -y -loglevel error -i source.mp4 -map 0:v:0 -map 0:a:0? -vf "$VF" -c:v libx264 -preset medium -b:v ${VKBPS}k -pass 2 -passlogfile pl -c:a aac -b:a 96k -ac 2 -movflags +faststart "$OUT"
SIZE=$(stat -c %s "$OUT")
echo "size $SIZE"
test "$SIZE" -le 6000000
ffprobe -v error -show_entries stream=codec_type,width,height -of csv=p=0 "$OUT"
