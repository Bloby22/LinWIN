#!/usr/bin/env bash
#
# Linwin - Windows Installation USB Creator
#
# Author: Michal
# GitHub: https://github.com/Bloby22/
# Email: michal@bloby.fun
#
# License: MIT
# Copyright (c) 2026 Michal
# Version: 1.6.0
#
# Usage: sudo ./linwin.sh [--dry-run] [--sha256 HASH] [--help] [--version] [--diagnostics]
#   --dry-run       Run checks and stop before changing the target USB; temporary files/logs may be created.
#   --sha256 HASH   Abort unless the ISO has exactly this SHA-256.
#   --help          Print usage and exit.
#   --version       Print the version and exit.
#   --diagnostics   Read-only device inventory (no root needed).
#   LINWIN_MAX_GIB  Largest USB disk offered as a target (default 128).
#

set -Eeuo pipefail

# Trusted PATH (prevents running look-alike tools) and private file modes.
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
umask 077

readonly APP_NAME="Linwin"
readonly APP_VERSION="1.6.0"
readonly LOG_FILE="/var/log/linwin.log"
readonly LOCK_FILE="/run/lock/linwin.lock"
readonly MIN_DISK_BYTES=8000000000
readonly MARGIN_BYTES=$((272 * 1024 * 1024))
# FAT32 cannot store a file of 4 GiB or more (max file size is 4 GiB - 1).
readonly FAT32_MAX_BYTES=$((4294967295))

readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly CYAN='\033[0;36m'
readonly BOLD='\033[1m'
readonly NC='\033[0m'

LANG_CODE="EN"
ISO_PATH=""
ISO_BYTES=0
EXPECTED_SHA256=""
DRY_RUN=0
TARGET_DEV=""
TARGET_ID=""
PART_DEV=""
MNT_ISO=""
MNT_USB=""
VERIFIED_ISO_PATH=""
DOWNLOAD_DIR=""
DOWNLOADED_ISO_PATH=""
MAX_DISK_BYTES=0
USB_LIST=()
# Not readonly on purpose: the test suite points it at a fake sysfs tree.
SYS_BLOCK="/sys/class/block"

declare -A T

# Load translated interface strings.
# Confirmation words stay ASCII so they can be typed on any keyboard layout.
load_language() {
    case "$LANG_CODE" in
        CZ)
            T[TITLE]="[◆] Tvorba instalačního USB Windows"
            T[SEARCH_ISO]="[↻] Hledám ISO soubory..."
            T[NO_ISO]="[?] Zadej cestu k ISO souboru:"
            T[SELECT_ISO]="[?] Vyber ISO soubor:"
            T[MANUAL_ISO]="Vlastní cesta"
            T[DOWNLOAD_ISO]="Stáhnout ISO z URL"
            T[ISO_URL]="Zadej HTTPS URL ISO souboru:"
            T[DOWNLOADING]="[↻] Stahuji ISO soubor..."
            T[BAD_ISO]="[✗] ISO soubor neexistuje nebo není čitelný."
            T[SEARCH_USB]="[↻] Hledám USB disky..."
            T[NO_USB]="[✗] Nebylo nalezeno bezpečné USB zařízení."
            T[SELECT_USB]="[→] Vyber cílový USB disk:"
            T[WARNING]="[!] VAROVÁNÍ: VŠECHNA DATA BUDOU SMAZÁNA:"
            T[CONFIRM]="[?] Pro potvrzení napiš PŘESNĚ"
            T[CONFIRM_WORD]="SMAZAT"
            T[CANCEL]="[✗] Operace zrušena."
            T[UNSAFE]="[✗] Disk není bezpečný cíl. Operace zastavena."
            T[STEP1]="[↻] Vytvářím GPT a FAT32..."
            T[STEP2]="[↻] Připojuji ISO a USB..."
            T[STEP3]="[↻] Kopíruji instalační soubory..."
            T[SPLIT]="[↻] Rozděluji velký install.wim..."
            T[COPY_WIM]="[↻] Kopíruji install.wim..."
            T[COPY_ESD]="[↻] Kopíruji install.esd..."
            T[ESD_LARGE]="[✗] install.esd je příliš velký pro FAT32."
            T[MISSING]="[✗] ISO neobsahuje install.wim ani install.esd."
            T[SYNC]="[↻] Synchronizuji data. Neodpojuj USB..."
            T[DONE]="[✓] Hotovo! USB je připravené pro UEFI."
            T[FAILED]="[✗] Operace selhala."
            T[ROOT]="[!] Spusť skript jako root pomocí sudo."
            T[DEPS]="[!] Chybí nástroj"
            T[INSTALL]="Nainstaluj: parted dosfstools wimtools rsync util-linux"
            T[CHOOSE]="[✗] Neplatná volba."
            T[CLEANUP]="[↻] Uklízím dočasné přípojné body..."
            T[HASHING]="[↻] Počítám SHA-256 ISO souboru..."
            T[HASH_OK]="[✓] Hash ISO odpovídá očekávané hodnotě."
            T[HASH_NONE]="[!] Nebylo zadáno --sha256. Porovnej tento hash s hodnotou od poskytovatele ISO."
            T[HASH_BAD]="[✗] SHA-256 ISO neodpovídá hodnotě z --sha256."
            T[VERIFYING]="[↻] Ověřuji zkopírované soubory..."
            T[DRY_DONE]="[✓] Zkušební běh dokončen. Cílové USB nebylo změněno."
            T[LOCKED]="[✗] Linwin už běží v jiném procesu."
            ;;
        SK)
            T[TITLE]="[◆] Vytvorenie inštalačného USB Windows"
            T[SEARCH_ISO]="[↻] Hľadám ISO súbory..."
            T[NO_ISO]="[?] Zadaj cestu k ISO súboru:"
            T[SELECT_ISO]="[?] Vyber ISO súbor:"
            T[MANUAL_ISO]="Vlastná cesta"
            T[DOWNLOAD_ISO]="Stiahnuť ISO z URL"
            T[ISO_URL]="Zadaj HTTPS URL súboru ISO:"
            T[DOWNLOADING]="[↻] Sťahujem ISO súbor..."
            T[BAD_ISO]="[✗] ISO súbor neexistuje alebo sa nedá čítať."
            T[SEARCH_USB]="[↻] Hľadám USB disky..."
            T[NO_USB]="[✗] Nenašlo sa bezpečné USB zariadenie."
            T[SELECT_USB]="[→] Vyber cieľový USB disk:"
            T[WARNING]="[!] POZOR: VŠETKY DÁTA BUDÚ VYMAZANÉ:"
            T[CONFIRM]="[?] Na potvrdenie napíš PRESNE"
            T[CONFIRM_WORD]="ZMAZAT"
            T[CANCEL]="[✗] Operácia zrušená."
            T[UNSAFE]="[✗] Disk nie je bezpečným cieľom. Operácia zastavená."
            T[STEP1]="[↻] Vytváram GPT a FAT32..."
            T[STEP2]="[↻] Pripájam ISO a USB..."
            T[STEP3]="[↻] Kopírujem inštalačné súbory..."
            T[SPLIT]="[↻] Rozdeľujem veľký install.wim..."
            T[COPY_WIM]="[↻] Kopírujem install.wim..."
            T[COPY_ESD]="[↻] Kopírujem install.esd..."
            T[ESD_LARGE]="[✗] install.esd je príliš veľký pre FAT32."
            T[MISSING]="[✗] ISO neobsahuje install.wim ani install.esd."
            T[SYNC]="[↻] Synchronizujem dáta. Neodpájaj USB..."
            T[DONE]="[✓] Hotovo! USB je pripravené pre UEFI."
            T[FAILED]="[✗] Operácia zlyhala."
            T[ROOT]="[!] Spusti skript ako root pomocou sudo."
            T[DEPS]="[!] Chýba nástroj"
            T[INSTALL]="Nainštaluj: parted dosfstools wimtools rsync util-linux"
            T[CHOOSE]="[✗] Neplatná voľba."
            T[CLEANUP]="[↻] Upratujem dočasné miesta pripojenia..."
            T[HASHING]="[↻] Počítam SHA-256 ISO súboru..."
            T[HASH_OK]="[✓] Hash ISO zodpovedá očakávanej hodnote."
            T[HASH_NONE]="[!] Nebolo zadané --sha256. Porovnaj tento hash s hodnotou od poskytovateľa ISO."
            T[HASH_BAD]="[✗] SHA-256 ISO nezodpovedá hodnote z --sha256."
            T[VERIFYING]="[↻] Overujem skopírované súbory..."
            T[DRY_DONE]="[✓] Skúšobný beh dokončený. Cieľové USB sa nezmenilo."
            T[LOCKED]="[✗] Linwin už beží v inom procese."
            ;;
        PL)
            T[TITLE]="[◆] Tworzenie instalacyjnego USB Windows"
            T[SEARCH_ISO]="[↻] Wyszukiwanie plików ISO..."
            T[NO_ISO]="[?] Podaj ścieżkę do pliku ISO:"
            T[SELECT_ISO]="[?] Wybierz plik ISO:"
            T[MANUAL_ISO]="Własna ścieżka"
            T[DOWNLOAD_ISO]="Pobierz ISO z adresu URL"
            T[ISO_URL]="Podaj adres URL HTTPS pliku ISO:"
            T[DOWNLOADING]="[↻] Pobieranie pliku ISO..."
            T[BAD_ISO]="[✗] Plik ISO nie istnieje lub jest nieczytelny."
            T[SEARCH_USB]="[↻] Wyszukiwanie dysków USB..."
            T[NO_USB]="[✗] Nie znaleziono bezpiecznego urządzenia USB."
            T[SELECT_USB]="[→] Wybierz dysk docelowy:"
            T[WARNING]="[!] UWAGA: WSZYSTKIE DANE ZOSTANĄ USUNIĘTE:"
            T[CONFIRM]="[?] Aby potwierdzić, wpisz DOKŁADNIE"
            T[CONFIRM_WORD]="USUN"
            T[CANCEL]="[✗] Operacja anulowana."
            T[UNSAFE]="[✗] Dysk nie jest bezpiecznym celem. Operacja zatrzymana."
            T[STEP1]="[↻] Tworzenie GPT i FAT32..."
            T[STEP2]="[↻] Montowanie ISO i USB..."
            T[STEP3]="[↻] Kopiowanie plików instalacyjnych..."
            T[SPLIT]="[↻] Dzielenie dużego install.wim..."
            T[COPY_WIM]="[↻] Kopiowanie install.wim..."
            T[COPY_ESD]="[↻] Kopiowanie install.esd..."
            T[ESD_LARGE]="[✗] install.esd jest zbyt duży dla FAT32."
            T[MISSING]="[✗] ISO nie zawiera install.wim ani install.esd."
            T[SYNC]="[↻] Synchronizowanie danych. Nie odłączaj USB..."
            T[DONE]="[✓] Gotowe! USB jest przygotowane dla UEFI."
            T[FAILED]="[✗] Operacja nie powiodła się."
            T[ROOT]="[!] Uruchom skrypt jako root przez sudo."
            T[DEPS]="[!] Brakuje narzędzia"
            T[INSTALL]="Zainstaluj: parted dosfstools wimtools rsync util-linux"
            T[CHOOSE]="[✗] Nieprawidłowy wybór."
            T[CLEANUP]="[↻] Usuwanie tymczasowych punktów montowania..."
            T[HASHING]="[↻] Obliczanie SHA-256 pliku ISO..."
            T[HASH_OK]="[✓] Skrót ISO zgadza się z oczekiwaną wartością."
            T[HASH_NONE]="[!] Nie podano --sha256. Porównaj ten skrót z wartością od dostawcy ISO."
            T[HASH_BAD]="[✗] SHA-256 ISO nie zgadza się z --sha256."
            T[VERIFYING]="[↻] Weryfikacja skopiowanych plików..."
            T[DRY_DONE]="[✓] Test zakończony. Docelowy nośnik USB nie został zmieniony."
            T[LOCKED]="[✗] Linwin jest już uruchomiony."
            ;;
        DE)
            T[TITLE]="[◆] Windows Installations-USB erstellen"
            T[SEARCH_ISO]="[↻] Suche nach ISO-Dateien..."
            T[NO_ISO]="[?] ISO-Dateipfad eingeben:"
            T[SELECT_ISO]="[?] ISO-Datei wählen:"
            T[MANUAL_ISO]="Eigener Pfad"
            T[DOWNLOAD_ISO]="ISO von URL herunterladen"
            T[ISO_URL]="HTTPS-URL der ISO-Datei eingeben:"
            T[DOWNLOADING]="[↻] ISO-Datei wird heruntergeladen..."
            T[BAD_ISO]="[✗] ISO-Datei existiert nicht oder ist nicht lesbar."
            T[SEARCH_USB]="[↻] Suche USB-Laufwerke..."
            T[NO_USB]="[✗] Kein sicheres USB-Gerät gefunden."
            T[SELECT_USB]="[→] Ziellaufwerk wählen:"
            T[WARNING]="[!] WARNUNG: ALLE DATEN WERDEN GELÖSCHT:"
            T[CONFIRM]="[?] Zur Bestätigung EXAKT eingeben"
            T[CONFIRM_WORD]="LOESCHEN"
            T[CANCEL]="[✗] Vorgang abgebrochen."
            T[UNSAFE]="[✗] Das Laufwerk ist kein sicheres Ziel. Vorgang gestoppt."
            T[STEP1]="[↻] GPT und FAT32 werden erstellt..."
            T[STEP2]="[↻] ISO und USB werden eingebunden..."
            T[STEP3]="[↻] Installationsdateien werden kopiert..."
            T[SPLIT]="[↻] Großes install.wim wird geteilt..."
            T[COPY_WIM]="[↻] install.wim wird kopiert..."
            T[COPY_ESD]="[↻] install.esd wird kopiert..."
            T[ESD_LARGE]="[✗] install.esd ist zu groß für FAT32."
            T[MISSING]="[✗] ISO enthält weder install.wim noch install.esd."
            T[SYNC]="[↻] Daten werden synchronisiert. USB nicht entfernen..."
            T[DONE]="[✓] Fertig! USB ist für UEFI bereit."
            T[FAILED]="[✗] Vorgang fehlgeschlagen."
            T[ROOT]="[!] Skript als root mit sudo ausführen."
            T[DEPS]="[!] Werkzeug fehlt"
            T[INSTALL]="Installieren: parted dosfstools wimtools rsync util-linux"
            T[CHOOSE]="[✗] Ungültige Auswahl."
            T[CLEANUP]="[↻] Temporäre Einhängepunkte werden bereinigt..."
            T[HASHING]="[↻] SHA-256 der ISO wird berechnet..."
            T[HASH_OK]="[✓] ISO-Hash stimmt mit dem erwarteten Wert überein."
            T[HASH_NONE]="[!] Kein --sha256 angegeben. Vergleiche diesen Hash mit dem Wert des ISO-Anbieters."
            T[HASH_BAD]="[✗] ISO-SHA-256 stimmt nicht mit --sha256 überein."
            T[VERIFYING]="[↻] Kopierte Dateien werden überprüft..."
            T[DRY_DONE]="[✓] Testlauf beendet. Das Ziel-USB wurde nicht verändert."
            T[LOCKED]="[✗] Linwin läuft bereits."
            ;;
        *)
            LANG_CODE="EN"
            T[TITLE]="[◆] Windows Installation USB Creator"
            T[SEARCH_ISO]="[↻] Searching for ISO files..."
            T[NO_ISO]="[?] Enter ISO file path:"
            T[SELECT_ISO]="[?] Select ISO file:"
            T[MANUAL_ISO]="Custom path"
            T[DOWNLOAD_ISO]="Download ISO from URL"
            T[ISO_URL]="Enter the HTTPS URL of the ISO file:"
            T[DOWNLOADING]="[↻] Downloading ISO file..."
            T[BAD_ISO]="[✗] ISO file does not exist or is unreadable."
            T[SEARCH_USB]="[↻] Searching for USB drives..."
            T[NO_USB]="[✗] No safe USB device found."
            T[SELECT_USB]="[→] Select target USB drive:"
            T[WARNING]="[!] WARNING: ALL DATA WILL BE ERASED:"
            T[CONFIRM]="[?] To confirm, type EXACTLY"
            T[CONFIRM_WORD]="ERASE"
            T[CANCEL]="[✗] Operation cancelled."
            T[UNSAFE]="[✗] Drive is not a safe target. Operation stopped."
            T[STEP1]="[↻] Creating GPT and FAT32..."
            T[STEP2]="[↻] Mounting ISO and USB..."
            T[STEP3]="[↻] Copying installation files..."
            T[SPLIT]="[↻] Splitting large install.wim..."
            T[COPY_WIM]="[↻] Copying install.wim..."
            T[COPY_ESD]="[↻] Copying install.esd..."
            T[ESD_LARGE]="[✗] install.esd is too large for FAT32."
            T[MISSING]="[✗] ISO contains neither install.wim nor install.esd."
            T[SYNC]="[↻] Syncing data. Do not unplug USB..."
            T[DONE]="[✓] Done! USB is ready for UEFI."
            T[FAILED]="[✗] Operation failed."
            T[ROOT]="[!] Run this script as root using sudo."
            T[DEPS]="[!] Missing tool"
            T[INSTALL]="Install: parted dosfstools wimtools rsync util-linux"
            T[CHOOSE]="[✗] Invalid choice."
            T[CLEANUP]="[↻] Cleaning temporary mount points..."
            T[HASHING]="[↻] Computing SHA-256 of the ISO..."
            T[HASH_OK]="[✓] ISO hash matches the expected value."
            T[HASH_NONE]="[!] No --sha256 given. Compare this hash with the one published by the ISO provider."
            T[HASH_BAD]="[✗] ISO SHA-256 does not match --sha256."
            T[VERIFYING]="[↻] Verifying copied files..."
            T[DRY_DONE]="[✓] Dry run finished. The target USB was not changed."
            T[LOCKED]="[✗] Linwin is already running in another process."
            ;;
    esac
}

# Append a line to the root-only audit log (who, which ISO, which disk, result).
log() {
    [[ "$EUID" -eq 0 ]] || return 0
    printf '%s [%s] %s\n' "$(date -u +%FT%TZ)" "${SUDO_USER:-root}" "$1" \
        >>"$LOG_FILE" 2>/dev/null || true
}

# Display a fatal error and stop execution.
die() {
    log "ERROR: $1"
    printf '%b%s%b\n' "$RED" "$1" "$NC" >&2
    exit 1
}

# Print usage information.
print_usage() {
    printf 'Usage: sudo %s [--dry-run] [--sha256 HASH] [--help] [--version] [--diagnostics]\n' "$0"
    printf '  --dry-run       Run checks and stop before changing the target USB; temporary files/logs may be created.\n'
    printf '  --sha256 HASH   Abort unless the ISO has exactly this SHA-256.\n'
    printf '  --help          Print usage and exit.\n'
    printf '  --version       Print the version and exit.\n'
    printf '  --diagnostics   Read-only device inventory (no root needed).\n'
}

# Print usage information and stop.
usage() {
    print_usage >&2
    exit 2
}

# Run the read-only diagnostics helper and never return.
run_diagnostics() {
    local helper_dir
    helper_dir="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
    if [[ "$helper_dir" == /usr/bin ]]; then
        helper_dir=/usr/share/linwin
    fi
    exec perl "$helper_dir/scripts/diagnostics.pl"
}

# Parse command line options.
parse_args() {
    local total_args=$#
    while (( $# > 0 )); do
        case "$1" in
            --dry-run)
                DRY_RUN=1
                shift
                ;;
            --sha256)
                (( $# >= 2 )) || usage
                EXPECTED_SHA256="${2,,}"
                shift 2
                ;;
            --sha256=*)
                EXPECTED_SHA256="${1#*=}"
                [[ -n "$EXPECTED_SHA256" ]] || usage
                EXPECTED_SHA256="${EXPECTED_SHA256,,}"
                shift
                ;;
            --help|-h)
                print_usage
                exit 0
                ;;
            --version)
                printf '%s\n' "$APP_VERSION"
                exit 0
                ;;
            --diagnostics)
                (( total_args == 1 )) || usage
                run_diagnostics
                ;;
            *)
                usage
                ;;
        esac
    done

    if [[ -n "$EXPECTED_SHA256" && ! "$EXPECTED_SHA256" =~ ^[0-9a-f]{64}$ ]]; then
        die "--sha256 must be a 64 character hexadecimal value."
    fi

    local max_gib="${LINWIN_MAX_GIB:-128}"
    [[ "$max_gib" =~ ^[0-9]+$ ]] || die "LINWIN_MAX_GIB must be a whole number."
    MAX_DISK_BYTES=$((max_gib * 1024 * 1024 * 1024))
}

# Clean up temporary mount points on normal exit or failure.
cleanup() {
    local status=$?
    trap - EXIT

    if [[ -n "$VERIFIED_ISO_PATH" ]]; then
        rm -f -- "$VERIFIED_ISO_PATH" 2>/dev/null || true
    fi

    if [[ -n "$DOWNLOAD_DIR" ]]; then
        rm -rf -- "$DOWNLOAD_DIR" 2>/dev/null || true
    fi

    if [[ -n "$MNT_ISO" ]]; then
        umount "$MNT_ISO" 2>/dev/null || true
        rmdir "$MNT_ISO" 2>/dev/null || true
    fi

    if [[ -n "$MNT_USB" ]]; then
        sync
        umount "$MNT_USB" 2>/dev/null || true
        rmdir "$MNT_USB" 2>/dev/null || true
    fi

    if (( status != 0 )); then
        log "Finished with status $status"
        printf '%b%s%b\n' "$RED" "${T[FAILED]:-Operation failed.}" "$NC" >&2
    fi

    exit "$status"
}

# Check required system utilities.
check_dependencies() {
    local cmd

    for cmd in parted mkfs.vfat wimlib-imagex rsync wipefs flock \
        lsblk findmnt mount umount stat awk sed sort du df tail tr \
        getent readlink realpath sha256sum cmp find mktemp cut date \
        cp chmod rm; do

        command -v "$cmd" >/dev/null 2>&1 ||
            die "${T[DEPS]}: $cmd. ${T[INSTALL]}"
    done
}

# Wrapper so the block-device test can be replaced in the test suite.
is_block() {
    [[ -b "$1" ]]
}

# Reject uncertain root ancestry and active or complex target devices.
is_safe_target() {
    local disk="$1" root_source root_fstype ancestors inventory node kind mounts
    is_block "$disk" || return 1
    [[ "$(lsblk -dnro TYPE "$disk")" == disk ]] || return 1
    [[ "$(lsblk -dnro RO "$disk")" == 0 ]] || return 1
    [[ "$(lsblk -dnro TRAN "$disk")" == usb ]] || return 1
    # A single Btrfs source path cannot prove that all backing devices are protected.
    root_fstype="$(findmnt -nvro FSTYPE /)" || return 1
    [[ "$root_fstype" != btrfs ]] || { printf 'Btrfs root filesystem: refusing disk selection because all backing devices cannot be verified.\n' >&2; return 1; }
    # -v: do not append the Btrfs subvolume, e.g. /dev/sda2[/@].
    root_source="$(findmnt -nvro SOURCE /)" || return 1
    is_block "$root_source" || { printf 'Cannot verify root block device: %s\n' "$root_source" >&2; return 1; }
    ancestors="$(lsblk -snrpo NAME,TYPE "$root_source")" || return 1
    [[ -n "$ancestors" ]] || return 1
    local physical=0
    while read -r node kind; do
        is_block "$node" || return 1
        [[ "$(readlink -f "$node")" != "$(readlink -f "$disk")" ]] || return 1
        if [[ "$kind" == disk ]]; then physical=1; fi
    done <<< "$ancestors"
    (( physical == 1 )) || return 1
    inventory="$(lsblk -nrpo NAME,TYPE "$disk")" || return 1
    [[ -n "$inventory" ]] || return 1
    while read -r node kind; do
        [[ "$kind" == disk || "$kind" == part ]] || return 1
        is_block "$node" || return 1
        mounts="$(lsblk -dnro MOUNTPOINTS "$node")" || return 1
        [[ -z "$mounts" ]] || { printf 'Mounted or active device: %s\n' "$node" >&2; return 1; }
        local sys holders
        sys="$(lsblk -dnro KNAME "$node")" || return 1
        [[ -d "$SYS_BLOCK/$sys/holders" ]] || return 1
        holders="$(find "$SYS_BLOCK/$sys/holders" -mindepth 1 -maxdepth 1 -print)" || return 1
        [[ -z "$holders" ]] || { printf 'Active block device holders: %s\n' "$node" >&2; return 1; }
        local fs
        fs="$(lsblk -dnro FSTYPE "$node")" || return 1
        case "$fs" in swap|LVM2_member|linux_raid_member|crypto_LUKS|zfs_member|bcache) return 1 ;; esac
    done <<< "$inventory"
    return 0
}

# Identity of a disk (size, serial, WWN, model) used to detect a device swap.
disk_fingerprint() {
    lsblk -dnbro SIZE,SERIAL,WWN,MODEL "$1"
}

# Download an ISO into a private temporary directory.
download_iso() {
    local url="$1"

    [[ "$url" =~ ^https://[^[:space:]]+$ ]] ||
        die "Only HTTPS ISO URLs are accepted."

    command -v curl >/dev/null 2>&1 ||
        die "curl is required to download an ISO. Install curl and try again."

    DOWNLOAD_DIR="$(mktemp -d /var/tmp/linwin_download.XXXXXX)" ||
        die "Unable to create a private download directory."
    DOWNLOADED_ISO_PATH="$DOWNLOAD_DIR/windows.iso"
    chmod 0700 -- "$DOWNLOAD_DIR" ||
        die "Unable to secure the download directory."

    printf '%s\n' "${T[DOWNLOADING]}"
    if ! curl --fail --location --show-error --progress-bar \
        --connect-timeout 20 --max-time 0 --retry 2 --retry-delay 2 \
        --max-redirs 10 --proto '=https' --proto-redir '=https' --tlsv1.2 \
        --output "$DOWNLOADED_ISO_PATH" -- "$url"; then
        rm -rf -- "$DOWNLOAD_DIR"
        DOWNLOAD_DIR=""
        DOWNLOADED_ISO_PATH=""
        die "ISO download failed."
    fi

    [[ -s "$DOWNLOADED_ISO_PATH" ]] ||
        die "Downloaded ISO file is empty."

    ISO_PATH="$DOWNLOADED_ISO_PATH"
    ISO_BYTES="$(stat -c%s -- "$ISO_PATH")"
    printf 'Downloaded ISO size: %s bytes\n' "$ISO_BYTES"
}

# Ask the user to select a local ISO or download one from an HTTPS URL.
select_iso() {
    local home_dir="$HOME"
    local directory
    local file
    local choice
    local url

    if [[ -n "${SUDO_USER:-}" ]]; then
        home_dir="$(getent passwd "$SUDO_USER" | cut -d: -f6)"
    fi

    local -a iso_list=()

    for directory in \
        "$home_dir/Downloads" \
        "$home_dir/Stažené" \
        "$home_dir/Stiahnuté" \
        "$home_dir/Pobrane" \
        "$home_dir/Heruntergeladen"; do

        [[ -d "$directory" ]] || continue

        while IFS= read -r -d '' file; do
            iso_list+=("$file")
        done < <(
            find "$directory" -maxdepth 2 -type f -iname '*.iso' -print0 2>/dev/null
        )
    done

    local manual_choice download_choice
    manual_choice=$(( \${#iso_list[@]} + 1 ))
    download_choice=$(( \${#iso_list[@]} + 2 ))

    if (( \${#iso_list[@]} > 0 )); then
        printf '%b%s%b\n' "$CYAN" "\${T[SELECT_ISO]}" "$NC"

        local i
        for i in "\${!iso_list[@]}"; do
            printf '%d) %s (%s)\n' \
                "$((i + 1))" \
                "\${iso_list[$i]}" \
                "$(du -h "\${iso_list[$i]}" | cut -f1)"
        done
    else
        printf '%b%s%b\n' "$CYAN" "\${T[NO_ISO]}" "$NC"
    fi

    printf '%d) %s\n' "$manual_choice" "\${T[MANUAL_ISO]}"
    printf '%d) %s\n' "$download_choice" "\${T[DOWNLOAD_ISO]}"
    read -r -p "> " choice

    case "\${choice,,}" in
        d)
            read -r -e -p "\${T[ISO_URL]} " url
            download_iso "$url"
            return 0
            ;;
        *)
            if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice == download_choice )); then
                read -r -e -p "\${T[ISO_URL]} " url
                download_iso "$url"
                return 0
            elif [[ "$choice" =~ ^[0-9]+$ ]] && (( choice == manual_choice )); then
                read -r -e -p "\${T[NO_ISO]} " ISO_PATH
            elif [[ "$choice" =~ ^[0-9]+$ ]] &&
                 (( choice >= 1 && choice <= \${#iso_list[@]} )); then
                ISO_PATH="\${iso_list[$((choice - 1))]}"
            else
                die "\${T[CHOOSE]}"
            fi
            ;;
    esac

    ISO_PATH="${ISO_PATH%\"}"
    ISO_PATH="${ISO_PATH#\"}"
    ISO_PATH="${ISO_PATH%\'}"
    ISO_PATH="${ISO_PATH#\'}"

    ISO_PATH="$(realpath -e -- "$ISO_PATH" 2>/dev/null)" ||
        die "${T[BAD_ISO]}"

    [[ -f "$ISO_PATH" && -r "$ISO_PATH" ]] ||
        die "${T[BAD_ISO]}"

    ISO_BYTES="$(stat -c%s -- "$ISO_PATH")"
}

# Choose a disk-backed directory for the verified ISO copy.
# /tmp is often tmpfs (RAM), so a multi-gigabyte ISO can fill it.
# Prefer /var/tmp, fall back to /tmp when it is missing, read-only,
# or too small for the ISO.
verified_copy_dir() {
    local dir available
    for dir in /var/tmp /tmp; do
        [[ -d "$dir" && -w "$dir" ]] || continue
        available="$(df --output=avail -B1 -- "$dir" 2>/dev/null | tail -n 1 | tr -d '[:space:]')"
        [[ "$available" =~ ^[0-9]+$ ]] || continue
        if (( available >= ISO_BYTES )); then
            printf '%s\n' "$dir"
            return 0
        fi
    done
    return 1
}

# Show the ISO SHA-256 and compare it with --sha256 when it was given.
verify_iso_hash() {
    local actual source_path="$ISO_PATH"
    local verified_dir

    if [[ -z "$DOWNLOAD_DIR" ]]; then
        verified_dir="$(verified_copy_dir)" ||
            die "Not enough free space for a verified ISO copy (need $ISO_BYTES bytes)."
    fi

    if [[ -z "$DOWNLOAD_DIR" ]]; then
        VERIFIED_ISO_PATH="$(mktemp "$verified_dir/linwin_iso_verified.XXXXXX")" ||
            die "Unable to create a private verified copy of the ISO."
        chmod 0600 -- "$VERIFIED_ISO_PATH" ||
            die "Unable to secure the private verified ISO copy."
        cp -- "$source_path" "$VERIFIED_ISO_PATH" ||
            die "Unable to create a private verified copy of the ISO."
        ISO_PATH="$VERIFIED_ISO_PATH"
    fi
    ISO_BYTES="$(stat -c%s -- "$ISO_PATH")"

    printf '%s\n' "${T[HASHING]}"
    actual="$(sha256sum -- "$ISO_PATH" | awk '{print $1}')"

    printf 'ISO SHA-256: %s\n' "$actual"
    log "ISO $source_path sha256=$actual (private verified copy)"

    if [[ -n "$EXPECTED_SHA256" ]]; then
        [[ "$actual" == "$EXPECTED_SHA256" ]] || die "${T[HASH_BAD]}"
        printf '%b%s%b\n' "$GREEN" "${T[HASH_OK]}" "$NC"
    else
        printf '%b%s%b\n' "$YELLOW" "${T[HASH_NONE]}" "$NC"
    fi
}

# Discover removable USB devices that are safe and large enough.
discover_usb() {
    local device devices size

    USB_LIST=()

    devices="$(lsblk -dnpo NAME)" || die "${T[NO_USB]}"

    while IFS= read -r device; do
        [[ -n "$device" ]] || continue
        [[ "$(lsblk -dnro TRAN "$device")" == usb ]] || continue

        size="$(lsblk -dnbo SIZE "$device")" || continue

        if (( size < MIN_DISK_BYTES || size < ISO_BYTES + MARGIN_BYTES )); then
            printf 'USB rejected (too small for this ISO): %s\n' "$device" >&2
            continue
        fi

        if (( size > MAX_DISK_BYTES )); then
            printf 'USB rejected (larger than LINWIN_MAX_GIB, probably a data disk): %s\n' "$device" >&2
            continue
        fi

        if ! is_safe_target "$device"; then
            printf 'USB rejected: %s\n' "$device" >&2
            lsblk -o NAME,TYPE,RO,FSTYPE,MOUNTPOINTS "$device" >&2
            printf 'Root source: %s\n' "$(findmnt -nvro SOURCE /)" >&2
            continue
        fi

        USB_LIST+=("$device")
    done <<< "$devices"
}

# Display device details and obtain explicit destructive confirmation.
select_usb() {
    local i
    local device
    local choice
    local confirmation
    local expected

    discover_usb

    (( ${#USB_LIST[@]} > 0 )) || die "${T[NO_USB]}"

    printf '%b%s%b\n' "$CYAN" "${T[SELECT_USB]}" "$NC"

    for i in "${!USB_LIST[@]}"; do
        device="${USB_LIST[$i]}"

        printf '\n%d) %s\n' "$((i + 1))" "$device"

        lsblk -dn -o SIZE,MODEL,SERIAL,TRAN,RM "$device"
    done

    read -r -p "> " choice

    [[ "$choice" =~ ^[0-9]+$ ]] &&
        (( choice >= 1 && choice <= ${#USB_LIST[@]} )) ||
        die "${T[CHOOSE]}"

    TARGET_DEV="${USB_LIST[$((choice - 1))]}"
    TARGET_ID="$(disk_fingerprint "$TARGET_DEV")"

    printf '\n%b%s %s%b\n' \
        "$YELLOW$BOLD" \
        "${T[WARNING]}" \
        "$TARGET_DEV" \
        "$NC"

    lsblk -o NAME,SIZE,FSTYPE,LABEL,MODEL,SERIAL,TRAN,RM "$TARGET_DEV"

    # A dry run never writes, so it needs no destructive confirmation.
    if (( DRY_RUN )); then
        log "Dry run: target $TARGET_DEV selected: $TARGET_ID"
        return 0
    fi

    # The device name is part of the phrase, so it cannot be confirmed blindly.
    expected="${T[CONFIRM_WORD]} ${TARGET_DEV##*/}"

    read -r -p "${T[CONFIRM]} '$expected': " confirmation

    [[ "$confirmation" == "$expected" ]] ||
        die "${T[CANCEL]}"

    is_safe_target "$TARGET_DEV" || die "${T[UNSAFE]}"

    log "Target $TARGET_DEV confirmed: $TARGET_ID"
}

# Create the partition table and FAT32 filesystem.
prepare_usb() {
    local partition
    local i
    local -a partitions

    printf '%b%s%b\n' "$GREEN" "${T[STEP1]}" "$NC"

    # Last check before the destructive step: same safety rules, same physical disk.
    is_safe_target "$TARGET_DEV" || die "${T[UNSAFE]}"
    [[ "$(disk_fingerprint "$TARGET_DEV")" == "$TARGET_ID" ]] || die "${T[UNSAFE]}"

    log "Wiping $TARGET_DEV"

    wipefs -a "$TARGET_DEV" >/dev/null

    parted -s "$TARGET_DEV" mklabel gpt

    parted -s "$TARGET_DEV" \
        mkpart WINLINUX fat32 1MiB 100%

    parted -s "$TARGET_DEV" set 1 msftdata on

    if command -v partprobe >/dev/null 2>&1; then
        partprobe "$TARGET_DEV" || true
    fi

    if command -v udevadm >/dev/null 2>&1; then
        udevadm settle || true
    fi

    # Wait for exactly one partition node to appear.
    partition=""
    for i in {1..20}; do
        mapfile -t partitions < <(
            lsblk -lnpo NAME,TYPE "$TARGET_DEV" | awk '$2 == "part" { print $1 }'
        )
        if (( ${#partitions[@]} == 1 )) && is_block "${partitions[0]}"; then
            partition="${partitions[0]}"
            break
        fi
        sleep 0.5
    done

    is_block "$partition" || die "Unable to locate the USB partition."

    # A desktop automounter (udisks) may have mounted the new partition already.
    umount "$partition" 2>/dev/null || true

    mkfs.vfat -F 32 -n WINLINUX "$partition" >/dev/null

    PART_DEV="$partition"
}

# Validate the mounted ISO before anything is written to the USB.
validate_iso() {
    local wim="$MNT_ISO/sources/install.wim"
    local esd="$MNT_ISO/sources/install.esd"

    [[ -f "$wim" || -f "$esd" ]] ||
        die "${T[MISSING]}"

    if [[ -f "$esd" ]] &&
       (( $(stat -c%s "$esd") > FAT32_MAX_BYTES )); then
        die "${T[ESD_LARGE]}"
    fi

    [[ -d "$MNT_ISO/efi/boot" ]] ||
        die "ISO has no UEFI boot directory."

    if [[ -n "$(find "$MNT_ISO" -type l -print -quit)" ]]; then
        die "ISO contains symbolic links."
    fi

    if [[ -n "$(find "$MNT_ISO" -type f -size "+${FAT32_MAX_BYTES}c" \
            ! -path "$wim" -print -quit)" ]]; then
        die "ISO contains unsupported large files."
    fi
}

# Mount the prepared USB partition.
mount_devices() {
    printf '%b%s%b\n' "$GREEN" "${T[STEP2]}" "$NC"

    mount -t vfat -o nosuid,nodev,noexec "$PART_DEV" "$MNT_USB"
}

# Copy installation files and handle large Windows images.
copy_installation() {
    local wim="$MNT_ISO/sources/install.wim"
    local esd="$MNT_ISO/sources/install.esd"
    local wim_size

    [[ -f "$wim" || -f "$esd" ]] ||
        die "${T[MISSING]}"

    if [[ -f "$esd" ]] &&
       (( $(stat -c%s "$esd") > FAT32_MAX_BYTES )); then
        die "${T[ESD_LARGE]}"
    fi

    printf '%b%s%b\n' "$GREEN" "${T[STEP3]}" "$NC"

    rsync -rtvh --info=progress2 \
        --exclude='/sources/install.wim' \
        --exclude='/sources/install.esd' \
        "$MNT_ISO/" "$MNT_USB/"

    if [[ -f "$wim" ]]; then
        wim_size="$(stat -c%s "$wim")"

        if (( wim_size > FAT32_MAX_BYTES )); then
            printf '%s\n' "${T[SPLIT]}"

            wimlib-imagex split \
                "$wim" \
                "$MNT_USB/sources/install.swm" \
                3800
        else
            printf '%s\n' "${T[COPY_WIM]}"

            cp -- "$wim" "$MNT_USB/sources/install.wim"
        fi
    else
        printf '%s\n' "${T[COPY_ESD]}"

        cp -- "$esd" "$MNT_USB/sources/install.esd"
    fi
}

# Read everything back from the USB and compare it with the ISO.
verify_copy() {
    local wim="$MNT_ISO/sources/install.wim"
    local esd="$MNT_ISO/sources/install.esd"
    local usb_sources="$MNT_USB/sources"
    local differences

    printf '%b%s%b\n' "$GREEN" "${T[VERIFYING]}" "$NC"

    # Remount read-only and drop caches so the data comes from the device itself.
    sync
    umount "$MNT_USB"
    { printf 3 >/proc/sys/vm/drop_caches; } 2>/dev/null || true
    mount -t vfat -o ro,nosuid,nodev,noexec "$PART_DEV" "$MNT_USB"

    # --delete also reports files that exist on the USB but not in the ISO.
    differences="$(rsync -rnc --delete --itemize-changes \
        --exclude='/sources/install.wim' \
        --exclude='/sources/install.esd' \
        --exclude='/sources/install*.swm' \
        "$MNT_ISO/" "$MNT_USB/")"

    if [[ -n "$differences" ]]; then
        printf '%s\n' "$differences" >&2
        die "Verification failed: copied files differ from the ISO."
    fi

    if [[ -f "$wim" ]]; then
        if [[ -f "$usb_sources/install.swm" ]]; then
            wimlib-imagex verify "$usb_sources/install.swm" \
                --ref="$usb_sources/install*.swm" >/dev/null ||
                die "Verification failed: split install image is damaged."
        else
            cmp -s -- "$wim" "$usb_sources/install.wim" ||
                die "Verification failed: install.wim differs from the ISO."
        fi
    else
        cmp -s -- "$esd" "$usb_sources/install.esd" ||
            die "Verification failed: install.esd differs from the ISO."
    fi

    log "Verification passed"
}

# Main application entry point.
main() {
    [[ "$EUID" -eq 0 ]] || die "Run this script as root using sudo."

    # A destructive tool must never be driven by a pipe or an automated script.
    [[ -t 0 ]] || die "An interactive terminal is required."

    trap cleanup EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM

    clear 2>/dev/null || true  # Never fail the run just for clearing the screen.

    printf '%b%s%b\n' "$GREEN$BOLD" \
        "🎄 ================================= 🎄" "$NC"
    printf '%b%s%b\n' "$RED$BOLD" \
        "          🎅 $APP_NAME v$APP_VERSION 🎅" "$NC"
    printf '%b%s%b\n' "$CYAN$BOLD" \
        "       ❄️  CHRISTMAS EDITION  ❄️" "$NC"
    printf '%b%s%b\n' "$YELLOW" \
        "     🎁 Windows Installation USB Creator 🎁" "$NC"
    printf '%b%s%b\n' "$GREEN$BOLD" \
        "🎄 ================================= 🎄" "$NC"
    printf '\n'

    printf '%s\n' \
        "1) Čeština (CZ)" \
        "2) English (EN)" \
        "3) Polski (PL)" \
        "4) Deutsch (DE)" \
        "5) Slovenčina (SK)"

    read -r -p "> " language_choice

    case "$language_choice" in
        1) LANG_CODE="CZ" ;;
        2) LANG_CODE="EN" ;;
        3) LANG_CODE="PL" ;;
        4) LANG_CODE="DE" ;;
        5) LANG_CODE="SK" ;;
        *) LANG_CODE="EN" ;;
    esac

    load_language
    check_dependencies

    # Only one instance may touch disks at a time.
    exec 9>"$LOCK_FILE"
    flock -n 9 || die "${T[LOCKED]}"

    log "Linwin $APP_VERSION started (dry_run=$DRY_RUN)"

    printf '\n%b%s%b\n' "$CYAN" "${T[TITLE]}" "$NC"
    printf '%s\n' "${T[SEARCH_ISO]}"

    select_iso
    verify_iso_hash

    printf '\n%b%s%b\n' "$CYAN" "${T[SEARCH_USB]}" "$NC"

    select_usb

    MNT_ISO="$(mktemp -d /tmp/linwin_iso.XXXXXX)"
    MNT_USB="$(mktemp -d /tmp/linwin_usb.XXXXXX)"

    # Only mount the image as ISO 9660 or UDF to limit the kernel attack surface.
    mount -t udf,iso9660 -o loop,ro,nosuid,nodev,noexec "$ISO_PATH" "$MNT_ISO"

    validate_iso

    if (( DRY_RUN )); then
        log "Dry run completed for $TARGET_DEV; target USB was not changed"
        printf '\n%b%s%b\n' "$GREEN$BOLD" "${T[DRY_DONE]}" "$NC"
        return 0
    fi

    prepare_usb
    mount_devices
    copy_installation
    verify_copy

    printf '\n%b%s%b\n' "$YELLOW" "${T[SYNC]}" "$NC"

    sync

    log "Completed successfully on $TARGET_DEV"

    printf '\n%b%s%b\n' "$GREEN$BOLD" "${T[DONE]}" "$NC"
}

# Entry point. When the file is sourced (tests), only the functions are loaded.
entry() {
    # parse_args handles --help, --version and --diagnostics (in any
    # position) and exits before main() runs.
    parse_args "$@"
    main
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    entry "$@"
fi
