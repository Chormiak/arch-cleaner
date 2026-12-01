#!/usr/bin/env bash

preflight_checks() {
  local missing=0
  local required=(pacman fzf paccache find realpath)
  local cmd

  log_info "Verificando dependências..."
  for cmd in "${required[@]}"; do
    if ! command_exists "$cmd"; then
      log_error "Dependência ausente: $cmd"
      missing=1
    fi
  done

  if command_exists yay; then
    log_info "yay encontrado."
  else
    log_warn "yay não encontrado; operações AUR serão ignoradas."
  fi

  if command_exists flatpak; then
    log_info "Flatpak encontrado."
  else
    log_warn "Flatpak não encontrado; operações Flatpak serão ignoradas."
  fi

  if ! command_exists sudo && (( EUID != 0 )); then
    log_error "sudo não encontrado; execute como usuário normal com sudo instalado."
    missing=1
  fi

  if (( missing != 0 )); then
    return 1
  fi

  log_info "Kernel em execução: $(uname -r)"
  return 0
}

run_integrity_checks() {
  log_info "Verificando consistência das dependências do Pacman (pacman -Dk)..."
  if ! run_root_logged "Verificação do banco de dados do Pacman" pacman -Dk; then
    log_warn "A verificação de dependências reportou problemas."
  fi
}
