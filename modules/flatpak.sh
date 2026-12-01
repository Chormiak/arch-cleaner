#!/usr/bin/env bash

collect_flatpak_plan() {
  command_exists flatpak || return 0
  [[ "$FLATPAK_SELECT_RESIDUAL_DATA" == true ]] || return 0

  local appdir appid
  local -A installed=()
  while IFS= read -r appid; do
    [[ -n "$appid" ]] && installed["$appid"]=1
  done < <(
    {
      flatpak list --system --app --columns=application 2>/dev/null || true
      flatpak list --user --app --columns=application 2>/dev/null || true
    } | sort -u
  )

  local data_root="$HOME/.var/app"
  [[ -d "$data_root" ]] || return 0
  while IFS= read -r -d '' appdir; do
    appid="${appdir##*/}"
    if [[ -z "${installed[$appid]+x}" ]]; then
      PLAN_FLATPAK_DATA+=("$appdir")
    fi
  done < <(find "$data_root" -mindepth 1 -maxdepth 1 -type d -print0)

  if ((${#PLAN_FLATPAK_DATA[@]})); then
    ui_select "Dados residuais de aplicativos Flatpak desinstalados" PLAN_FLATPAK_DATA
    PLAN_FLATPAK_DATA=("${SELECTED_ITEMS[@]}")
  fi
}

execute_flatpak_plan() {
  command_exists flatpak || return 0

  if [[ "$FLATPAK_REMOVE_UNUSED_RUNTIMES" == true ]]; then
    run_root_logged "Removendo runtimes Flatpak de sistema não utilizados" flatpak uninstall --system --unused --assumeyes || true
    run_logged "Removendo runtimes Flatpak de usuário não utilizados" flatpak uninstall --user --unused --assumeyes || true
  fi

  if [[ "$FLATPAK_CLEAN_USER_CACHE" == true ]]; then
    local cache="$HOME/.cache/flatpak"
    if [[ -d "$cache" ]]; then
      log_info "Limpando cache Flatpak do usuário: $cache"
      if ! safe_remove_path "$cache"; then
        log_error "Falha ao limpar cache Flatpak do usuário."
      fi
    fi
  fi

  local path appid
  for path in "${PLAN_FLATPAK_DATA[@]}"; do
    appid="${path##*/}"
    if [[ "$path" == "$HOME/.var/app/"* && -d "$path" ]]; then
      # Revalida que o aplicativo continua desinstalado nos escopos user e system.
      if flatpak info --system "$appid" >/dev/null 2>&1 || flatpak info --user "$appid" >/dev/null 2>&1; then
        log_warn "Preservando dados: $appid voltou a estar instalado."
      else
        log_info "Removendo dados residuais Flatpak: $path"
        if ! safe_remove_path "$path"; then
          log_error "Falha ao remover dados residuais: $path"
        fi
      fi
    fi
  done
}
