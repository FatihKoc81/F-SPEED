#!/usr/bin/env bash
# Run from the CI workspace. Each instance uses a fresh profile and the same
# 1280x720 viewport. Rendering is only enabled for the selected racing poses.
set -euo pipefail
group="$1"
revision="${2:-current}"
driver="${3:-vulkan}"
method=mobile
if [[ $driver == opengl3 ]]; then method=gl_compatibility; fi
mkdir -p evidence
export SHOT_DIR="$PWD/evidence"
export FS_QA_BASELINE=0
if [[ $revision == baseline ]]; then
    export FS_QA_BASELINE=1
    cp current/godot/tools/coast_snow_finish_qa.{gd,tscn} baseline/godot/tools/
fi
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path "$revision/godot" --editor --import --quit >"evidence/$revision-import.log" 2>&1
if grep -E 'SCRIPT ERROR|Parse Error' "evidence/$revision-import.log"; then exit 1; fi

capture_race() {
    local course="$1" quality="$2" night="${3:-0}" mode="${4:-race}"
    local scene=coast_snow_finish_qa log="evidence/$revision-$1-$2-$night-$mode"
    export FS_QA_TRACK="$course" FS_QA_QUALITY="$quality" FS_QA_NIGHT="$night" FS_QA_KIND=render
    export SNOW_Q="$quality" SLIDE=0
    if [[ $mode == drift ]]; then scene=nivalis_test; export SLIDE=1; fi
    for attempt in 1 2; do
        local out="$log-$attempt.log"
        local threads=4
        if [[ $attempt == 2 ]]; then threads=1; fi
        echo "Capturing $driver $revision $course $quality $night $mode attempt $attempt"
        # Keep a driver failure separate from a failed in-game assertion.
        if env XDG_DATA_HOME="$(mktemp -d)" LP_NUM_THREADS="$threads" \
            timeout 720 xvfb-run -a -s '-screen 0 1280x720x24' godot --path "$revision/godot" \
            --single-threaded-scene --render-thread safe --rendering-method "$method" \
            --rendering-driver "$driver" --audio-driver Dummy --resolution 1280x720 \
            --fixed-fps 60 "res://tools/$scene.tscn" >"$out" 2>&1; then
            head -3 "$out"
            if grep -E 'SCRIPT ERROR|SHADER ERROR|Shader compilation failed|^FAIL ' "$out"; then return 1; fi
            grep -E '^RENDER_METRIC|^SOFTWARE_WALL_FPS|^CATALOG_LOD|^GRID |^FRAME |^SLIDE telemetry|^FINISH_QA|^NIVALIS_CHECK' "$out"
            grep -qE '^FINISH_QA .*failures=0|^NIVALIS_CHECK failed=0' "$out" || return 1
            return 0
        else
            local status=$?
            tail -30 "$out"
            if [[ $status != 124 ]] && ! grep -qE 'signal 11|Segmentation fault' "$out"; then return 1; fi
        fi
    done
    return 1
}

last="$group"
if [[ $group -lt 10 ]]; then last=$((group+4)); fi
errors=0
for course in $(seq "$group" "$last"); do
    for quality in 0 1; do
        capture_race "$course" "$quality" || errors=1
    done
done
if [[ $revision == current && $group == 11 ]]; then capture_race 11 1 1 || errors=1; fi
if [[ $revision == current && $group == 10 ]]; then capture_race 10 1 0 drift || errors=1; fi
exit "$errors"
