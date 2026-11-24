#!/bin/bash
set -u

cd "$(dirname "$0")" || exit 1
PORT=8765
URL="http://127.0.0.1:${PORT}"

echo "PhotoKit · Stop Script"

if ! command -v lsof >/dev/null 2>&1; then
  echo "Error: lsof not found. Cannot check port usage."
  sleep 3
  exit 1
fi

PIDS="$(lsof -ti tcp:${PORT} -sTCP:LISTEN 2>/dev/null || true)"
if [ -z "$PIDS" ]; then
  echo "Service is not running on port ${PORT}."
  if [ -t 1 ]; then
    echo "This window will close in 3 seconds."
    sleep 3
  fi
  exit 0
fi

STOPPED=0
SKIPPED=0
for pid in $PIDS; do
  CMD="$(ps -p "$pid" -o command= 2>/dev/null || true)"
  case "$CMD" in
    *server.py*)
      echo "Stopping service PID $pid"
      kill "$pid" 2>/dev/null || true
      STOPPED=1
      ;;
    *)
      echo "Skipped non-project process PID $pid: $CMD"
      SKIPPED=1
      ;;
  esac
done

for i in 1 2 3 4 5 6 7 8 9 10; do
  if ! lsof -ti tcp:${PORT} -sTCP:LISTEN >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

if lsof -ti tcp:${PORT} -sTCP:LISTEN >/dev/null 2>&1; then
  echo "Error: port ${PORT} is still in use. Service may not have stopped."
  if [ -t 1 ]; then
    sleep 5
  fi
  exit 1
fi

if [ "$STOPPED" -eq 1 ]; then
  echo "Service stopped."
elif [ "$SKIPPED" -eq 1 ]; then
  echo "No PhotoKit service was stopped; port ${PORT} belongs to another process."
fi

if [ -t 1 ]; then
  echo "This window will close in 3 seconds."
  sleep 3
fi
