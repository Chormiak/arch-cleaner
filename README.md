# Arch Cleaner - Feito pelo GPT-6

Ferramenta modular em Bash para manutenção seletiva do Arch Linux.

## Recursos

- Cache do Pacman: mantém até 3 versões de pacotes instalados (`paccache -r -k 3`).
- Cache de pacotes desinstalados: remove com `paccache -ruk0`.
- Pacotes explicitamente instalados: seleção individual para desinstalação via `fzf`.
- Pacotes órfãos: seleção individual via `fzf`.
- Kernels reconhecidos: seleção de kernels diferentes do kernel em execução.
- Yay: limpeza conservadora com `yay -Sc --noconfirm` e remoção de diretórios AUR abandonados.
- Flatpak: remoção de runtimes não utilizados, cache Flatpak do usuário e seleção de dados residuais.
- Sistema: journal de 30 dias, thumbnails, core dumps e relatórios em `/var/crash`.
- Logs temporários: removidos em sucesso e preservados quando há falha.
- `--dry-run`: coleta e mostra o plano sem executar remoções.

## Dependências

Obrigatórias:
- Bash 4.3+
- `pacman`
- `fzf`
- `pacman-contrib` (fornece `paccache`)
- `sudo` (quando não executado como root)
- `find`, `realpath`

Opcionais:
- `yay`
- `flatpak`
- `systemd` / `journalctl`

Instalação das dependências principais:

```bash
sudo pacman -S --needed fzf pacman-contrib
```

## Execução

Na pasta do projeto:

```bash
chmod +x arch-cleaner.sh
./arch-cleaner.sh --dry-run
./arch-cleaner.sh
```

Execute como usuário normal. O script solicita `sudo` apenas para operações administrativas.

## Interface

A primeira lista permite selecionar aplicativos/pacotes ainda instalados (por exemplo, um pacote AUR como `yay-bug`) para desinstalação com `pacman -Rns`. Componentes essenciais e os nomes de kernels reconhecidos são excluídos dessa lista; kernels são tratados separadamente.

Em listas interativas:
- `↑` / `↓`: navegar
- `Space`: marcar/desmarcar
- `A`: selecionar todos
- `N`: desmarcar todos
- `Enter`: concluir a seleção
- `Esc`: cancelar a seleção daquela categoria

Depois das categorias, o script apresenta um resumo e solicita uma confirmação geral.

## Segurança e limitações

- Não usa `pacman -Scc`.
- Não limpa caches de desenvolvimento (npm, pnpm, PDM, pyenv, Cargo, Go, Docker/Podman).
- Não remove o kernel atualmente em execução.
- Não apaga diretórios inteiros de dados Flatpak de aplicativos instalados.
- A identificação de kernels é intencionalmente limitada aos nomes comuns: `linux`, `linux-lts`, `linux-zen`, `linux-hardened`, `linux-rt` e `linux-rt-lts`.
- Os diretórios de dados Flatpak residuais são apresentados para seleção antes da exclusão.
- O cache Flatpak tratado automaticamente é apenas `~/.cache/flatpak`.
- Relatórios de falha tratados automaticamente são arquivos sob `/var/crash`; o script não varre `/var/lib` genericamente.
- `pacman -Dk` verifica consistência das dependências registradas, não a integridade de todos os arquivos instalados.

## Importante

Este projeto deve ser testado primeiro com `--dry-run`. Revise a lista de kernels e dados residuais Flatpak antes de executar a limpeza real. O código é fornecido como ponto de partida e deve ser validado no seu sistema e nas versões instaladas dos utilitários.
