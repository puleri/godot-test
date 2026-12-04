#!/usr/bin/env bash
set -euo pipefail

phase=${1:-}
if [[ ! "$phase" =~ ^(blockout|round[1-5]|final)$ || $# -gt 2 || ( $# -eq 2 && "$2" != "--movie" ) ]]; then
    printf 'Usage: bash tools/level_review/capture_dead_letter.sh {blockout|round1..round5|final} [--movie]\n' >&2
    exit 2
fi

project="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$project"
output="$project/review/level-1-2/$phase"
godot_bin=${GODOT_BIN:-godot}
harness="tools/level_review/observe.gd"

for route in overview covered open recovery watch-capture; do
    run="$output/$route"
    mkdir -p "$run"
    args=(--path "$project" --resolution 1120x700 --audio-driver Dummy --log-file "$run/godot.log")
    if [[ "$route" != overview ]]; then
        args+=(--fixed-fps 60)
    fi
    "$godot_bin" "${args[@]}" --script "$harness" -- "res://tools/level_review/routes/dead-letter-$route.json" "$run"
done

if [[ ${2:-} == --movie ]]; then
    review_movie_tmp="$(mktemp -d "${TMPDIR:-/tmp}/rook-dead-letter-record.XXXXXX")"
    printf 'Recording to %s\n' "$review_movie_tmp"
    "$godot_bin" --path "$project" --fixed-fps 60 --resolution 800x500 --audio-driver Dummy \
        --log-file "$review_movie_tmp/godot.log" --script "$harness" -- \
        res://tools/level_review/routes/dead-letter-covered.json "$review_movie_tmp" --record
    if command -v ffmpeg >/dev/null 2>&1; then
        ffmpeg -nostdin -n -loglevel warning -framerate 15 -i "$review_movie_tmp/frames/%06d.jpg" \
            -c:v libx264 -pix_fmt yuv420p -movflags +faststart "$output/walkthrough.mp4"
        ffmpeg -nostdin -v error -xerror -i "$output/walkthrough.mp4" -f null -
    else
        swift -module-cache-path "$review_movie_tmp/swift-cache" \
          tools/level_review/encode_recording.swift "$review_movie_tmp/frames" "$output/walkthrough.mp4"
    fi
    mkdir -p "$output/walkthrough-evidence"
    cp "$review_movie_tmp/run.json" "$review_movie_tmp/godot.log" "$output/walkthrough-evidence/"
    rm -rf "$review_movie_tmp"
fi
