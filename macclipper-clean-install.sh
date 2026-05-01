#!/bin/bash

set -euo pipefail

readonly SCRIPT_NAME="macclipper-clean-install"

DRY_RUN=0

declare -a REMOVED_ITEMS=()
declare -a PRESERVED_CLIP_DIRS=()
declare -a PRESERVED_SETTINGS_FILES=()
declare -a ERRORS=()

usage() {
  cat <<'EOF'
Usage: macclipper-clean-install.sh [--dry-run]

Removes old MacClipper app bundles, caches, and logs while preserving clips and settings.

Options:
  --dry-run   Print what would be removed without deleting anything
  -h, --help  Show this help text
EOF
}

append_unique_clip_dir() {
  local value="$1"
  local existing

  if [[ "${#PRESERVED_CLIP_DIRS[@]}" -gt 0 ]]; then
    for existing in "${PRESERVED_CLIP_DIRS[@]}"; do
      if [[ "$existing" == "$value" ]]; then
        return
      fi
    done
  fi

  PRESERVED_CLIP_DIRS+=("$value")
}

append_unique_settings_file() {
  local value="$1"
  local existing

  if [[ "${#PRESERVED_SETTINGS_FILES[@]}" -gt 0 ]]; then
    for existing in "${PRESERVED_SETTINGS_FILES[@]}"; do
      if [[ "$existing" == "$value" ]]; then
        return
      fi
    done
  fi

  PRESERVED_SETTINGS_FILES+=("$value")
}

note() {
  printf '%s\n' "$1"
}

remove_path() {
  local path="$1"
  local label="$2"

  if [[ ! -e "$path" ]]; then
    return
  fi

  if [[ "$DRY_RUN" -eq 1 ]]; then
    REMOVED_ITEMS+=("$label -> $path (dry run)")
    return
  fi

  if rm -rf "$path"; then
    REMOVED_ITEMS+=("$label -> $path")
  else
    ERRORS+=("$label -> $path")
  fi
}

detect_preserved_clip_dirs() {
  local default_clip_dir="$HOME/Movies/MacClipper"
  append_unique_clip_dir "$default_clip_dir"

  local settings_file
  for settings_file in \
    "$HOME/Library/Application Support/MacClipper/settings.json" \
    "$HOME/Library/Application Support/MacClipper Dev/settings.json"
  do
    if [[ -f "$settings_file" ]]; then
      append_unique_settings_file "$settings_file"

      local clip_dir
      clip_dir="$(plutil -extract settings.saveDirectoryPath raw -o - "$settings_file" 2>/dev/null || true)"
      if [[ -n "$clip_dir" ]]; then
        append_unique_clip_dir "$clip_dir"
      fi
    fi
  done
}

terminate_running_apps() {
  pkill -f '/MacClipper.app/Contents/MacOS/MacClipper' >/dev/null 2>&1 || true
  pkill -f '/MacClipper Dev.app/Contents/MacOS/MacClipper' >/dev/null 2>&1 || true
  pkill -x 'MacClipper' >/dev/null 2>&1 || true
}

remove_old_app_bundles() {
  local base_dir
  local app_name

  for base_dir in \
    "/Applications" \
    "$HOME/Applications" \
    "$HOME/Desktop" \
    "$HOME/Downloads"
  do
    for app_name in \
      "MacClipper.app" \
      "MacClipper Dev.app" \
      "MacClipper Uninstaller.app"
    do
      remove_path "$base_dir/$app_name" "Old app bundle"
    done
  done
}

remove_transient_data() {
  local transient_path

  for transient_path in \
    "$HOME/Library/Caches/MacClipper" \
    "$HOME/Library/Caches/local.macclipper.app" \
    "$HOME/Library/Caches/local.macclipper.dev" \
    "$HOME/Library/Logs/MacClipper"
  do
    remove_path "$transient_path" "Transient MacClipper data"
  done
}

print_summary() {
  note ""
  note "MacClipper clean-install summary"
  note "--------------------------------"

  if [[ "${#REMOVED_ITEMS[@]}" -eq 0 ]]; then
    note "Removed: nothing found to clean up"
  else
    note "Removed:"
    printf '  - %s\n' "${REMOVED_ITEMS[@]}"
  fi

  if [[ "${#PRESERVED_CLIP_DIRS[@]}" -gt 0 ]]; then
    note "Preserved clip folders:"
    printf '  - %s\n' "${PRESERVED_CLIP_DIRS[@]}"
  fi

  if [[ "${#PRESERVED_SETTINGS_FILES[@]}" -gt 0 ]]; then
    note "Preserved settings files:"
    printf '  - %s\n' "${PRESERVED_SETTINGS_FILES[@]}"
  fi

  if [[ "${#ERRORS[@]}" -gt 0 ]]; then
    note "Errors:"
    printf '  - %s\n' "${ERRORS[@]}"
    exit 1
  fi

  if [[ "$DRY_RUN" -eq 1 ]]; then
    note ""
    note "Dry run only. Nothing was deleted."
  else
    note ""
    note "MacClipper is cleaned up. Your clips and settings were left alone."
    note "You can install the new DMG now."
  fi
}

main() {
  while [[ "$#" -gt 0 ]]; do
    case "$1" in
      --dry-run)
        DRY_RUN=1
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        note "Unknown argument: $1"
        usage
        exit 1
        ;;
    esac
    shift
  done

  note "Preparing a clean MacClipper reinstall..."
  detect_preserved_clip_dirs
  terminate_running_apps
  remove_old_app_bundles
  remove_transient_data
  print_summary
}

main "$@"