# Sets PUB to the pub cache folder. Source this file from other scripts.
if [ -n "${PUB_CACHE:-}" ]; then
  PUB="$PUB_CACHE"
elif [ -n "${LOCALAPPDATA:-}" ] && [ -d "$LOCALAPPDATA/Pub/Cache" ]; then
  # Windows (Git Bash): use the Windows pub cache first when it exists.
  PUB="$LOCALAPPDATA/Pub/Cache"
elif [ -d "$HOME/.pub-cache" ]; then
  PUB="$HOME/.pub-cache"
else
  PUB="$HOME/.pub-cache"
fi
