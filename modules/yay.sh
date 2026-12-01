#!/usr/bin/env bash

collect_yay_plan() {
  local cache="${HOME}/.cache/yay"
  local dir name
  [[ -d "$cache" ]] || return 0

  if [[ "$YAY_REMOVE_ABANDONED_BUILDS" == true ]]; then
    while IFS= read -r -d '' dir; do
      name="${dir##*/}"
      if ! pacman -Q "$name" >/dev/null 2>&1; then
        PLAN_YAY_DIRS+=("$dir")
      fi
    done < <(find "$cache" -mindepth 1 -maxdepth 1 -type d -print0)
  fi
}

execute_yay_plan() {
  command_exists yay || return 0

  if [[ "$YAY_CLEAN_BUILD_CACHE" == true ]]; then
    # yay -Sc limpa cache de pacotes não instalados e diretórios de build não necessários.
    run_logged "Limpando cache do yay (sem usar -Scc)" yay -Sc --noconfirm || true
  fi

  local dir
  for dir in "${PLAN_YAY_DIRS[@]}"; do
    # Revalida imediatamente antes de apagar: o pacote pode ter sido instalado após a coleta.
    local name="${dir##*/}"
    if [[ "$dir" == "$HOME/.cache/yay/"* && -d "$dir" ]] && ! pacman -Q "$name" >/dev/null 2>&1; then
      log_info "Removendo diretório AUR abandonado: $dir"
      if ! safe_remove_path "$dir" >> "$RUN_LOG" 2>&1; then
        log_error "Não foi possível remover $dir"
      fi
    else
      log_warn "Ignorando diretório AUR que mudou desde a análise: $dir"
    fi
  done
}
