#!/bin/bash
# =============================================================================
# bazzite-setup.sh — Bazzite GNOME Post-Install Setup
# =============================================================================
# Ausgangslage: Frische Bazzite GNOME Installation
# Umfang: COPR, Heroic, Fish, Starship, gaming.conf, nvidia.conf, sysctl
# =============================================================================

set -uo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

log()  { echo -e "${GREEN}[✓]${NC} $*"; }
info() { echo -e "${CYAN}[→]${NC} $*"; }
warn() { echo -e "${YELLOW}[!]${NC} $*"; }
err()  { echo -e "${RED}[✗]${NC} $*"; }

[[ $EUID -ne 0 ]] && err "Bitte als root ausführen: sudo bash bazzite-setup.sh" && exit 1

CURRENT_USER=${SUDO_USER:-$USER}
USER_HOME=$(eval echo "~$CURRENT_USER")

clear
echo -e "${BOLD}${CYAN}"
echo "  ██████╗  █████╗ ███████╗███████╗██╗████████╗███████╗"
echo "  ██╔════╝ ██╔══██╗╚══███╔╝╚══███╔╝██║╚══██╔══╝██╔════╝"
echo "  ██║  ███╗███████║  ███╔╝   ███╔╝ ██║   ██║   █████╗  "
echo "  ██║   ██║██╔══██║ ███╔╝   ███╔╝  ██║   ██║   ██╔══╝  "
echo "  ╚██████╔╝██║  ██║███████╗███████╗██║   ██║   ███████╗"
echo "  ╚═════╝ ╚═╝  ╚═╝╚══════╝╚══════╝╚═╝   ╚═╝   ╚══════╝"
echo -e "${NC}"
echo -e "  ${BOLD}Bazzite GNOME — Post-Install Setup${NC}"
echo -e "  Fish · Starship · Heroic · Faugus · LACT · Gaming ENV"
echo ""
echo -e "  ${YELLOW}Dieses Script richtet das System ein.${NC}"
echo -e "  ${YELLOW}Drücke ENTER zum Starten oder CTRL+C zum Abbrechen.${NC}"
read -r

# ── COPR Repositories aktivieren ─────────────────────────────────────────────
info "COPR: faugus/faugus-launcher aktivieren..."
dnf5 -y copr enable faugus/faugus-launcher && log "COPR faugus aktiviert" || warn "COPR faugus fehlgeschlagen"

info "COPR: ilyaz/LACT aktivieren..."
dnf5 -y copr enable ilyaz/LACT && log "COPR LACT aktiviert" || warn "COPR LACT fehlgeschlagen"

# ── LACT installieren ─────────────────────────────────────────────────────────
info "LACT installieren..."
rpm-ostree install lact && log "LACT installiert (lactd nach Reboot: sudo systemctl enable --now lactd)" \
    || warn "LACT bereits installiert oder Fehler"

# ── Faugus Launcher installieren ──────────────────────────────────────────────
info "Faugus Launcher installieren..."
rpm-ostree install faugus-launcher && log "Faugus Launcher installiert" \
    || warn "Faugus bereits installiert oder Fehler"

# ── Heroic Games Launcher — latest RPM von GitHub ─────────────────────────────
info "Heroic Games Launcher installieren (latest GitHub release)..."
HEROIC_LATEST_TAG=$(curl -fsSL "https://api.github.com/repos/Heroic-Games-Launcher/HeroicGamesLauncher/releases/latest" \
    | grep '"tag_name"' \
    | sed 's/.*"\([^"]*\)".*/\1/')
HEROIC_LATEST="${HEROIC_LATEST_TAG#v}"
HEROIC_URL="https://github.com/Heroic-Games-Launcher/HeroicGamesLauncher/releases/download/${HEROIC_LATEST_TAG}/Heroic-${HEROIC_LATEST}-linux-x86_64.rpm"

info "Lade Heroic ${HEROIC_LATEST}..."
if wget -q --show-progress -O /tmp/heroic.rpm "$HEROIC_URL"; then
    rpm-ostree install /tmp/heroic.rpm && log "Heroic Games Launcher ${HEROIC_LATEST} installiert" \
        || warn "Heroic bereits installiert oder Fehler"
    rm -f /tmp/heroic.rpm
else
    warn "Heroic Download fehlgeschlagen — übersprungen"
fi

# ── Fish Shell ────────────────────────────────────────────────────────────────
info "Fish Shell installieren..."
rpm-ostree install fish && log "Fish installiert" || warn "Fish bereits installiert oder Fehler"

info "Fish als Standard-Shell setzen..."
usermod -s /usr/bin/fish "$CURRENT_USER" && log "Fish als Shell gesetzt" || warn "usermod fehlgeschlagen"

mkdir -p "$USER_HOME/.config/fish"
cat > "$USER_HOME/.config/fish/config.fish" << 'EOF'
# Fish Config — Bazzite
if status is-interactive
    # Starship prompt
    starship init fish | source

    # Fastfetch beim Start
    fastfetch

    # Aliase
    alias ls='ls --color=auto'
    alias ll='ls -lah --color=auto'
    alias grep='grep --color=auto'
    alias df='df -h'
    alias free='free -h'
    alias ..='cd ..'
    alias ...='cd ../..'

    # rpm-ostree Shortcuts
    alias update='rpm-ostree upgrade'
    alias install='rpm-ostree install'
    alias remove='rpm-ostree override remove'

    # Systemd
    alias ss='sudo systemctl status'
    alias sr='sudo systemctl restart'
    alias se='sudo systemctl enable'

    # Git
    alias gs='git status'
    alias ga='git add .'
    alias gc='git commit -m'
    alias gp='git push'
end
EOF
chown -R "$CURRENT_USER:$CURRENT_USER" "$USER_HOME/.config/fish"
log "Fish konfiguriert"

# ── Starship Prompt ───────────────────────────────────────────────────────────
info "Starship installieren..."
curl -sS https://starship.rs/install.sh | sh -s -- --yes && log "Starship installiert" \
    || warn "Starship Installation fehlgeschlagen"

mkdir -p "$USER_HOME/.config"
cat > "$USER_HOME/.config/starship.toml" << 'EOF'
format = """
$directory\
$git_branch\
$git_status\
$cmd_duration\
$line_break\
$character"""

[directory]
style = "bold #7aa2f7"
truncation_length = 3
truncate_to_repo = true
format = "[$path]($style) "

[git_branch]
symbol = " "
style = "bold #bb9af7"
format = "[$symbol$branch]($style) "

[git_status]
style = "bold #f7768e"
format = "[$all_status$ahead_behind]($style) "
conflicted = "⚡"
ahead = "⇡${count}"
behind = "⇣${count}"
diverged = "⇕⇡${ahead_count}⇣${behind_count}"
untracked = "?"
modified = "!"
staged = "+"
deleted = "✘"

[cmd_duration]
min_time = 3_000
style = "bold #e0af68"
format = "[ $duration]($style) "

[character]
success_symbol = "[❯](bold #9ece6a)"
error_symbol = "[❯](bold #f7768e)"

[package]
disabled = true

[python]
disabled = true

[nodejs]
disabled = true

[rust]
disabled = true
EOF
chown "$CURRENT_USER:$CURRENT_USER" "$USER_HOME/.config/starship.toml"
log "Starship konfiguriert"

# ── Fastfetch Config ──────────────────────────────────────────────────────────
info "Fastfetch config schreiben..."
mkdir -p "$USER_HOME/.config/fastfetch"
cat > "$USER_HOME/.config/fastfetch/config.jsonc" << 'EOF'
{
    "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
    "logo": {
        "type": "builtin",
        "source": "fedora"
    },
    "display": {
        "separator": "  "
    },
    "modules": [
        "title",
        "separator",
        { "type": "os",       "key": "OS"         },
        { "type": "kernel",   "key": "Kernel"      },
        { "type": "uptime",   "key": "Uptime"      },
        { "type": "packages", "key": "Packages"    },
        "separator",
        { "type": "shell",    "key": "Shell"       },
        { "type": "terminal", "key": "Terminal"    },
        { "type": "de",       "key": "DE/WM"       },
        "separator",
        { "type": "display",  "key": "Resolution"  },
        "separator",
        { "type": "cpu",      "key": "CPU"         },
        {
            "type": "gpu",
            "key": "GPU",
            "driverSpecific": true,
            "format": "{name} [{driver}]"
        },
        { "type": "memory",   "key": "RAM"         },
        { "type": "disk",     "key": "Disk", "folders": "/" },
        "separator",
        { "type": "localip",  "key": "Local IP"    }
    ]
}
EOF
chown "$CURRENT_USER:$CURRENT_USER" "$USER_HOME/.config/fastfetch/config.jsonc"
log "Fastfetch konfiguriert"

# ── gaming.conf ───────────────────────────────────────────────────────────────
info "gaming.conf erstellen..."
mkdir -p /etc/environment.d
cat > /etc/environment.d/gaming.conf << 'EOF'
### OpenGL
__GL_SYNC_TO_VBLANK=0
__GL_MaxFramesAllowed=1
__GL_GSYNC_ALLOWED=1
__GL_VRR_ALLOWED=1
__GL_SHADER_DISK_CACHE_SIZE=12000000000

### Proton / Wayland
PROTON_DLSS_UPGRADE=1
PROTON_ENABLE_NGX_UPDATER=1
PROTON_ENABLE_WAYLAND=1
PROTON_ENABLE_NVAPI=1
PROTON_USE_NTSYNC=1
DXVK_NVAPI_VKREFLEX=1
PROTON_PRIORITY_HIGH=1

### VKD3D Descriptor Heap (mainline seit vkd3d-proton 20260521)
VKD3D_CONFIG=descriptor_heap

### NTSYNC
WINEFSYNC=0
WINEESYNC=0

### DLSS SR
DXVK_NVAPI_DRS_NGX_DLSS_SR_OVERRIDE=on
DXVK_NVAPI_DRS_NGX_DLSS_SR_MODE=custom
DXVK_NVAPI_DRS_NGX_DLSS_SR_OVERRIDE_SCALING_RATIO=50
DXVK_NVAPI_DRS_NGX_DLSS_SR_OVERRIDE_RENDER_PRESET_SELECTION=render_preset_latest

### DLSS RR
DXVK_NVAPI_DRS_NGX_DLSS_RR_OVERRIDE=on
DXVK_NVAPI_DRS_NGX_DLSS_RR_OVERRIDE_RENDER_PRESET_SELECTION=render_preset_latest

### Frame Generation (Dynamic MFG)
DXVK_NVAPI_DRS_NGX_DLSS_FG_OVERRIDE=on
DXVK_NVAPI_DRS_NGX_DLSS_FG_OVERRIDE_RENDER_PRESET_SELECTION=render_preset_latest
DXVK_NVAPI_DRS_NGX_DLSSG_MODE=dynamic
DXVK_NVAPI_DRS_NGX_DLSSG_DYNAMIC_TARGET_FRAME_RATE=360
DXVK_NVAPI_DRS_NGX_DLSSG_DYNAMIC_MULTI_FRAME_COUNT_MAX=5

### Frame Rate Cap (355 für VRR Dropout-Schutz bei 360Hz)
DXVK_FRAME_RATE=355
VKD3D_FRAME_RATE=355

### HDR
DXVK_HDR=1
PROTON_ENABLE_HDR=1
ENABLE_HDR_WSI=1

### Debug (auskommentiert)
# DXVK_NVAPI_SET_NGX_DEBUG_OPTIONS="DLSSIndicator=1024,DLSSGIndicator=2"
EOF
log "gaming.conf erstellt"

# ── nvidia.conf ───────────────────────────────────────────────────────────────
info "nvidia.conf erstellen..."
cat > /etc/environment.d/nvidia.conf << 'EOF'
LIBVA_DRIVER_NAME=nvidia
NVD_BACKEND=direct
MOZ_DISABLE_RDD_SANDBOX=1
EOF
log "nvidia.conf erstellt"

# ── sysctl ────────────────────────────────────────────────────────────────────
info "sysctl konfigurieren..."
cat > /etc/sysctl.d/99-gaming.conf << 'EOF'
vm.max_map_count=2147483642
vm.swappiness=10
EOF
sysctl --system > /dev/null && log "sysctl konfiguriert" || warn "sysctl fehlgeschlagen"

# ── Vorlagen ──────────────────────────────────────────────────────────────────
info "Vorlagen anlegen..."
TEMPLATES_DIR="$USER_HOME/Vorlagen"
mkdir -p "$TEMPLATES_DIR"
touch "$TEMPLATES_DIR/Leere Textdatei.txt"
touch "$TEMPLATES_DIR/Dokument.md"
touch "$TEMPLATES_DIR/Skript.sh"
cat > "$TEMPLATES_DIR/Webseite.html" << 'EOF'
<!DOCTYPE html>
<html lang="de">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Titel</title>
</head>
<body>

</body>
</html>
EOF
chown -R "$CURRENT_USER:$CURRENT_USER" "$TEMPLATES_DIR"
log "Vorlagen angelegt"

# ── Berechtigungen ────────────────────────────────────────────────────────────
info "Berechtigungen Home-Verzeichnis setzen..."
chown -R "$CURRENT_USER:$CURRENT_USER" "$USER_HOME"
log "Berechtigungen gesetzt"

# ── Abschluss ─────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}${GREEN}════════════════════════════════════════════${NC}"
echo -e "${BOLD}${GREEN}  Setup abgeschlossen!${NC}"
echo -e "${BOLD}${GREEN}════════════════════════════════════════════${NC}"
echo ""
echo -e "  ${CYAN}Nächste Schritte:${NC}"
echo -e "  1.  ${BOLD}sudo systemctl reboot${NC}"
echo -e "  2.  Nach Reboot: ${BOLD}sudo systemctl enable --now lactd${NC}"
echo -e "  3.  Nach Reboot: Nvidia prüfen mit ${BOLD}nvidia-smi${NC}"
echo ""
echo -e "  ${YELLOW}Hinweis: rpm-ostree Änderungen wirken erst nach Reboot!${NC}"
echo ""
