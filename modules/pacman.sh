#!/usr/bin/env bash

collect_pacman_plan() {
  local -a installed=() selectable=() orphans=() kernels=()
  local pkg
  log_info "Analisando Pacman..."

  # Lista pacotes explicitamente instalados; protege componentes essenciais e
  # deixa kernels para a seleção específica abaixo.
  local -A protected=()
  local protected_pkg
  for protected_pkg in base filesystem glibc bash coreutils pacman systemd sudo     linux linux-lts linux-zen linux-hardened linux-rt linux-rt-lts; do
    protected["$protected_pkg"]=1
  done

  while IFS= read -r pkg; do
    [[ -n "$pkg" ]] || continue
    [[ -n "${protected[$pkg]+x}" ]] && continue
    selectable+=("$pkg")
  done < <(pacman -Qqe 2>/dev/null || true)

  if ((${#selectable[@]})); then
    ui_select "Pacotes explicitamente instalados: selecione os que deseja desinstalar" selectable
    PLAN_PACKAGES+=("${SELECTED_ITEMS[@]}")
  fi

  if [[ "$PACMAN_SELECT_ORPHANS" == true ]]; then
    mapfile -t orphans < <(pacman -Qdtq 2>/dev/null || true)
    if ((${#orphans[@]})); then
      ui_select "Pacotes órfãos: selecione os que deseja remover" orphans
      PLAN_ORPHANS+=("${SELECTED_ITEMS[@]}")
    fi
  fi

  if [[ "$PACMAN_SELECT_OLD_KERNELS" == true ]]; then
    local current
    current="$(uname -r)"
    local current_pkg=""
    case "$current" in
      *-rt-lts) current_pkg="linux-rt-lts" ;;
      *-lts) current_pkg="linux-lts" ;;
      *-zen) current_pkg="linux-zen" ;;
      *-hardened) current_pkg="linux-hardened" ;;
      *-rt) current_pkg="linux-rt" ;;
      *) current_pkg="linux" ;;
    esac

    local pkg
    while IFS= read -r pkg; do
      [[ -n "$pkg" ]] || continue
      [[ "$pkg" == "$current_pkg" ]] && continue
      kernels+=("$pkg")
    done < <(pacman -Qq | grep -E '^(linux|linux-lts|linux-zen|linux-hardened|linux-rt|linux-rt-lts)$' || true)

    if ((${#kernels[@]})); then
      ui_select "Kernels instalados diferentes do kernel em execução ($current_pkg)" kernels
      PLAN_KERNELS+=("${SELECTED_ITEMS[@]}")
    fi
  fi
}

execute_pacman_plan() {
  if ((${#PLAN_PACKAGES[@]})); then
    run_root_logged "Desinstalando pacotes explicitamente selecionados"       pacman -Rns -- "${PLAN_PACKAGES[@]}" || true
  fi

  if command_exists paccache; then
    run_root_logged "Mantendo até $PACMAN_CACHE_VERSIONS versões do cache de pacotes instalados" \
      paccache -r -k "$PACMAN_CACHE_VERSIONS" || true
    if [[ "$PACMAN_REMOVE_UNINSTALLED_CACHE" == true ]]; then
      run_root_logged "Removendo cache de pacotes desinstalados" paccache -ruk0 || true
    fi
  else
    log_error "paccache não encontrado. Instale pacman-contrib."
  fi

  if ((${#PLAN_ORPHANS[@]})); then
    run_root_logged "Removendo pacotes órfãos selecionados" pacman -Rns -- "${PLAN_ORPHANS[@]}" || true
  fi
  if ((${#PLAN_KERNELS[@]})); then
    run_root_logged "Removendo kernels selecionados" pacman -Rns -- "${PLAN_KERNELS[@]}" || true
  fi
}
