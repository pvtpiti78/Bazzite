#!/bin/bash
# =============================================================================
# gametools-update-bazzite.sh — Heroic Updater (Bazzite/Fedora)
# =============================================================================
# Prüft installierte Heroic Version gegen GitHub latest
# Fragt vor dem Update — installiert via rpm-ostree
# =============================================================================

set -uo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

log()     { echo -e "${GREEN}[✓]${NC} $*"; }
info()    { echo -e "${CYAN}[→]${NC} $*"; }
warn()    { echo -e "${YELLOW}[!]${NC} $*"; }
err()     { echo -e "${RED}[✗]${NC} $*"; }
updated() { echo -e "${GREEN}[↑]${NC} $*"; }
skipped() { echo -e "${YELLOW}[–]${NC} $*"; }

[[ $EUID -ne 0 ]] && err "Bitte als root ausführen: sudo bash gametools-update-bazzite.sh" && exit 1

clear
echo -e "${BOLD}${CYAN}"
echo "  ██████╗  █████╗ ███╗   ███╗███████╗"
echo "  ██╔════╝ ██╔══██╗████╗ ████║██╔════╝"
echo "  ██║  ███╗███████║██╔████╔██║█████╗  "
echo "  ██║   ██║██╔══██║██║╚██╔╝██║██╔══╝  "
echo "  ╚██████╔╝██║  ██║██║ ╚═╝ ██║███████╗"
echo "   ╚═════╝ ╚═╝  ╚═╝╚═╝     ╚═╝╚══════╝"
echo -e "${NC}"
echo -e "  ${BOLD}Gaming Tools Updater — Bazzite${NC}"
echo -e "  Heroic Games Launcher"
echo ""

# ── Hilfsfunktion: GitHub latest tag holen ────────────────────────────────────
gh_latest() {
    curl -fsSL "https://api.github.com/repos/$1/releases/latest" \
        | grep '"tag_name"' \
        | sed 's/.*"\([^"]*\)".*/\1/'
}

# ── Hilfsfunktion: installierte rpm-Version holen ────────────────────────────
rpm_version() {
    rpm -q --queryformat '%{VERSION}' "$1" 2>/dev/null || echo "nicht installiert"
}

# =============================================================================
# Heroic Games Launcher
# =============================================================================
info "Prüfe Heroic Games Launcher..."

HEROIC_INSTALLED=$(rpm_version "heroic")
HEROIC_LATEST_TAG=$(gh_latest "Heroic-Games-Launcher/HeroicGamesLauncher")
HEROIC_LATEST="${HEROIC_LATEST_TAG#v}"

echo ""
echo -e "  ${BOLD}Heroic Games Launcher${NC}"
echo -e "  Installiert : ${YELLOW}${HEROIC_INSTALLED}${NC}"
echo -e "  Verfügbar   : ${GREEN}${HEROIC_LATEST}${NC}"

if [[ "$HEROIC_INSTALLED" == "$HEROIC_LATEST" ]]; then
    echo -e "  $(skipped "Aktuell — kein Update nötig")"
else
    echo -ne "  Updaten? [y/N] "
    read -r answer
    if [[ "$answer" =~ ^[Yy]$ ]]; then
        HEROIC_URL="https://github.com/Heroic-Games-Launcher/HeroicGamesLauncher/releases/download/${HEROIC_LATEST_TAG}/Heroic-${HEROIC_LATEST}-linux-x86_64.rpm"
        info "Lade Heroic ${HEROIC_LATEST}..."
        if wget -q --show-progress -O /tmp/heroic.rpm "$HEROIC_URL"; then
            rpm-ostree override replace /tmp/heroic.rpm \
                && updated "Heroic auf ${HEROIC_LATEST} aktualisiert — Reboot erforderlich!" \
                || warn "rpm-ostree override replace fehlgeschlagen"
            rm -f /tmp/heroic.rpm
        else
            warn "Download fehlgeschlagen — übersprungen"
        fi
    else
        skipped "Heroic übersprungen"
    fi
fi

# ── Abschluss ─────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}${GREEN}════════════════════════════════════════════${NC}"
echo -e "${BOLD}${GREEN}  Update-Check abgeschlossen!${NC}"
echo -e "${BOLD}${GREEN}════════════════════════════════════════════${NC}"
echo ""
