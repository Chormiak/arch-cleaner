#!/usr/bin/env bash

init_run() {
  local base="${TMPDIR:-/tmp}"
  RUN_DIR="$(mktemp -d "$base/arch-cleaner.XXXXXX")" || {
    printf 'Não foi possível criar diretório temporário de logs.\n' >&2
    return 1
  }
  chmod 700 "$RUN_DIR"
  RUN_LOG="$RUN_DIR/execution.log"
  : > "$RUN_LOG"
  chmod 600 "$RUN_LOG"
  {
    printf 'Arch Cleaner - início: %s\n' "$(date --iso-8601=seconds)"
    printf 'Usuário: %s\n' "${USER:-unknown}"
    printf 'Host: %s\n' "${HOSTNAME:-unknown}"
    printf 'Kernel: %s\n' "$(uname -r)"
    printf 'Dry-run: %s\n' "$DRY_RUN"
  } >> "$RUN_LOG"
  log_info "Logs temporários: $RUN_DIR"
}

finish_run() {
  local status="${ERROR_COUNT:-0}"
  if (( status == 0 )) && [[ "${PRESERVE_LOGS_ON_ERROR:-true}" == true ]]; then
    rm -rf -- "$RUN_DIR"
    printf '\nExecução sem falhas. Logs temporários removidos.\n'
  else
    printf '\nLogs preservados para diagnóstico: %s\n' "$RUN_DIR"
  fi
}
