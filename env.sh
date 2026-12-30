export PICO2_ICE_WS="$HOME/workspaces/pico2-ice"
source "$PICO2_ICE_WS/tools/oss-cad-suite/environment"
if [ -d "$PICO2_ICE_WS/.venv" ]; then
  source "$PICO2_ICE_WS/.venv/bin/activate"
fi
