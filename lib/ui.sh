#!/usr/bin/env bash

declare -a SELECTED_ITEMS=()

ui_select() {
  # Uso: ui_select "Título" array_name
  local title="$1"
  local array_name="$2"
  local -n source_array="$array_name"
  local -a choices=()

  SELECTED_ITEMS=()

  ((${#source_array[@]})) || return 0

  if ! command_exists fzf; then
    log_error "fzf não está instalado."
    return 1
  fi

  mapfile -t choices < <(
  printf '%s\n' "${source_array[@]}" |
    fzf --multi \
    --height=80% \
    --layout=reverse \
    --border \
    --prompt='Selecionar > ' \
    --header="$title | ↑↓ navegar · espaço marcar · A todos · N nenhum · Enter confirmar · Esc cancelar" \
    --bind='space:toggle' \
    --bind='a:select-all' \
    --bind='n:deselect-all' \
    --bind='enter:accept-non-empty'
  ) || true

  SELECTED_ITEMS=("${choices[@]}")
}

ui_review_items() {
  local title="$1"
  shift

  local -a items=("$@")

  printf '\n%s\n' "$title"

  if ((${#items[@]} == 0)); then
    printf '  (nenhum)\n'
  else
    printf '  - %s\n' "${items[@]}"
  fi
}

confirm_final_plan() {
  local answer

  printf '\n'
  read -r -p 'Aplicar as operações listadas acima? [s/N] ' answer

  [[ "${answer,,}" == "s" || "${answer,,}" == "sim" ]]
}

show_final_plan() {
  printf '\n================ PLANO DE LIMPEZA ================\n'

  ui_review_items \
    "Pacotes instalados selecionados para desinstalação:" \
    "${PLAN_PACKAGES[@]}"

  ui_review_items \
    "Pacotes órfãos selecionados:" \
    "${PLAN_ORPHANS[@]}"

  ui_review_items \
    "Kernels selecionados:" \
    "${PLAN_KERNELS[@]}"

  ui_review_items \
    "Diretórios AUR abandonados:" \
    "${PLAN_YAY_DIRS[@]}"

  ui_review_items \
    "Dados residuais Flatpak selecionados:" \
    "${PLAN_FLATPAK_DATA[@]}"

  ui_review_items \
    "Core dumps selecionados:" \
    "${PLAN_CORE_FILES[@]}"

  ui_review_items \
    "Relatórios de falhas selecionados:" \
    "${PLAN_CRASH_FILES[@]}"

  printf '\nOperações automáticas configuradas:\n'

  [[ "$PACMAN_CACHE_VERSIONS" -gt 0 ]] &&
    printf '  - Cache Pacman: manter %s versões por pacote instalado.\n' "$PACMAN_CACHE_VERSIONS"

  [[ "$PACMAN_REMOVE_UNINSTALLED_CACHE" == true ]] &&
    printf '  - Cache Pacman de pacotes desinstalados.\n'

  [[ "$YAY_CLEAN_BUILD_CACHE" == true ]] &&
    printf '  - Cache de compilação/pacotes do yay (yay -Sc).\n'

  [[ "$FLATPAK_REMOVE_UNUSED_RUNTIMES" == true ]] &&
    printf '  - Runtimes Flatpak não utilizados (escopos system e user).\n'

  [[ "$FLATPAK_CLEAN_USER_CACHE" == true ]] &&
    printf '  - Cache Flatpak do usuário (~/.cache/flatpak).\n'

  [[ "$CLEAN_THUMBNAILS" == true ]] &&
    printf '  - Miniaturas em cache.\n'

  printf '  - Journal: manter %s.\n' "$JOURNAL_MAX_AGE"
  printf '==================================================\n'
}

print_summary() {
  printf '\n================ RESUMO FINAL ====================\n'
  printf 'Erros: %s\n' "$ERROR_COUNT"
  printf 'Avisos: %s\n' "$WARN_COUNT"

  if (( ERROR_COUNT == 0 )); then
    printf 'Resultado: concluído sem falhas registradas.\n'
  else
    printf 'Resultado: concluído com falhas. Consulte os logs preservados.\n'
  fi

  printf 'Log: %s\n' "$RUN_LOG"
  printf '==================================================\n'
}
