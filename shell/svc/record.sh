#!/bin/bash
# record.sh "X,Y WIDTHxHEIGHT" or record.sh SCREEN: films until its input closes, then says which file it is
set -uo pipefail
umask 077
dir="$HOME/Videos/Recordings"
mkdir -p "$dir"
file="$dir/$(date '+%F %H-%M-%S').mp4"
case "$1" in *,*) where=(-g "$1") ;; *) where=(-o "$1") ;; esac
# what you hear, never the microphone
sink="$(wpctl inspect @DEFAULT_AUDIO_SINK@ 2>/dev/null | sed -n 's/.*node\.name = "\(.*\)"/\1/p')"
sleep 0.3 # the screenshot bar fades out first

# fedora leaves some of these out, so take the first that works. some machines have no sound to film
pid=
try() {
    wf-recorder -y "${where[@]}" -r 30 -f "$file" "$@" >/dev/null 2>&1 </dev/null &
    pid=$!
    for _ in 1 2 3 4 5 6 7 8; do
        sleep 0.1
        kill -0 "$pid" 2>/dev/null || { pid=; return 1; }
    done
}
for sound in ${sink:+"--audio=$sink.monitor"} ""; do
    try -c libx264 -p preset=veryfast -p crf=23 ${sound:+"$sound"} && break
    try -c libopenh264 -p b=12000000 ${sound:+"$sound"} && break
    try -c libvpx-vp9 -p deadline=realtime -p cpu-used=8 -p b=8000000 ${sound:+"$sound"} && break
done
[ "$pid" ] || { rm -f "$file"; exit 1; }
echo started
cat >/dev/null
kill -INT "$pid" 2>/dev/null
wait "$pid"
[ -s "$file" ] && echo "$file"
