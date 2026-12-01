#!/usr/bin/env bash

DRY_RUN=false
ERROR_COUNT=0
WARN_COUNT=0
RUN_DIR=""
RUN_LOG=""
declare -a PLAN_PACKAGES=()
declare -a PLAN_ORPHANS=()
declare -a PLAN_KERNELS=()
declare -a PLAN_FLATPAK_DATA=()
declare -a PLAN_CRASH_FILES=()
declare -a PLAN_CORE_FILES=()
declare -a PLAN_YAY_DIRS=()
declare -a PLAN_ACTIONS=()

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

log_info() {
  printf '[INFO] %s\n' "$*"
  [[ -n "${RUN_LOG:-}" ]] && printf '[INFO] %s\n' "$*" >> "$RUN_LOG"
}

log_warn() {
  WARN_COUNT=$((WARN_COUNT + 1))
  printf '[AVISO] %s\n' "$*"
  [[ -n "${RUN_LOG:-}" ]] && printf '[AVISO] %s\n' "$*" >> "$RUN_LOG"
}

log_error() {
  ERROR_COUNT=$((ERROR_COUNT + 1))
  printf '[ERRO] %s\n' "$*" >&2
  [[ -n "${RUN_LOG:-}" ]] && printf '[ERRO] %s\n' "$*" >> "$RUN_LOG"
}

run_logged() {
  local label="$1"
  shift

  log_info "$label"

  {
    printf '\n$'
    printf ' %q' "$@"
    printf '\n'
  } >> "$RUN_LOG"

  if (
  set -o pipefail
  "$@" 2>&1 | tee -a "$RUN_LOG"
  ); then
    return 0
  else
    local status=$?
    log_error "$label falhou (código $status). Consulte: $RUN_LOG"
    return "$status"
  fi
}

run_root_logged() {
  local label="$1"
  shift
  if (( EUID == 0 )); then
    run_logged "$label" "$@"
  else
    if ! command_exists sudo; then
      log_error "sudo não está disponível para: $label"
      return 127
    fi
    run_logged "$label" sudo -- "$@"
  fi
}

safe_remove_path() {
  # Remove apenas caminhos explícitos aprovados pelo chamador; não aceita / nem HOME.
  local path="$1"
  local canonical
  [[ -e "$path" || -L "$path" ]] || return 0
  canonical="$(realpath -m -- "$path")" || return 1
  case "$canonical" in
    /|/home|/root|"$HOME"|"$HOME/"|/var|/usr|/etc)
      log_error "Recusando caminho perigoso: $canonical"
      return 1
    ;;
  esac
  rm -rf -- "$path"
}

print_banner() {
  printf '\n'
  printf '  ____              _                     ____ _                         \n'
  printf ' / __ \\____ _____  / /_      ______ _____/ / /(_)___  ____ ___  ___      \n'
  printf '/ / / / __ `/ __ \\/ __/_____/ ___/ // / / / / / __ \\/ __ `__ \\/ _ \\ \n'
  printf '/ /_/ / /_/ / /_/ / /_     / /  / // / / / / / / / / / / / / /  __/      \n'
  printf '\\____/\\__,_/ .___/\\__/    /_/   \\__,_/_/_/_/_/_/ /_/_/ /_/ /_/\\___/ \n'
  printf '           /_/                         Arch Linux maintenance tool\n\n'
  if [[ "$DRY_RUN" == true ]]; then
    printf '  MODO DRY-RUN: nenhuma alteração será aplicada.\n\n'
  fi
}
