#!/usr/bin/env bash
# ==============================================================================
# Pipe's Dotfiles — Instalador de Programas para Ubuntu
# Perfil: Fullstack Developer + AI Engineer + DevOps
# ==============================================================================

set -euo pipefail

# Colores para salida
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

log() { echo -e "${BLUE}[install-programs]${NC} $*"; }
info() { echo -e "${GREEN}[✓]${NC} $*"; }
warn() { echo -e "${YELLOW}[⚠]${NC} $*" >&2; }
error() { echo -e "${RED}[✗]${NC} $*" >&2; }
header() { echo -e "\n${CYAN}════════════════════════════════════════════════════════════${NC}"; echo -e "${BOLD}${CYAN}$*${NC}"; echo -e "${CYAN}════════════════════════════════════════════════════════════${NC}\n"; }

is_installed() {
    command -v "$1" >/dev/null 2>&1
}

is_deb_installed() {
    local status
    status=$(dpkg-query -W -f='${Status}' "$1" 2>/dev/null || true)
    [[ "$status" == "install ok installed" ]]
}

# ==============================================================================
# Verificación de Ubuntu
# ==============================================================================
verify_ubuntu() {
    if [[ ! -f /etc/os-release ]]; then
        error "No se pudo detectar /etc/os-release. Este script está diseñado exclusivamente para Ubuntu."
        exit 1
    fi

    # shellcheck source=/dev/null
    source /etc/os-release

    if [[ "${ID:-}" != "ubuntu" && ! "${ID_LIKE:-}" =~ ubuntu ]]; then
        warn "Advertencia: Tu distribución reporta '${NAME:-Desconocida}', no Ubuntu."
        warn "El instalador continuará usando el gestor APT de Ubuntu/Debian."
    else
        info "Sistema verificado: ${PRETTY_NAME:-Ubuntu}"
    fi
}

# ==============================================================================
# Instalación de paquetes APT
# ==============================================================================
install_apt_packages() {
    local category="$1"
    shift
    local packages=("$@")

    log "Verificando paquetes para: ${BOLD}$category${NC}..."
    local to_install=()
    for pkg in "${packages[@]}"; do
        if is_deb_installed "$pkg"; then
            info "  $pkg ya está instalado, omitiendo..."
        else
            to_install+=("$pkg")
        fi
    done

    if [[ ${#to_install[@]} -gt 0 ]]; then
        log "Instalando ${#to_install[@]} paquetes de $category vía APT..."
        if ! sudo env DEBIAN_FRONTEND=noninteractive apt install -y "${to_install[@]}"; then
            warn "Instalación en lote falló; intentando individualmente..."
            for pkg in "${to_install[@]}"; do
                if ! is_deb_installed "$pkg"; then
                    sudo env DEBIAN_FRONTEND=noninteractive apt install -y "$pkg" 2>/dev/null || warn "No se pudo instalar $pkg (paquete opcional u omitido)."
                fi
            done
        fi
        info "Paquetes de $category procesados."
    else
        info "Todos los paquetes de $category ya están presentes."
    fi
}

# ==============================================================================
# Instaladores especializados (Fullstack / AI / DevOps / Productividad)
# ==============================================================================

# Starship Prompt
install_starship() {
    if is_installed starship; then
        info "Starship prompt ya está instalado."
        return 0
    fi
    log "Instalando Starship prompt..."
    curl -sS https://starship.rs/install.sh | sh -s -- -y || warn "Fallo al instalar Starship"
}

# Zed Editor (Editor ultra-rápido en Rust)
install_zed() {
    if is_installed zed; then
        info "Zed Editor ya está instalado."
        return 0
    fi
    log "Instalando Zed Editor vía script oficial..."
    curl -f https://zed.dev/install.sh | sh 2>/dev/null || warn "Fallo al instalar Zed Editor"
}

# Lazygit (Git TUI)
install_lazygit() {
    if is_installed lazygit; then
        info "lazygit ya está instalado."
        return 0
    fi
    log "Instalando lazygit desde GitHub releases..."
    local arch
    arch=$(uname -m)
    case "$arch" in
        x86_64) arch="x86_64" ;;
        aarch64|arm64) arch="arm64" ;;
        *) arch="" ;;
    esac

    if [[ -n "$arch" ]]; then
        local version
        version=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" 2>/dev/null | grep -Po '"tag_name": "v\K[^"]*' || true)
        if [[ -n "$version" ]]; then
            curl -sLo /tmp/lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${version}_Linux_${arch}.tar.gz" 2>/dev/null || true
            if [[ -f /tmp/lazygit.tar.gz ]]; then
                tar -xf /tmp/lazygit.tar.gz -C /tmp lazygit 2>/dev/null || true
                if [[ -f /tmp/lazygit ]]; then
                    sudo install /tmp/lazygit /usr/local/bin/ 2>/dev/null || {
                        mkdir -p "$HOME/.local/bin"
                        cp /tmp/lazygit "$HOME/.local/bin/"
                    }
                    rm -f /tmp/lazygit /tmp/lazygit.tar.gz
                    info "lazygit instalado correctamente."
                fi
            fi
        fi
    fi
}

# Lazydocker (Docker TUI)
install_lazydocker() {
    if is_installed lazydocker; then
        info "lazydocker ya está instalado."
        return 0
    fi
    log "Instalando lazydocker desde GitHub releases..."
    curl https://raw.githubusercontent.com/jesseduffield/lazydocker/master/scripts/install_update_linux.sh | bash 2>/dev/null || warn "No se pudo instalar lazydocker"
}

# kubectl (Kubernetes CLI)
install_kubectl() {
    if is_installed kubectl; then
        info "kubectl ya está instalado."
        return 0
    fi
    if is_installed snap; then
        log "Instalando kubectl vía Snap..."
        sudo snap install kubectl --classic 2>/dev/null || warn "No se pudo instalar kubectl vía Snap."
    fi
}

# helm (Kubernetes Package Manager)
install_helm() {
    if is_installed helm; then
        info "helm ya está instalado."
        return 0
    fi
    if is_installed snap; then
        log "Instalando helm vía Snap..."
        sudo snap install helm --classic 2>/dev/null || warn "No se pudo instalar helm vía Snap."
    fi
}

# k9s (Kubernetes TUI)
install_k9s() {
    if is_installed k9s; then
        info "k9s ya está instalado."
        return 0
    fi
    log "Instalando k9s (Kubernetes TUI)..."
    if is_installed snap; then
        sudo snap install k9s --devmode 2>/dev/null || true
    fi
    if ! is_installed k9s; then
        local k9s_arch
        k9s_arch=$(uname -m)
        case "$k9s_arch" in
            x86_64) k9s_arch="amd64" ;;
            aarch64|arm64) k9s_arch="arm64" ;;
            *) k9s_arch="" ;;
        esac
        if [[ -n "$k9s_arch" ]]; then
            local k9s_ver
            k9s_ver=$(curl -s "https://api.github.com/repos/derailed/k9s/releases/latest" 2>/dev/null | grep -Po '"tag_name": "v\K[^"]*' || true)
            if [[ -n "$k9s_ver" ]]; then
                curl -sLo /tmp/k9s.tar.gz "https://github.com/derailed/k9s/releases/latest/download/k9s_Linux_${k9s_arch}.tar.gz" 2>/dev/null || true
                if [[ -f /tmp/k9s.tar.gz ]]; then
                    tar -xf /tmp/k9s.tar.gz -C /tmp k9s 2>/dev/null || true
                    if [[ -f /tmp/k9s ]]; then
                        sudo install /tmp/k9s /usr/local/bin/ 2>/dev/null || {
                            mkdir -p "$HOME/.local/bin"
                            cp /tmp/k9s "$HOME/.local/bin/"
                        }
                        rm -f /tmp/k9s /tmp/k9s.tar.gz
                        info "k9s instalado correctamente."
                    fi
                fi
            fi
        fi
    fi
}

# uv (Astral - Python package & project manager para IA y desarrollo)
install_uv() {
    if is_installed uv; then
        info "uv ya está instalado."
        return 0
    fi
    log "Instalando uv (gestor ultra-rápido de Python para IA y backend)..."
    curl -LsSf https://astral.sh/uv/install.sh | sh 2>/dev/null || warn "Fallo al instalar uv"
}

# Ollama (Ejecución local de LLMs)
install_ollama() {
    if is_installed ollama; then
        info "ollama ya está instalado."
        return 0
    fi
    log "Instalando Ollama (ejecución local de modelos de IA)..."
    curl -fsSL https://ollama.com/install.sh | sh 2>/dev/null || warn "Fallo al instalar Ollama"
}

# Bun (Runtime JS/TS de alto rendimiento)
install_bun() {
    if is_installed bun; then
        info "bun ya está instalado."
        return 0
    fi
    log "Instalando Bun (Runtime JavaScript / TypeScript)..."
    curl -fsSL https://bun.sh/install | bash 2>/dev/null || warn "Fallo al instalar Bun"
}

# PNPM
install_pnpm() {
    if is_installed pnpm; then
        info "pnpm ya está instalado."
        return 0
    fi
    if is_installed npm; then
        log "Instalando pnpm globalmente..."
        sudo npm install -g pnpm 2>/dev/null || npm install -g pnpm 2>/dev/null || true
    fi
}

# Joplin (Notas Markdown vía Snap)
install_joplin() {
    if is_installed joplin-desktop || is_installed joplin; then
        info "Joplin ya está instalado."
        return 0
    fi
    if is_installed snap; then
        log "Instalando Joplin Desktop vía Snap..."
        sudo snap install joplin-desktop 2>/dev/null || warn "Fallo al instalar Joplin vía Snap"
    fi
}

# JDownloader 2 (Gestor de descargas vía Snap)
install_jdownloader() {
    if is_installed jdownloader || is_installed jdownloader2; then
        info "JDownloader 2 ya está instalado."
        return 0
    fi
    if is_installed snap; then
        log "Instalando JDownloader 2 vía Snap..."
        sudo snap install jdownloader2 2>/dev/null || warn "Fallo al instalar JDownloader 2 vía Snap"
    fi
}

# Antigravity (CLI / IDE)
install_antigravity() {
    if is_installed antigravity || is_installed agy; then
        info "Antigravity ya está instalado."
        return 0
    fi
    info "Antigravity se instala desde su sitio oficial: https://antigravity.google"
}

# Kiro (Entorno / terminal con IA)
install_kiro() {
    if is_installed kiro; then
        info "Kiro ya está instalado."
        return 0
    fi
    info "Kiro se instala desde su sitio oficial (.deb o AppImage): https://kiro.dev"
}

# Temas Catppuccin Mocha para bat/delta y btop
install_catppuccin_themes() {
    # bat / delta
    local bat_themes_dir="$HOME/.config/bat/themes"
    local bat_theme_file="$bat_themes_dir/Catppuccin Mocha.tmTheme"
    if [ ! -f "$bat_theme_file" ]; then
        log "Descargando tema Catppuccin Mocha para bat/delta..."
        mkdir -p "$bat_themes_dir"
        if curl -fsSL "https://github.com/catppuccin/bat/raw/main/themes/Catppuccin%20Mocha.tmTheme" -o "$bat_theme_file" 2>/dev/null; then
            if is_installed bat; then
                bat cache --build >/dev/null 2>&1 || true
            elif is_installed batcat; then
                batcat cache --build >/dev/null 2>&1 || true
            fi
            info "Tema Catppuccin Mocha instalado para bat/delta."
        else
            warn "No se pudo descargar el tema Catppuccin Mocha para bat."
        fi
    else
        info "Tema Catppuccin Mocha para bat ya existe."
    fi

    # btop
    local btop_themes_dir="$HOME/.config/btop/themes"
    local btop_theme_file="$btop_themes_dir/catppuccin_mocha.theme"
    if [ ! -f "$btop_theme_file" ]; then
        log "Descargando tema Catppuccin Mocha para btop..."
        mkdir -p "$btop_themes_dir"
        if curl -fsSL "https://github.com/catppuccin/btop/raw/main/themes/catppuccin_mocha.theme" -o "$btop_theme_file" 2>/dev/null; then
            info "Tema Catppuccin Mocha instalado para btop."
        else
            warn "No se pudo descargar el tema Catppuccin Mocha para btop."
        fi
    else
        info "Tema Catppuccin Mocha para btop ya existe."
    fi
}

# Nerd Font (MesloLGS Nerd Font Mono para Kitty, Starship y lsd)
install_nerd_font() {
    local fonts_dir="$HOME/.local/share/fonts/MesloLGSNF"
    if [ -d "$fonts_dir" ] && [ -n "$(ls -A "$fonts_dir" 2>/dev/null)" ]; then
        info "MesloLGS Nerd Font ya está instalada."
        return 0
    fi
    log "Instalando MesloLGS Nerd Font..."
    mkdir -p "$fonts_dir"
    local base_url="https://github.com/romkatv/powerlevel10k-media/raw/master"
    local fonts=(
        "MesloLGS%20NF%20Regular.ttf"
        "MesloLGS%20NF%20Bold.ttf"
        "MesloLGS%20NF%20Italic.ttf"
        "MesloLGS%20NF%20Bold%20Italic.ttf"
    )
    for f in "${fonts[@]}"; do
        local out="${f//%20/ }"
        curl -fsSL "$base_url/$f" -o "$fonts_dir/$out" 2>/dev/null || warn "No se pudo descargar $out"
    done
    command -v fc-cache >/dev/null 2>&1 && fc-cache -f "$fonts_dir" 2>/dev/null || true
    info "MesloLGS Nerd Font instalada en $fonts_dir"
}

# Lunacy (Snap)
install_lunacy() {
    if is_installed lunacy; then
        info "lunacy ya está instalado."
        return 0
    fi
    if is_installed snap; then
        log "Instalando Lunacy vía Snap..."
        sudo snap install lunacy 2>/dev/null || warn "No se pudo instalar Lunacy vía Snap (opcional)."
    fi
}

# Configurar grupo Docker
configure_docker_permissions() {
    if is_installed docker && getent group docker >/dev/null 2>&1; then
        if ! groups "$USER" 2>/dev/null | grep -qw docker; then
            log "Configurando permisos de Docker para $USER..."
            sudo usermod -aG docker "$USER" 2>/dev/null || true
            info "Usuario $USER agregado al grupo docker (requiere cerrar y volver a abrir sesión)."
        fi
    fi
}

# Enlaces de compatibilidad para Ubuntu
setup_ubuntu_symlinks() {
    mkdir -p "$HOME/.local/bin"
    if is_installed batcat && ! is_installed bat; then
        ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
        info "Enlace creado: ~/.local/bin/bat -> $(command -v batcat)"
    fi
    if is_installed fdfind && ! is_installed fd; then
        ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
        info "Enlace creado: ~/.local/bin/fd -> $(command -v fdfind)"
    fi
}

# ==============================================================================
# Función principal
# ==============================================================================
main() {
    local auto_yes=false
    for arg in "$@"; do
        case "$arg" in
            -y|--yes) auto_yes=true ;;
        esac
    done

    header "🚀 Pipe's Dotfiles — Instalador de Programas (Ubuntu)"

    verify_ubuntu

    echo -e "${CYAN}Este script configurará las herramientas completas para:${NC}"
    echo -e "  • ${BOLD}Base CLI & Terminal:${NC} Zsh, Neovim, Starship, Kitty, Fzf, Zoxide, Bat, Fd, Lsd, Lazygit..."
    echo -e "  • ${BOLD}Fullstack Developer:${NC} Node.js, PNPM, Bun, Go, Rust, PostgreSQL, Redis, SQLite, HTTPie, Zed Editor..."
    echo -e "  • ${BOLD}AI Engineer:${NC} Python3, Pipx, uv (Astral), Ollama (Local LLMs), nvtop (GPU), Antigravity, Kiro..."
    echo -e "  • ${BOLD}DevOps & Cloud:${NC} Docker, Docker Compose v2, Lazydocker, Kubectl, k9s, Helm, Kubectx/Kubens..."
    echo -e "  • ${BOLD}Multimedia & Periféricos:${NC} qBittorrent, OBS Studio, Joplin, JDownloader 2, Piper + Solaar (Logitech), GSmartControl (Discos), FFmpeg, VLC, yt-dlp, EasyEffects, Cava, Feh, Kate, Lunacy..."
    echo ""

    if [[ "$auto_yes" != true ]]; then
        read -rp "$(echo -e "${YELLOW}?${NC} ¿Deseas iniciar la instalación en Ubuntu? [S/n]: ")" answer
        answer="${answer:-s}"
        if [[ ! "$answer" =~ ^[Ss]$ ]]; then
            info "Instalación cancelada."
            exit 0
        fi
    fi

    # Actualizar repositorios APT
    log "Actualizando lista de paquetes APT..."
    sudo apt update

    # Determinar docker compose
    local docker_compose_pkg="docker-compose"
    if apt-cache show docker-compose-v2 &>/dev/null 2>&1; then
        docker_compose_pkg="docker-compose-v2"
    fi

    # Determinar tldr / tealdeer
    local tldr_pkg="tldr"
    if apt-cache show tealdeer &>/dev/null 2>&1; then
        tldr_pkg="tealdeer"
    fi

    # 1. Base CLI & Sistema
    install_apt_packages "Base CLI y Terminal" \
        btop bat fd-find fzf git htop jq lsd neovim ripgrep "$tldr_pkg" tree zoxide \
        zsh zsh-autosuggestions zsh-syntax-highlighting curl wget git-delta fastfetch \
        wl-clipboard build-essential kitty zathura easyeffects cava

    # 2. Fullstack Development
    install_apt_packages "Fullstack Stack" \
        nodejs npm golang-go rustc cargo postgresql-client redis-tools sqlite3 \
        httpie lsof iproute2

    # 3. DevOps & Cloud
    install_apt_packages "DevOps Suite" \
        docker.io "$docker_compose_pkg" kubectx gh

    # 4. AI Engineering, Python & GPU
    install_apt_packages "AI Engineering, Python & GPU" \
        python3 python3-pip python3-venv pipx nvtop

    # 5. Utilidades, Periféricos y Salud de Discos
    install_apt_packages "Utilidades, Periféricos y Discos" \
        piper ratbagd solaar gsmartcontrol smartmontools qbittorrent

    # 6. Multimedia y GUI
    install_apt_packages "Multimedia y GUI" \
        obs-studio ffmpeg vlc yt-dlp feh kate

    # Instaladores especializados y TUIs
    header "Instalando Herramientas Especializadas y TUIs"
    setup_ubuntu_symlinks
    install_nerd_font
    install_catppuccin_themes
    install_starship
    install_zed
    install_lazygit
    install_lazydocker
    install_kubectl
    install_helm
    install_k9s
    install_uv
    install_ollama
    install_bun
    install_pnpm
    install_joplin
    install_jdownloader
    install_antigravity
    install_kiro
    install_lunacy
    configure_docker_permissions

    header "✅ INSTALACIÓN COMPLETADA EXITOSAMENTE EN UBUNTU"
    echo -e "${GREEN}¡Tu entorno Fullstack + AI Engineer + DevOps y aplicaciones están listos!${NC}"
    echo ""
    echo "Próximos pasos:"
    echo "  1. Recarga tu terminal: exec zsh"
    echo "  2. Verifica dependencias: dotfiles doctor"
    echo "  3. Abre Lazygit ('lg'), Lazydocker ('ld'), k9s ('k9s') o Zed Editor ('zed')"
    echo "  4. Monitorea GPU con 'nvtop' o 'nv', y salud de discos con 'gsmartcontrol'"
    echo "  5. Gestiona modelos locales de IA con 'ollama run <modelo>'"
    echo ""
}

main "$@"
