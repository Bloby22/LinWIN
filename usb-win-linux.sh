#!/usr/bin/env bash
set -euo pipefail

# Terminal output colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# 1. Check for root privileges
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}Chyba / Error: Spusť skript jako root (použij sudo) / Run as root (use sudo).${NC}"
   exit 1
fi

# 2. Language selection (CZ / EN)
clear
echo -e "${CYAN}${BOLD}=== Custom WoeUSB Universal ===${NC}"
echo "Vyber jazyk / Select language:"
echo "  1) Čeština (CZ)"
echo "  2) English (EN)"
read -p "Volba / Choice [1-2]: " LANG_CHOICE

if [[ "$LANG_CHOICE" == "2" ]]; then
    LANG_CODE="EN"
else
    LANG_CODE="CZ"
fi

# UI localization dictionary
if [[ "$LANG_CODE" == "CZ" ]]; then
    T_MISSING_DEPS="Chybí potřebné nástroje:"
    T_ASK_INSTALL="Chceš je nyní automaticky nainstalovat? [a/N]: "
    T_INSTALL_FAIL="Instalace selhala nebo nebyl rozpoznán správce balíčků. Nainstaluj ručně: parted dosfstools wimtools rsync"
    T_SEARCH_ISO="Hledám ISO soubory v uživatelských složkách..."
    T_NO_ISO="Nebyly nalezeny žádné .iso soubory. Zadej cestu ručně:"
    T_SELECT_ISO="Vyber ISO soubor ze seznamu (nebo zadej 0 pro vlastní cestu):"
    T_MANUAL_ISO="Zadej celou cestu k .iso souboru (můžeš ho sem i přetáhnout myší): "
    T_ERR_FILE="Chyba: Soubor neexistuje!"
    T_SEARCH_USB="Hledám připojené USB disky..."
    T_NO_USB="Nebyl nalezen žádný vyměnitelný USB disk! Připoj flashku a spusť skript znovu."
    T_SELECT_USB="Vyber cílový USB disk (POZOR: Všechna data na něm budou smazána!):"
    T_INVALID="Neplatná volba!"
    T_WARN="VAROVÁNÍ: Všechna data na disku"
    T_WARN2="budou nenávratně SMAZÁNA!"
    T_CONFIRM_PROMPT="Napiš 'ANO' pro potvrzení: "
    T_CONFIRM_WORD="ANO"
    T_ABORT="Akce zrušena."
    T_STEP1="[1/5] Odpojuji oddíly na"
    T_STEP2="[2/5] Formátuji disk (GPT + FAT32)..."
    T_STEP3="[3/5] Připojuji ISO obraz a USB disk..."
    T_STEP4="[4/5] Kopíruji instalační soubory (může to chvíli trvat)..."
    T_STEP5="[5/5] Zpracovávám sources/install.wim..."
    T_SPLIT="Soubor install.wim je větší než 4 GB, rozděluji ho na části (install.swm)..."
    T_COPY_WIM="Kopíruji install.wim..."
    T_COPY_ESD="Nalezen install.esd, kopíruji přímo..."
    T_SYNC="Synchronizuji data na disk, neodpojuj USB..."
    T_DONE="Hotovo! Bootovací USB je připraveno k použití."
    T_CLEANUP="Uklízím dočasné přípojné body..."
else
    T_MISSING_DEPS="Missing required tools:"
    T_ASK_INSTALL="Do you want to install them automatically now? [y/N]: "
    T_INSTALL_FAIL="Installation failed or unsupported package manager. Install manually: parted dosfstools wimtools rsync"
    T_SEARCH_ISO="Searching for ISO files in user folders..."
    T_NO_ISO="No .iso files found automatically. Enter path manually:"
    T_SELECT_ISO="Select an ISO file (or enter 0 for custom path):"
    T_MANUAL_ISO="Enter full path to .iso file (or drag & drop here): "
    T_ERR_FILE="Error: File does not exist!"
    T_SEARCH_USB="Scanning for connected USB drives..."
    T_NO_USB="No removable USB drives found! Plug in a USB drive and try again."
    T_SELECT_USB="Select target USB drive (WARNING: All data will be erased!):"
    T_INVALID="Invalid choice!"
    T_WARN="WARNING: All data on"
    T_WARN2="will be permanently ERASED!"
    T_CONFIRM_PROMPT="Type 'YES' to confirm: "
    T_CONFIRM_WORD="YES"
    T_ABORT="Operation cancelled."
    T_STEP1="[1/5] Unmounting partitions on"
    T_STEP2="[2/5] Formatting drive (GPT + FAT32)..."
    T_STEP3="[3/5] Mounting ISO image and USB drive..."
    T_STEP4="[4/5] Copying installation files (this may take a while)..."
    T_STEP5="[5/5] Processing sources/install.wim..."
    T_SPLIT="install.wim is larger than 4 GB, splitting into install.swm files..."
    T_COPY_WIM="Copying install.wim..."
    T_COPY_ESD="Found install.esd, copying directly..."
    T_SYNC="Syncing data to drive, do not unplug the USB..."
    T_DONE="Done! Bootable USB is ready."
    T_CLEANUP="Cleaning up temporary mount points..."
fi

# 3. Check and optionally install missing dependencies
DEPS=("parted" "mkfs.vfat" "wimlib-imagex" "rsync" "wipefs" "lsblk")
MISSING=()
for cmd in "${DEPS[@]}"; do
    if ! command -v "$cmd" &> /dev/null; then
        MISSING+=("$cmd")
    fi
done

if [[ ${#MISSING[@]} -gt 0 ]]; then
    echo -e "${YELLOW}$T_MISSING_DEPS ${MISSING[*]}${NC}"
    read -p "$T_ASK_INSTALL" INST_ANS
    if [[ "$INST_ANS" =~ ^[aAyY]$ ]]; then
        if command -v apt-get &> /dev/null; then
            apt-get update && apt-get install -y parted dosfstools wimtools rsync util-linux
        elif command -v dnf &> /dev/null; then
            dnf install -y parted dosfstools wimlib-utils rsync util-linux
        elif command -v pacman &> /dev/null; then
            pacman -Sy --noconfirm parted dosfstools wimlib rsync util-linux
        else
            echo -e "${RED}$T_INSTALL_FAIL${NC}"
            exit 1
        fi
    else
        echo -e "${RED}$T_INSTALL_FAIL${NC}"
        exit 1
    fi
fi

# 4. Dynamically resolve the invoking user's home and localized Downloads directory
REAL_USER="${SUDO_USER:-$USER}"
USER_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)

# Query XDG user-dirs for the localized Downloads folder (if available)
XDG_DOWNLOAD=""
if command -v xdg-user-dir &> /dev/null && [[ "$REAL_USER" != "root" ]]; then
    XDG_DOWNLOAD=$(su - "$REAL_USER" -c 'xdg-user-dir DOWNLOAD' 2>/dev/null || true)
fi

# Build an array of existing directories to scan for ISO images
SEARCH_DIRS=()
for dir in "$XDG_DOWNLOAD" "$USER_HOME/Stažené" "$USER_HOME/Downloads" "$USER_HOME/Plocha" "$USER_HOME/Desktop" "$USER_HOME" "$(pwd)"; do
    if [[ -n "$dir" && -d "$dir" ]]; then
        SEARCH_DIRS+=("$dir")
    fi
done

echo -e "\n${CYAN}$T_SEARCH_ISO${NC}"
mapfile -t ISO_LIST < <(find "${SEARCH_DIRS[@]}" -maxdepth 2 -type f -iname "*.iso" 2>/dev/null | sort -u)

ISO_PATH=""
if [[ ${#ISO_LIST[@]} -eq 0 ]]; then
    echo -e "${YELLOW}$T_NO_ISO${NC}"
    read -e -p "$T_MANUAL_ISO" ISO_PATH
else
    echo -e "${BOLD}$T_SELECT_ISO${NC}"
    echo "  0) [Zadat vlastní cestu / Custom path]"
    for i in "${!ISO_LIST[@]}"; do
        SIZE=$(du -h "${ISO_LIST[$i]}" | cut -f1)
        echo "  $((i+1))) ${ISO_LIST[$i]} ($SIZE)"
    done
    read -p "> " ISO_CHOICE
    if [[ "$ISO_CHOICE" == "0" ]]; then
        read -e -p "$T_MANUAL_ISO" ISO_PATH
    elif [[ "$ISO_CHOICE" =~ ^[0-9]+$ ]] && (( ISO_CHOICE >= 1 && ISO_CHOICE <= ${#ISO_LIST[@]} )); then
        ISO_PATH="${ISO_LIST[$((ISO_CHOICE-1))]}"
    else
        echo -e "${RED}$T_INVALID${NC}"
        exit 1
    fi
fi

# Strip surrounding quotes in case the file was dragged & dropped into the terminal
ISO_PATH="${ISO_PATH%\"}"
ISO_PATH="${ISO_PATH#\"}"
ISO_PATH="${ISO_PATH%\'}"
ISO_PATH="${ISO_PATH#\'}"

if [[ ! -f "$ISO_PATH" ]]; then
    echo -e "${RED}$T_ERR_FILE ($ISO_PATH)${NC}"
    exit 1
fi

# 5. Detect connected removable/USB drives safely
echo -e "\n${CYAN}$T_SEARCH_USB${NC}"
USB_LIST=()
while IFS= read -r line; do
    eval "$line"
    if [[ "${TRAN:-}" == "usb" || "${RM:-}" == "1" ]]; then
        USB_LIST+=("$NAME (${SIZE:-?} - ${MODEL:-USB})")
    fi
done < <(lsblk -dPpno NAME,SIZE,MODEL,TRAN,RM)

if [[ ${#USB_LIST[@]} -eq 0 ]]; then
    echo -e "${RED}$T_NO_USB${NC}"
    exit 1
fi

echo -e "${BOLD}$T_SELECT_USB${NC}"
for i in "${!USB_LIST[@]}"; do
    echo "  $((i+1))) ${USB_LIST[$i]}"
done

read -p "> " USB_CHOICE
if [[ "$USB_CHOICE" =~ ^[0-9]+$ ]] && (( USB_CHOICE >= 1 && USB_CHOICE <= ${#USB_LIST[@]} )); then
    TARGET_DEV=$(echo "${USB_LIST[$((USB_CHOICE-1))]}" | awk '{print $1}')
else
    echo -e "${RED}$T_INVALID${NC}"
    exit 1
fi

# 6. Final destructive action confirmation
echo -e "\n${YELLOW}${BOLD}$T_WARN $TARGET_DEV $T_WARN2${NC}"
read -p "$T_CONFIRM_PROMPT" CONFIRM
if [[ "$CONFIRM" != "$T_CONFIRM_WORD" ]]; then
    echo "$T_ABORT"
    exit 0
fi

# Create temporary mount points and register cleanup trap
MNT_ISO=$(mktemp -d /tmp/woe_iso.XXXXXX)
MNT_USB=$(mktemp -d /tmp/woe_usb.XXXXXX)

cleanup() {
    echo -e "\n${YELLOW}$T_CLEANUP${NC}"
    sync
    umount -l "$MNT_ISO" 2>/dev/null || true
    umount -l "$MNT_USB" 2>/dev/null || true
    rmdir "$MNT_ISO" "$MNT_USB" 2>/dev/null || true
}
trap cleanup EXIT

# 7. Partition, format, and copy installation files
echo -e "\n${GREEN}$T_STEP1 $TARGET_DEV...${NC}"
umount "${TARGET_DEV}"* 2>/dev/null || true

echo -e "${GREEN}$T_STEP2${NC}"
wipefs -a "$TARGET_DEV" >/dev/null
parted -s "$TARGET_DEV" mklabel gpt
parted -s "$TARGET_DEV" mkpart "WIN_USB" fat32 1MiB 100%
parted -s "$TARGET_DEV" set 1 msftdata on

# Wait briefly for the kernel to register the new partition table
sleep 1
PART_DEV=$(lsblk -lnpo NAME "$TARGET_DEV" | sed -n '2p')
mkfs.vfat -F 32 -n "WIN_BOOT" "$PART_DEV" >/dev/null

echo -e "${GREEN}$T_STEP3${NC}"
mount -o loop,ro "$ISO_PATH" "$MNT_ISO"
mount "$PART_DEV" "$MNT_USB"

echo -e "${GREEN}$T_STEP4${NC}"
# Use -rltDh instead of -a to avoid chown/chmod warnings on FAT32 filesystems
rsync -rltDh --info=progress2 --exclude="sources/install.wim" "$MNT_ISO/" "$MNT_USB/"

echo -e "${GREEN}$T_STEP5${NC}"
if [[ -f "$MNT_ISO/sources/install.wim" ]]; then
    WIM_SIZE=$(stat -c%s "$MNT_ISO/sources/install.wim")
    # Split install.wim if it exceeds the 4 GiB FAT32 file size limit
    if (( WIM_SIZE > 4000000000 )); then
        echo "$T_SPLIT"
        wimlib-imagex split "$MNT_ISO/sources/install.wim" "$MNT_USB/sources/install.swm" 3800
    else
        echo "$T_COPY_WIM"
        cp "$MNT_ISO/sources/install.wim" "$MNT_USB/sources/install.wim"
    fi
elif [[ -f "$MNT_ISO/sources/install.esd" ]]; then
    echo "$T_COPY_ESD"
    cp "$MNT_ISO/sources/install.esd" "$MNT_USB/sources/install.esd"
fi

echo -e "${YELLOW}$T_SYNC${NC}"
sync
echo -e "${GREEN}${BOLD}$T_DONE${NC}"
