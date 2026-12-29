#!/usr/bin/env bash
set -eu
export PATH="${FLUTTER_ROOT:-$HOME/development/flutter}/bin:$PATH"
dart format lib test tool
dart tool/check.dart
