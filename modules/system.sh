#!/usr/bin/env bash

collect_system_plan() {
  local path
  if [[ "$CLEAN_CORE_DUMPS" == true ]]; then
    for path in /var/lib/systemd/coredump "$HOME/.local/state/coredump"; do
      [[ -d "$path" ]] || continue
      while IFS= read -r -d '' file; do PLAN_CORE_FILES+=("$file"); done \
        < <(find "$path" -type f -print0)
    done
    if ((${#PLAN_CORE_FILES[@]})); then
      ui_select "Core dumps encontrados: selecione os que deseja remover" PLAN_CORE_FILES
      PLAN_CORE_FILES=("${SELECTED_ITEMS[@]}")
    fi
  fi

  if [[ "$CLEAN_CRASH_REPORTS" == true ]]; then
    for path in /var/crash /var/lib/ apport; do
      [[ -d "$path" ]] || continue
      # Não varre /var/lib inteiro: somente diretórios conhecidos de relatórios.
      case "$path" in
        /var/crash)
          while IFS= read -r -d '' file; do PLAN_CRASH_FILES+=("$file"); done \
            < <(find "$path" -maxdepth 2 -type f -print0)
          ;;
      esac
    done
    if ((${#PLAN_CRASH_FILES[@]})); then
      ui_select "Relatórios de falhas em /var/crash" PLAN_CRASH_FILES
      PLAN_CRASH_FILES=("${SELECTED_ITEMS[@]}")
    fi
  fi
}

execute_system_plan() {
  if [[ "$CLEAN_THUMBNAILS" == true ]]; then
    local thumb="$HOME/.cache/thumbnails"
    if [[ -d "$thumb" ]]; then
      log_info "Limpando miniaturas em cache."
      if ! find "$thumb" -mindepth 1 -delete; then
        log_error "Falha ao limpar miniaturas."
      fi
    fi
  fi

  if [[ -n "$JOURNAL_MAX_AGE" ]]; then
    run_root_logged "Mantendo journal dos últimos $JOURNAL_MAX_AGE" \
      journalctl --vacuum-time="$JOURNAL_MAX_AGE" || true
  fi

  local file
  for file in "${PLAN_CORE_FILES[@]}" "${PLAN_CRASH_FILES[@]}"; do
    [[ -f "$file" ]] || continue
    case "$file" in
      /var/lib/systemd/coredump/*|/var/crash/*|"$HOME"/.local/state/coredump/*)
        if [[ "$file" == "$HOME/"* ]]; then
          if ! rm -f -- "$file"; then log_error "Falha ao remover $file"; fi
        else
          if ! run_root_logged "Removendo arquivo de diagnóstico $file" rm -f -- "$file"; then true; fi
        fi
        ;;
      *)
        log_warn "Caminho fora das áreas autorizadas; ignorado: $file"
        ;;
    esac
  done
}
