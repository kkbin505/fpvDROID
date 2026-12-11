#!/bin/sh
# bench.sh: can this board keep up with fpvDROID's analog receiver?
# Plays a synthetic NTSC recording through the real radio code (kp_sim: no
# adapter needed) at 40 and 20 MS/s, with and without --comb --smooth, and
# prints the load of each thread. A load near or above 1.0 = too slow.
#   sh bench.sh [BIN_DIR] [SECONDS]      (defaults: ./bin next to this script, 20)
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
BIN=${1:-$HERE/bin}
SECS=${2:-20}
WORK=${TMPDIR:-/tmp}/fpvdroid-bench
mkdir -p "$WORK"

# 1 s of NTSC (30 frames, played in a loop) at 5769 MHz, CNR 20 dB, 40 MS/s: 160 MB
if [ ! -s "$WORK/r4.cs16" ]; then
	echo "making the test signal in $WORK ..."
	"$BIN/kp_gen" "$WORK/r4" --mhz 5769 --cnr 20
fi

echo "cpu: $(grep -m1 -i 'model name\|cpu part' /proc/cpuinfo | sed 's/.*: //') x $(nproc)"
for f in /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq; do
	[ -r "$f" ] && echo "$(basename "$f"): $(cat "$f")"
done

run() {
	name=$1; shift
	log="$WORK/$name.log"
	KP_SIM_FILE="$WORK/r4.cs16" timeout -s INT "$SECS" "$BIN/kp_sim" --watch 5769 "$@" 2> "$log" || true
	# skip the first 5 s (start-up), average the rest
	grep '^{' "$log" | tail -n +6 | awk -v name="$name" '
	function num(k,  m) { if (match($0, "\"" k "\":[-0-9.e+]+")) { m = substr($0, RSTART, RLENGTH); sub(/.*:/, "", m); return m + 0 } return 0 }
	{ n++; dsp += num("dsp_load"); dec += num("decode_load"); fps += num("fps");
	  drop = num("dropped"); ddrop = num("decode_dropped"); late = num("late_busy"); lock = num("lock") }
	END { if (!n) { printf "%-22s no status lines (see the log)\n", name; exit }
	      printf "%-22s dsp_load %.2f  decode_load %.2f  fps %.1f/59.94  dropped %d  decode_dropped %d  late_busy %d  lock %.2f\n",
	             name, dsp/n, dec/n, fps/n, drop, ddrop, late, lock }'
}

run 40msps
run 40msps-comb-smooth --comb --smooth
run 20msps --msps 20
run 20msps-comb-smooth --msps 20 --comb --smooth
echo "logs: $WORK/*.log"
