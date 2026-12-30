#!/usr/bin/env bash
# Run the real Flutter app on a dedicated, local Android design emulator.
set -euo pipefail

project_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
sdk="${ANDROID_HOME:-$HOME/Android/Sdk}"
flutter="${FLUTTER_ROOT:-$HOME/development/flutter}/bin/flutter"
export ANDROID_HOME="$sdk"
export JAVA_HOME="${JAVA_HOME:-$HOME/apps/android-studio/jbr}"
export PATH="$JAVA_HOME/bin:$sdk/platform-tools:$PATH"

avd_name=victory_view_design
port=5560
serial="emulator-$port"
adb="$sdk/platform-tools/adb"
emulator="$sdk/emulator/emulator"
avdmanager="$sdk/cmdline-tools/latest/bin/avdmanager"
image='system-images;android-36;google_apis;x86_64'
cache="${XDG_CACHE_HOME:-$HOME/.cache}/victory-view"

prepare_emulator() {
  if "$emulator" -list-avds | grep -Fxq "$avd_name"; then
    return
  fi
  if [[ ! -d "$sdk/system-images/android-36/google_apis/x86_64" ]]; then
    printf 'Install the Android 36 Google APIs x86_64 system image first.\n' >&2
    return 1
  fi
  printf 'no\n' | "$avdmanager" create avd -n "$avd_name" -k "$image" -d pixel_7
}

verify_emulator() {
  local actual
  actual="$("$adb" -s "$serial" emu avd name | head -n 1 | tr -d '\r')"
  if [[ "$actual" != "$avd_name" ]]; then
    printf 'Refusing to use %s: it is not %s.\n' "$serial" "$avd_name" >&2
    return 1
  fi
}

boot_emulator() {
  local pid='' 
  local -a extra=()
  if [[ "${1:-}" == headless ]]; then
    extra=(-no-window -no-audio)
  fi
  prepare_emulator
  mkdir -p "$cache"
  if ! "$adb" devices | awk -v serial="$serial" '$1 == serial { found=1 } END { exit !found }'; then
    nohup "$emulator" -avd "$avd_name" -port "$port" -gpu auto "${extra[@]}" >"$cache/emulator.log" 2>&1 </dev/null &
    pid=$!
  fi
  for ((attempt=0; attempt<180; attempt++)); do
    if [[ -n "$pid" ]] && ! kill -0 "$pid" 2>/dev/null; then
      printf 'Emulator exited during startup. Check %s/emulator.log\n' "$cache" >&2
      return 1
    fi
    if [[ "$("$adb" -s "$serial" get-state 2>/dev/null || true)" == device ]]; then
      verify_emulator
      if [[ "$("$adb" -s "$serial" shell getprop sys.boot_completed | tr -d '\r')" == 1 ]]; then
        printf 'Design emulator ready: %s\n' "$serial"
        return
      fi
    fi
    sleep 2
  done
  printf 'Emulator did not boot. Check %s/emulator.log\n' "$cache" >&2
  return 1
}

cd "$project_dir"
case "${1:-run}" in
  prepare) prepare_emulator ;;
  boot) boot_emulator ;;
  boot-headless) boot_emulator headless ;;
  run)
    boot_emulator
    exec "$flutter" run -d "$serial"
    ;;
  *) printf 'Usage: bash tool/design.sh [prepare|boot|boot-headless|run]\n' >&2; exit 2 ;;
esac
