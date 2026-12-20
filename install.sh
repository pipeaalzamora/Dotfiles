#!/usr/bin/env bash
# ============================================================
# Instalador Principal de Dotfiles
# Configura enlaces simbólicos, permisos y servicios
# ============================================================

set -euo pipefail

AUTO_YES=false
for arg in "$@"; do
    case "$arg" in
        -y|--yes) AUTO_YES=true ;;
    esac
done

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/dotfiles_backup_$(date +%Y%m%d_%H%M%S)"

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

print_header() {
    echo ""
    echo -e "${BLUE}╔════════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC}   ${BOLD}$1${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

print_info() {
    echo -e "${CYAN}ℹ   $1${NC}"
}

print_success() {
    echo -e "${GREEN}✅  $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠   $1${NC}"
}

print_error() {
    echo -e "${RED}❌  $1${NC}"
}

ask_yes_no() {
    local prompt="$1"
    local default="${2:-y}"
    local answer

    if [ "$AUTO_YES" = true ]; then
        return 0
    fi
    
    while true; do
        read -r -p "$(echo -e "${YELLOW}?${NC} $prompt [S/n]: ")" answer
        answer="${answer:-$default}"
        case "$answer" in
            [SsYy]*) return 0 ;;
            [Nn]*) return 1 ;;
            *) echo "Por favor responde sí (s) o no (n)." ;;
        esac
    done
}

link_file() {
    local source="$1"
    local target="$2"
    
    if [ ! -e "$source" ]; then
        print_warning "Origen no existe: $source"
        return 1
    fi
    
    mkdir -p "$(dirname "$target")"
    
    if [ -L "$target" ] && [ "$(readlink -f "$target")" = "$(readlink -f "$source")" ]; then
        print_info "Ya enlazado: $target"
        return 0
    fi
    
    if [ -e "$target" ] || [ -L "$target" ]; then
        mkdir -p "$BACKUP_DIR"
        mv "$target" "$BACKUP_DIR/"
        print_info "Backup: $(basename "$target")"
    fi
    
    ln -s "$source" "$target"
    print_success "Enlazado: $target"
}

# ============================================================
# INICIO
# ============================================================

print_header "🚀 Dotfiles - Instalador Principal"

echo -e "${BOLD}Bienvenido a la instalación de Dotfiles${NC}"
echo ""
print_info "Este script hará lo siguiente:"
echo "  1. ✅ Crear enlaces simbólicos para archivos de configuración"
echo "  2. ✅ Configurar permisos de scripts"
echo "  3. ✅ Instalar servicios systemd"
echo "  4. ✅ Instalar lanzadores .desktop"
echo ""

if ! ask_yes_no "¿Deseas continuar?"; then
    print_info "Cancelado."
    exit 0
fi

# ============================================================
# FASE 1: CREAR ENLACES SIMBÓLICOS
# ============================================================

print_header "FASE 1: Creando Enlaces Simbólicos"

# Archivos raíz
ROOT_FILES=(.zshrc .zprofile .gitconfig .gitignore_global .editorconfig .tool-versions .bashrc .ripgreprc)

print_info "Archivos de configuración raíz:"
for file in "${ROOT_FILES[@]}"; do
    if [ -f "$DOTFILES_DIR/$file" ]; then
        link_file "$DOTFILES_DIR/$file" "$HOME/$file"
    fi
done

link_config_items() {
    echo ""
    print_info "Configuraciones en ~/.config:"

    mkdir -p "$HOME/.config"

    local CONFIG_ITEMS=(starship.toml fontconfig)

    # Detecta qué herramientas están instaladas
    command -v kitty &>/dev/null && CONFIG_ITEMS+=(kitty)
    command -v nvim &>/dev/null && CONFIG_ITEMS+=(nvim)
    command -v lazygit &>/dev/null && CONFIG_ITEMS+=(lazygit)
    command -v btop &>/dev/null && CONFIG_ITEMS+=(btop)
    command -v lsd &>/dev/null && CONFIG_ITEMS+=(lsd)
    (command -v bat &>/dev/null || command -v batcat &>/dev/null) && CONFIG_ITEMS+=(bat)
    (command -v fd &>/dev/null || command -v fdfind &>/dev/null) && CONFIG_ITEMS+=(fd)
    command -v fastfetch &>/dev/null && CONFIG_ITEMS+=(fastfetch)
    command -v yazi &>/dev/null && CONFIG_ITEMS+=(yazi)
    command -v zathura &>/dev/null && CONFIG_ITEMS+=(zathura)
    command -v zellij &>/dev/null && CONFIG_ITEMS+=(zellij)
    command -v cava &>/dev/null && CONFIG_ITEMS+=(cava)
    command -v yt-dlp &>/dev/null && CONFIG_ITEMS+=(yt-dlp)
    command -v easyeffects &>/dev/null && CONFIG_ITEMS+=(easyeffects)
    command -v gram &>/dev/null && CONFIG_ITEMS+=(gram)
    command -v papyrus &>/dev/null && CONFIG_ITEMS+=(papyrus)

    # Directorio de temas / extensiones Zsh
    [ -d "$DOTFILES_DIR/.config/.zsh" ] && CONFIG_ITEMS+=(.zsh)

    # Qt/Kvantum solo si KDE Plasma o Kvantum están presentes (evita romper apps Qt en GNOME)
    if pgrep -x plasmashell > /dev/null 2>&1 || command -v kvantummanager &>/dev/null; then
        CONFIG_ITEMS+=(environment.d)
    fi

    # GTK / Rofi (si están presentes)
    if [ -d "$HOME/.config/gtk-3.0" ] || command -v rofi &>/dev/null; then
        CONFIG_ITEMS+=(gtk-3.0 gtk-4.0 rofi)
    fi

    for item in "${CONFIG_ITEMS[@]}"; do
        if [ -e "$DOTFILES_DIR/.config/$item" ]; then
            link_file "$DOTFILES_DIR/.config/$item" "$HOME/.config/$item"
        fi
    done

    # Enlaces de compatibilidad para Ubuntu / Debian
    mkdir -p "$HOME/.local/bin"
    if command -v batcat &>/dev/null && ! command -v bat &>/dev/null; then
        ln -sf "$(command -v batcat)" "$HOME/.local/bin/bat"
        print_info "Compatibilidad Ubuntu: ~/.local/bin/bat -> $(command -v batcat)"
    fi
    if command -v fdfind &>/dev/null && ! command -v fd &>/dev/null; then
        ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
        print_info "Compatibilidad Ubuntu: ~/.local/bin/fd -> $(command -v fdfind)"
    fi
}

link_config_items

# ============================================================
# FASE 2: CONFIGURAR PERMISOS Y SERVICIOS
# ============================================================

echo ""
print_header "FASE 2: Configurando Servicios y Permisos"

# Permisos de scripts
print_info "Configurando permisos de scripts..."
chmod +x "$DOTFILES_DIR/scripts/"*.sh 2>/dev/null || true
chmod +x "$DOTFILES_DIR/scripts/update-all" 2>/dev/null || true
chmod +x "$DOTFILES_DIR/scripts/check-dependencies" 2>/dev/null || true
chmod +x "$DOTFILES_DIR/bin/dotfiles" 2>/dev/null || true
print_success "Permisos configurados"

# Systemd services
if [ -d "$DOTFILES_DIR/.config/systemd/user" ]; then
    print_info "Instalando servicios systemd..."
    mkdir -p "$HOME/.config/systemd/user"
    cp "$DOTFILES_DIR/.config/systemd/user/"*.{timer,service} "$HOME/.config/systemd/user/" 2>/dev/null || true
    systemctl --user daemon-reload 2>/dev/null || true
    print_success "Servicios systemd instalados"
fi

# Lanzadores .desktop
if [ -d "$DOTFILES_DIR/.local/share/applications" ]; then
    print_info "Instalando lanzadores .desktop..."
    APPS_DIR="$HOME/.local/share/applications"
    mkdir -p "$APPS_DIR"
    cp "$DOTFILES_DIR/.local/share/applications/"*.desktop "$APPS_DIR/" 2>/dev/null || true
    print_success "Lanzadores instalados"
fi

# Git hooks
if [ -d "$DOTFILES_DIR/.githooks" ]; then
    print_info "Activando Git hooks..."
    cd "$DOTFILES_DIR"
    git config core.hooksPath .githooks 2>/dev/null || true
    chmod +x "$DOTFILES_DIR/.githooks/"* 2>/dev/null || true
    print_success "Git hooks activados"
fi

# .gitconfig.local
if [ ! -f "$HOME/.gitconfig.local" ] && [ -f "$DOTFILES_DIR/.gitconfig.local.example" ]; then
    print_info "Creando ~/.gitconfig.local personalizado..."
    cp "$DOTFILES_DIR/.gitconfig.local.example" "$HOME/.gitconfig.local"
    print_success "Creado: ~/.gitconfig.local (edítalo con tu nombre y email)"
fi

# .zshrc.local
if [ ! -f "$HOME/.zshrc.local" ] && [ -f "$DOTFILES_DIR/.zshrc.local.example" ]; then
    print_info "Creando ~/.zshrc.local personalizado..."
    cp "$DOTFILES_DIR/.zshrc.local.example" "$HOME/.zshrc.local"
    print_success "Creado: ~/.zshrc.local"
fi

# ============================================================
# FASE 3: OPCIONALES
# ============================================================

echo ""
print_header "FASE 3: Configuración Adicional (Opcional)"

if ask_yes_no "¿Deseas instalar los programas recomendados para Ubuntu (Fullstack, IA, DevOps)?"; then
    if [ -f "$DOTFILES_DIR/scripts/install-programs.sh" ]; then
        if [ "$AUTO_YES" = true ]; then
            bash "$DOTFILES_DIR/scripts/install-programs.sh" --yes
        else
            bash "$DOTFILES_DIR/scripts/install-programs.sh"
        fi
        # Re-enlazar ~/.config para herramientas recién instaladas
        link_config_items
    fi
fi

if [ "$AUTO_YES" = false ] && ask_yes_no "¿Deseas instalar y configurar Git globalmente?"; then
    if [ -f "$DOTFILES_DIR/bin/dotfiles" ]; then
        "$DOTFILES_DIR/bin/dotfiles" git
    fi
fi

# ============================================================
# RESUMEN FINAL
# ============================================================

echo ""
print_header "✅ INSTALACIÓN COMPLETADA"

echo -e "${BOLD}Lo que se configuró:${NC}"
echo "  ✅ Enlaces simbólicos para archivos de configuración"
echo "  ✅ Permisos de ejecución en scripts"
echo "  ✅ Servicios systemd"
echo "  ✅ Lanzadores .desktop"
echo "  ✅ Git hooks"
echo ""

if [ -d "$BACKUP_DIR" ] && [ -n "$(ls -A "$BACKUP_DIR")" ]; then
    echo -e "${BOLD}Backups guardados en:${NC}"
    echo "  $BACKUP_DIR"
    echo ""
fi

echo -e "${BOLD}Próximos pasos:${NC}"
echo ""
echo "  1️⃣  Recarga tu shell:"
echo "     ${CYAN}exec zsh${NC}"
echo ""
echo "  2️⃣  Verifica que todo funciona:"
echo "     ${CYAN}dotfiles doctor${NC}"
echo ""
echo "  3️⃣  Explora los comandos disponibles:"
echo "     ${CYAN}dotfiles help${NC}"
echo ""
echo "  4️⃣  Lee la documentación completa:"
echo "     ${CYAN}cat $DOTFILES_DIR/README.md${NC}"
echo ""

print_success "¡Tu entorno está configurado! 🚀"
echo ""
