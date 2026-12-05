#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v dart >/dev/null 2>&1; then
  echo "Dart SDK not found. Verify Flutter is installed: flutter doctor"
  exit 1
fi

# Prefer the free-tier capable Gemini model. Provider keys are read only by the
# local Dart server and never put in Flutter's --dart-define or git history.
export AI_PROVIDER="${AI_PROVIDER:-gemini}"

case "$AI_PROVIDER" in
  gemini)
    if [[ -z "${GEMINI_API_KEY:-}" ]]; then
      read -r -s -p "Enter Gemini API key (server-side only, hidden): " GEMINI_API_KEY
      printf '\n'
      if [[ -z "$GEMINI_API_KEY" ]]; then
        echo "No Gemini API key provided. Server will not send AI requests."
        exit 1
      fi
      export GEMINI_API_KEY
    fi
    export GEMINI_MODEL="${GEMINI_MODEL:-gemini-3.1-flash-lite}"
    ;;
  openai)
    if [[ -z "${OPENAI_API_KEY:-}" ]]; then
      read -r -s -p "Enter OpenAI API key (server-side only, hidden): " OPENAI_API_KEY
      printf '\n'
      if [[ -z "$OPENAI_API_KEY" ]]; then
        echo "No OpenAI API key provided."
        exit 1
      fi
      export OPENAI_API_KEY
    fi
    ;;
  *)
    echo "AI_PROVIDER must be gemini or openai."
    exit 2
    ;;
esac

echo "Starting Yak Assistant Dart gateway using $AI_PROVIDER..."
dart run server/bin/server.dart
