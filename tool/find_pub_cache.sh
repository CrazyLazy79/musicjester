# Sets PUB to the pub cache folder. Source this file from other scripts.
if [ -n "${PUB_CACHE:-}" ]; then
  PUB="$PUB_CACHE"
elif [ -d "$HOME/.pub-cache" ]; then
  PUB="$HOME/.pub-cache"
elif [ -n "${LOCALAPPDATA:-}" ] && [ -d "$LOCALAPPDATA/Pub/Cache" ]; then
  PUB="$LOCALAPPDATA/Pub/Cache"
else
  PUB="$HOME/.pub-cache"
fi
