#!/bin/sh
# Run from any working directory. GODOT may point at the macOS editor binary.
set -eu
cd "$(dirname "$0")/.."
godot=${GODOT:-godot}
logs=$(mktemp -d "${TMPDIR:-/tmp}/remote-tests.XXXXXX")
trap 'rm -f "$logs"/command.log && rmdir "$logs"' EXIT
run() {
    if "$godot" --headless "$@" >"$logs/command.log" 2>&1; then
        # Some Godot runtime errors do not make the process exit non-zero.
        if ! grep -Eq 'ERROR:|SCRIPT ERROR|SHADER ERROR|instances were leaked' "$logs/command.log"; then
            tail -n 1 "$logs/command.log"
            return
        fi
    fi
    cat "$logs/command.log" >&2
    exit 1
}
printf 'Godot '
"$godot" --version
run --import
for script in tests/grid_test tests/input_test tests/camera_test tests/shore_test tests/show_test tests/crowd_test tests/crossing_test characters/tests/pose_test characters/tests/body_test characters/tests/mantle_test characters/tests/gaze_test characters/tests/umbrella_test \
    vehicles/tests/fleet_test vehicles/tests/wake_test vehicles/tests/lighting_test vehicles/tests/cabin_test vehicles/tests/boarding_test world/tests/harbour_test tests/door_test tests/play_test tests/resume_test tests/reel tests/after_hours tests/exit_test
do
    fps=60
    if [ "$script" = tests/reel ] || [ "$script" = tests/after_hours ]; then fps=24; fi
    printf '%s  ' "$script"
    run --fixed-fps "$fps" --script "res://$script.gd" -- --qa --exercise-audio
done
printf '%s\n' "All tests passed."
