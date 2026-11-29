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
# Version: 1.3.1
#

set -Eeuo pipefail

readonly APP_NAME="Linwin"
readonly APP_VERSION="1.3.1"

readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly CYAN='\033[0;36m'
readonly BOLD='\033[1m'
readonly NC='\033[0m'

LANG_CODE="EN"
ISO_PATH=""
TARGET_DEV=""
MNT_ISO=""
MNT_USB=""

declare -A T

# Load translated interface strings.
load_language() {
    case "$LANG_CODE" in
        CZ)
            T[TITLE]="[◆] Tvorba instalačního USB Windows"
            T[SEARCH_ISO]="[↻] Hledám ISO soubory..."
            T[NO_ISO]="[?] Zadej cestu k ISO souboru:"
            T[SELECT_ISO]="[?] Vyber ISO soubor:"
            T[MANUAL_ISO]="Vlastní cesta"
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
            ;;
        SK)
            T[TITLE]="[◆] Vytvorenie instalacneho USB Windows"
            T[SEARCH_ISO]="[↻] Hladam ISO subory..."
            T[NO_ISO]="[?] Zadaj cestu k ISO suboru:"
            T[SELECT_ISO]="[?] Vyber ISO subor:"
            T[MANUAL_ISO]="Vlastna cesta"
            T[BAD_ISO]="[✗] ISO subor neexistuje alebo sa neda citat."
            T[SEARCH_USB]="[↻] Hladam USB disky..."
            T[NO_USB]="[✗] Nenaslo sa bezpecne USB zariadenie."
            T[SELECT_USB]="[→] Vyber cielovy USB disk:"
            T[WARNING]="[!] POZOR: VSETKY DATA BUDU VYMAZANE:"
            T[CONFIRM]="[?] Na potvrdenie napis PRESNE"
            T[CONFIRM_WORD]="ZMAZAT"
            T[CANCEL]="[✗] Operacia zrusena."
            T[UNSAFE]="[✗] Disk nie je bezpecnym cielom. Operacia zastavena."
            T[STEP1]="[↻] Vytvaram GPT a FAT32..."
            T[STEP2]="[↻] Pripajam ISO a USB..."
            T[STEP3]="[↻] Kopirujem instalacne subory..."
            T[SPLIT]="[↻] Rozdelujem velky install.wim..."
            T[COPY_WIM]="[↻] Kopirujem install.wim..."
            T[COPY_ESD]="[↻] Kopirujem install.esd..."
            T[ESD_LARGE]="[✗] install.esd je prilis velky pre FAT32."
            T[MISSING]="[✗] ISO neobsahuje install.wim ani install.esd."
            T[SYNC]="[↻] Synchronizujem data. Neodpajaj USB..."
            T[DONE]="[✓] Hotovo! USB je pripravene pre UEFI."
            T[FAILED]="[✗] Operacia zlyhala."
            T[ROOT]="[!] Spusti skript ako root pomocou sudo."
            T[DEPS]="[!] Chyba nastroj"
            T[INSTALL]="Nainstaluj: parted dosfstools wimtools rsync util-linux"
            T[CHOOSE]="[✗] Neplatna volba."
            T[CLEANUP]="[↻] Upratujem docasne miesta pripojenia..."
            ;;
        PL)
            T[TITLE]="[◆] Tworzenie instalacyjnego USB Windows"
            T[SEARCH_ISO]="[↻] Wyszukiwanie plikow ISO..."
            T[NO_ISO]="[?] Podaj sciezke do pliku ISO:"
            T[SELECT_ISO]="[?] Wybierz plik ISO:"
            T[MANUAL_ISO]="Wlasna sciezka"
            T[BAD_ISO]="[✗] Plik ISO nie istnieje lub jest nieczytelny."
            T[SEARCH_USB]="[↻] Wyszukiwanie dyskow USB..."
            T[NO_USB]="[✗] Nie znaleziono bezpiecznego urzadzenia USB."
            T[SELECT_USB]="[→] Wybierz dysk docelowy:"
            T[WARNING]="[!] UWAGA: WSZYSTKIE DANE ZOSTANA USUNIETE:"
            T[CONFIRM]="[?] Aby potwierdzic, wpisz DOKLADNIE"
            T[CONFIRM_WORD]="USUN"
            T[CANCEL]="[✗] Operacja anulowana."
            T[UNSAFE]="[✗] Dysk nie jest bezpiecznym celem. Operacja zatrzymana."
            T[STEP1]="[↻] Tworzenie GPT i FAT32..."
            T[STEP2]="[↻] Montowanie ISO i USB..."
            T[STEP3]="[↻] Kopiowanie plikow instalacyjnych..."
            T[SPLIT]="[↻] Dzielenie duzego install.wim..."
            T[COPY_WIM]="[↻] Kopiowanie install.wim..."
            T[COPY_ESD]="[↻] Kopiowanie install.esd..."
            T[ESD_LARGE]="[✗] install.esd jest zbyt duzy dla FAT32."
            T[MISSING]="[✗] ISO nie zawiera install.wim ani install.esd."
            T[SYNC]="[↻] Synchronizowanie danych. Nie odlaczaj USB..."
            T[DONE]="[✓] Gotowe! USB jest przygotowane dla UEFI."
            T[FAILED]="[✗] Operacja nie powiodla sie."
            T[ROOT]="[!] Uruchom skrypt jako root przez sudo."
            T[DEPS]="[!] Brakuje narzedzia"
            T[INSTALL]="Zainstaluj: parted dosfstools wimtools rsync util-linux"
            T[CHOOSE]="[✗] Nieprawidlowy wybor."
            T[CLEANUP]="[↻] Usuwanie tymczasowych punktow montowania..."
            ;;
        DE)
            T[TITLE]="[◆] Windows Installations-USB erstellen"
            T[SEARCH_ISO]="[↻] Suche nach ISO-Dateien..."
            T[NO_ISO]="[?] ISO-Dateipfad eingeben:"
            T[SELECT_ISO]="[?] ISO-Datei waehlen:"
            T[MANUAL_ISO]="Eigener Pfad"
            T[BAD_ISO]="[✗] ISO-Datei existiert nicht oder ist nicht lesbar."
            T[SEARCH_USB]="[↻] Suche USB-Laufwerke..."
            T[NO_USB]="[✗] Kein sicheres USB-Geraet gefunden."
            T[SELECT_USB]="[→] Ziellaufwerk waehlen:"
            T[WARNING]="[!] WARNUNG: ALLE DATEN WERDEN GELOESCHT:"
            T[CONFIRM]="[?] Zur Bestaetigung EXAKT eingeben"
            T[CONFIRM_WORD]="LOESCHEN"
            T[CANCEL]="[✗] Vorgang abgebrochen."
            T[UNSAFE]="[✗] Das Laufwerk ist kein sicheres Ziel. Vorgang gestoppt."
            T[STEP1]="[↻] GPT und FAT32 werden erstellt..."
            T[STEP2]="[↻] ISO und USB werden eingebunden..."
            T[STEP3]="[↻] Installationsdateien werden kopiert..."
            T[SPLIT]="[↻] Grosses install.wim wird geteilt..."
            T[COPY_WIM]="[↻] install.wim wird kopiert..."
            T[COPY_ESD]="[↻] install.esd wird kopiert..."
            T[ESD_LARGE]="[✗] install.esd ist zu gross fuer FAT32."
            T[MISSING]="[✗] ISO enthaelt weder install.wim noch install.esd."
            T[SYNC]="[↻] Daten werden synchronisiert. USB nicht entfernen..."
            T[DONE]="[✓] Fertig! USB ist fuer UEFI bereit."
            T[FAILED]="[✗] Vorgang fehlgeschlagen."
            T[ROOT]="[!] Skript als root mit sudo ausfuehren."
            T[DEPS]="[!] Werkzeug fehlt"
            T[INSTALL]="Installieren: parted dosfstools wimtools rsync util-linux"
            T[CHOOSE]="[✗] Ungueltige Auswahl."
            T[CLEANUP]="[↻] Temporäre Einhaengepunkte werden bereinigt..."
            ;;
        *)
            LANG_CODE="EN"
            T[TITLE]="[◆] Windows Installation USB Creator"
            T[SEARCH_ISO]="[↻] Searching for ISO files..."
            T[NO_ISO]="[?] Enter ISO file path:"
            T[SELECT_ISO]="[?] Select ISO file:"
            T[MANUAL_ISO]="Custom path"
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
            ;;
    esac
}

# Display a fatal error and stop execution.
die() {
    printf '%b%s%b\n' "$RED" "$1" "$NC" >&2
    exit 1
}

# Clean up temporary mount points on normal exit or failure.
cleanup() {
    local status=$?
    trap - EXIT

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
        printf '%b%s%b\n' "$RED" "${T[FAILED]:-Operation failed.}" "$NC" >&2
    fi

    exit "$status"
}

# Check required system utilities.
check_dependencies() {
    local cmd

    for cmd in parted mkfs.vfat wimlib-imagex rsync wipefs \
        lsblk findmnt mount umount stat awk sed sort du \
        getent readlink realpath; do

        command -v "$cmd" >/dev/null 2>&1 ||
            die "${T[DEPS]}: $cmd. ${T[INSTALL]}"
    done
}

# Reject uncertain root ancestry and active or complex target devices.
is_safe_target() {
    local disk="$1" root_source ancestors inventory node kind mounts
    [[ -b "$disk" ]] || return 1
    [[ "$(lsblk -dnro TYPE "$disk")" == disk ]] || return 1
    [[ "$(lsblk -dnro RO "$disk")" == 0 ]] || return 1
    [[ "$(lsblk -dnro TRAN "$disk")" == usb ]] || return 1
    root_source="$(findmnt -nro SOURCE /)" || return 1
    [[ -b "$root_source" ]] || { printf 'Cannot verify root block device: %s\n' "$root_source" >&2; return 1; }
    ancestors="$(lsblk -snrpo NAME,TYPE "$root_source")" || return 1
    [[ -n "$ancestors" ]] || return 1
    local physical=0
    while read -r node kind; do
        [[ -b "$node" ]] || return 1
        [[ "$(readlink -f "$node")" != "$(readlink -f "$disk")" ]] || return 1
        if [[ "$kind" == disk ]]; then physical=1; fi
    done <<< "$ancestors"
    (( physical == 1 )) || return 1
    inventory="$(lsblk -nrpo NAME,TYPE "$disk")" || return 1
    [[ -n "$inventory" ]] || return 1
    while read -r node kind; do
        [[ "$kind" == disk || "$kind" == part ]] || return 1
        [[ -b "$node" ]] || return 1
        mounts="$(lsblk -dnro MOUNTPOINTS "$node")" || return 1
        [[ -z "$mounts" ]] || { printf 'Mounted or active device: %s\n' "$node" >&2; return 1; }
        local sys holders
        sys="$(lsblk -dnro KNAME "$node")" || return 1
        [[ -d "/sys/class/block/$sys/holders" ]] || return 1
        holders="$(find "/sys/class/block/$sys/holders" -mindepth 1 -maxdepth 1 -print)" || return 1
        [[ -z "$holders" ]] || { printf 'Active block device holders: %s\n' "$node" >&2; return 1; }
        local fs
        fs="$(lsblk -dnro FSTYPE "$node")" || return 1
        case "$fs" in swap|LVM2_member|linux_raid_member|crypto_LUKS|zfs_member|bcache) return 1 ;; esac
    done <<< "$inventory"
    return 0
}

# Ask the user to select an ISO image.
select_iso() {
    local home_dir="$HOME"
    local directory
    local file
    local choice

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

    if (( ${#iso_list[@]} == 0 )); then
        read -r -e -p "${T[NO_ISO]} " ISO_PATH
    else
        printf '%b%s%b\n' "$CYAN" "${T[SELECT_ISO]}" "$NC"

        local i

        for i in "${!iso_list[@]}"; do
            printf '%d) %s (%s)\n' \
                "$((i + 1))" \
                "${iso_list[$i]}" \
                "$(du -h "${iso_list[$i]}" | cut -f1)"
        done

        printf '0) %s\n' "${T[MANUAL_ISO]}"

        read -r -p "> " choice

        if [[ "$choice" == "0" ]]; then
            read -r -e -p "${T[NO_ISO]} " ISO_PATH
        elif [[ "$choice" =~ ^[0-9]+$ ]] &&
             (( choice >= 1 && choice <= ${#iso_list[@]} )); then
            ISO_PATH="${iso_list[$((choice - 1))]}"
        else
            die "${T[CHOOSE]}"
        fi
    fi

    ISO_PATH="${ISO_PATH%\"}"
    ISO_PATH="${ISO_PATH#\"}"
    ISO_PATH="${ISO_PATH%\'}"
    ISO_PATH="${ISO_PATH#\'}"

    ISO_PATH="$(realpath -e -- "$ISO_PATH" 2>/dev/null)" ||
        die "${T[BAD_ISO]}"

    [[ -f "$ISO_PATH" && -r "$ISO_PATH" ]] ||
        die "${T[BAD_ISO]}"
}

# Discover removable USB devices.
discover_usb() {
    local device devices

    USB_LIST=()

    devices="$(lsblk -dnpo NAME)" || die "${T[NO_USB]}"

    while IFS= read -r device; do
        [[ -n "$device" ]] || continue
        [[ "$(lsblk -dnro TRAN "$device")" == usb ]] || continue
        if ! is_safe_target "$device"; then
            printf 'USB rejected: %s\n' "$device" >&2
            lsblk -o NAME,TYPE,RO,FSTYPE,MOUNTPOINTS "$device" >&2
            printf 'Root source: %s\n' "$(findmnt -nro SOURCE /)" >&2
            continue
        fi
        USB_LIST+=("$device")
    done <<< "$devices"
}

# Display device details and obtain explicit destructive confirmation.
select_usb() {
    local i
    local device

    discover_usb

    (( ${#USB_LIST[@]} > 0 )) || die "${T[NO_USB]}"

    printf '%b%s%b\n' "$CYAN" "${T[SELECT_USB]}" "$NC"

    for i in "${!USB_LIST[@]}"; do
        device="${USB_LIST[$i]}"

        printf '\n%d) %s\n' "$((i + 1))" "$device"

        lsblk -dn -o SIZE,MODEL,SERIAL,TRAN,RM "$device"
    done

    local choice

    read -r -p "> " choice

    [[ "$choice" =~ ^[0-9]+$ ]] &&
        (( choice >= 1 && choice <= ${#USB_LIST[@]} )) ||
        die "${T[CHOOSE]}"

    TARGET_DEV="${USB_LIST[$((choice - 1))]}"

    printf '\n%b%s %s%b\n' \
        "$YELLOW$BOLD" \
        "${T[WARNING]}" \
        "$TARGET_DEV" \
        "$NC"

    lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN,RM "$TARGET_DEV"

    read -r -p "${T[CONFIRM]} '${T[CONFIRM_WORD]}': " confirmation

    [[ "$confirmation" == "${T[CONFIRM_WORD]}" ]] ||
        die "${T[CANCEL]}"

    is_safe_target "$TARGET_DEV" || die "${T[UNSAFE]}"
}

# Create the partition table and FAT32 filesystem.
prepare_usb() {
    local partition

    printf '%b%s%b\n' "$GREEN" "${T[STEP1]}" "$NC"

    is_safe_target "$TARGET_DEV" || die "${T[UNSAFE]}"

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

    partition="$(lsblk -lnpo NAME "$TARGET_DEV" | sed -n '2p')"

    [[ -b "$partition" ]] || die "Unable to locate the USB partition."

    mkfs.vfat -F 32 -n WINLINUX "$partition" >/dev/null

    PART_DEV="$partition"
}

# Mount the ISO and the prepared USB partition.
mount_devices() {
    printf '%b%s%b\n' "$GREEN" "${T[STEP2]}" "$NC"

    mount "$PART_DEV" "$MNT_USB"
}

# Copy installation files and handle large Windows images.
copy_installation() {
    local wim="$MNT_ISO/sources/install.wim"
    local esd="$MNT_ISO/sources/install.esd"
    local wim_size

    [[ -f "$wim" || -f "$esd" ]] ||
        die "${T[MISSING]}"

    if [[ -f "$esd" ]] &&
       (( $(stat -c%s "$esd") > 4000000000 )); then
        die "${T[ESD_LARGE]}"
    fi

    printf '%b%s%b\n' "$GREEN" "${T[STEP3]}" "$NC"

    rsync -rtvh --info=progress2 \
        --exclude='/sources/install.wim' \
        --exclude='/sources/install.esd' \
        "$MNT_ISO/" "$MNT_USB/"

    if [[ -f "$wim" ]]; then
        wim_size="$(stat -c%s "$wim")"

        if (( wim_size > 4000000000 )); then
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

# Main application entry point.
main() {
    [[ "$EUID" -eq 0 ]] || die "Run this script as root using sudo."

    clear

    printf '%b%s%b\n' "$CYAN$BOLD" \
        "◆ $APP_NAME v$APP_VERSION" "$NC"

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

    printf '\n%b%s%b\n' "$CYAN" "${T[TITLE]}" "$NC"
    printf '%s\n' "${T[SEARCH_ISO]}"

    select_iso

    printf '\n%b%s%b\n' "$CYAN" "${T[SEARCH_USB]}" "$NC"

    select_usb

    MNT_ISO="$(mktemp -d /tmp/linwin_iso.XXXXXX)"
    MNT_USB="$(mktemp -d /tmp/linwin_usb.XXXXXX)"

    trap cleanup EXIT

    mount -o loop,ro,nosuid,nodev,noexec "$ISO_PATH" "$MNT_ISO"
    [[ -f "$MNT_ISO/sources/install.wim" || -f "$MNT_ISO/sources/install.esd" ]] || die "${T[MISSING]}"
    if [[ -f "$MNT_ISO/sources/install.esd" ]] && (( $(stat -c%s "$MNT_ISO/sources/install.esd") > 4000000000 )); then
        die "${T[ESD_LARGE]}"
    fi
    prepare_usb
    mount_devices
    copy_installation

    printf '\n%b%s%b\n' "$YELLOW" "${T[SYNC]}" "$NC"

    sync

    printf '\n%b%s%b\n' "$GREEN$BOLD" "${T[DONE]}" "$NC"
}

# Read-only diagnostics are available without root privileges.
case "${1:-}" in
    --version) printf '%s\n' "$APP_VERSION"; exit 0 ;;
    --diagnostics)
        [[ $# -eq 1 ]] || exit 2
        helper_dir="$(dirname "$(realpath "${BASH_SOURCE[0]}")")"
        if [[ "$helper_dir" == /usr/bin ]]; then
            helper_dir=/usr/share/linwin
        fi
        exec perl "$helper_dir/scripts/diagnostics.pl"
        ;;
esac
main "$@"
