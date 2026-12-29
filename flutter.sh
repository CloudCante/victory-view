#!/usr/bin/env bash
set -eu
export PATH="${FLUTTER_ROOT:-$HOME/development/flutter}/bin:$PATH"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
exec flutter "$@"
