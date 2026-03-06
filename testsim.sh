#!/usr/bin/env bash
# run_sim.sh – Run the headless game simulation and report errors.
#
# Usage:
#   ./run_sim.sh                   # run with default settings
#   ./run_sim.sh --no-color        # plain text (for CI)
#   GODOT=godot4 ./run_sim.sh      # custom Godot binary
#
# Exit codes:
#   0  – simulation completed, no errors detected
#   1  – Godot errors or script errors found in output
#   2  – simulation timed out (see RESULT: TIMEOUT in output)

set -euo pipefail

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
SCENE="res://scenes/testing/game_sim_runner.tscn"
LOG_FILE="/tmp/civisim_sim_$$.log"
OS_TIMEOUT=10   # hard kill after 30 real-seconds regardless of anything

# ── Colour helpers ──────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
if [[ "${1:-}" == "--no-color" ]]; then RED=''; GREEN=''; YELLOW=''; NC=''; fi

echo -e "${YELLOW}Running simulation...${NC}"
echo "  Godot : $GODOT"
echo "  Scene : $SCENE"
echo "  Log   : $LOG_FILE"
echo ""

# ── Run Godot headless ──────────────────────────────────────────────────────
set +e
"$GODOT" --path "$PROJECT_DIR" --headless --scene "$SCENE" 2>&1 | tee "$LOG_FILE" &
GODOT_PID=$!
# macOS has no GNU timeout; kill manually after OS_TIMEOUT real-seconds
(sleep "$OS_TIMEOUT" && kill "$GODOT_PID" 2>/dev/null && echo "OS_KILLED") &
WATCHDOG_PID=$!
wait "$GODOT_PID"
GODOT_EXIT=$?
kill "$WATCHDOG_PID" 2>/dev/null
wait "$WATCHDOG_PID" 2>/dev/null
set -e

if grep -q "OS_KILLED" "$LOG_FILE" 2>/dev/null || [[ "$GODOT_EXIT" -eq 137 ]]; then
    echo -e "${RED}OS TIMEOUT: Godot was killed after ${OS_TIMEOUT}s${NC}"
    rm -f "$LOG_FILE"
    exit 2
fi

echo ""

# ── Parse output for errors ─────────────────────────────────────────────────
# Godot prints runtime errors as:   E {timestamp}  file:func: message
# Script errors show as:            SCRIPT ERROR: ...
# Parser errors show as:            PARSE ERROR: ...
# NOTE: plain "ERROR: N RID allocations..." lines are harmless headless-renderer
#       cleanup messages emitted at every exit – we deliberately exclude them.
ERRORS=$(grep -E \
    '^E [0-9]|SCRIPT ERROR:|PARSE ERROR:' \
    "$LOG_FILE" || true)

# Check for timeout
TIMED_OUT=$(grep -c "RESULT: TIMEOUT" "$LOG_FILE" || true)

# ── Report ──────────────────────────────────────────────────────────────────
if [[ -n "$ERRORS" ]]; then
    echo -e "${RED}=== ERRORS DETECTED ===${NC}"
    echo "$ERRORS"
    echo ""
fi

if [[ "$TIMED_OUT" -gt 0 ]]; then
    echo -e "${RED}SIMULATION TIMED OUT${NC}"
    rm -f "$LOG_FILE"
    exit 2
fi

if [[ -n "$ERRORS" ]]; then
    echo -e "${RED}SIMULATION FAILED (errors above)${NC}"
    rm -f "$LOG_FILE"
    exit 1
fi

echo -e "${GREEN}SIMULATION PASSED – no errors detected${NC}"
rm -f "$LOG_FILE"
exit 0
