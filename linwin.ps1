# Linwin - Windows Installation USB Creator
# License: MIT
# Windows backend, version 1.3.1
#Requires -Version 5.1

param(
    [switch]$Version,
    [switch]$Diagnostics
)

$ErrorActionPreference = 'Stop'

if ($Version) {
    '1.3.1'
    return
}

if ($Diagnostics) {
    Get-Disk | Select-Object Number, FriendlyName, BusType, Size, IsBoot, IsSystem
    return
}

if ($env:OS -ne 'Windows_NT') {
    throw 'Windows is required.'
}

$principal = New-Object Security.Principal.WindowsPrincipal(
    [Security.Principal.WindowsIdentity]::GetCurrent()
)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run PowerShell as Administrator.'
}

# ---------------------------------------------------------------------------
# Lokalizace
# ---------------------------------------------------------------------------
$languages = @{
    CZ = @{
        TITLE        = '[◆] Tvorba instalačního USB Windows'
        NO_ISO       = '[?] Zadej cestu k ISO souboru:'
        SELECT_USB   = '[→] Vyber cílový USB disk:'
        NO_USB       = '[✗] Nebylo nalezeno bezpečné USB zařízení.'
        WARNING      = '[!] VAROVÁNÍ: VŠECHNA DATA BUDOU SMAZÁNA:'
        CONFIRM      = '[?] Pro potvrzení napiš PŘESNĚ'
        CONFIRM_WORD = 'SMAZAT'
        CANCEL       = '[✗] Operace zrušena.'
        UNSAFE       = '[✗] Disk není bezpečný cíl. Operace zastavena.'
        STEP1        = '[↻] Vytvářím GPT a FAT32...'
        STEP3        = '[↻] Kopíruji instalační soubory...'
        SPLIT        = '[↻] Rozděluji velký install.wim...'
        DONE         = '[✓] Hotovo! USB je připravené pro UEFI.'
        FAILED       = '[✗] Operace selhala.'
        CHOOSE       = '[✗] Neplatná volba.'
        BAD_ISO      = '[✗] ISO soubor neexistuje nebo není čitelný.'
        MISSING      = '[✗] ISO neobsahuje install.wim ani install.esd.'
        ESD_LARGE    = '[✗] install.esd je příliš velký pro FAT32.'
    }
    SK = @{
        TITLE        = '[◆] Vytvorenie instalacneho USB Windows'
        NO_ISO       = '[?] Zadaj cestu k ISO suboru:'
        SELECT_USB   = '[→] Vyber cielovy USB disk:'
        NO_USB       = '[✗] Nenaslo sa bezpecne USB zariadenie.'
        WARNING      = '[!] POZOR: VSETKY DATA BUDU VYMAZANE:'
        CONFIRM      = '[?] Na potvrdenie napis PRESNE'
        CONFIRM_WORD = 'ZMAZAT'
        CANCEL       = '[✗] Operacia zrusena.'
        UNSAFE       = '[✗] Disk nie je bezpecnym cielom. Operacia zastavena.'
        STEP1        = '[↻] Vytvaram GPT a FAT32...'
        STEP3        = '[↻] Kopirujem instalacne subory...'
        SPLIT        = '[↻] Rozdelujem velky install.wim...'
        DONE         = '[✓] Hotovo! USB je pripravene pre UEFI.'
        FAILED       = '[✗] Operacia zlyhala.'
        CHOOSE       = '[✗] Neplatna volba.'
        BAD_ISO      = '[✗] ISO subor neexistuje alebo sa neda citat.'
        MISSING      = '[✗] ISO neobsahuje install.wim ani install.esd.'
        ESD_LARGE    = '[✗] install.esd je prilis velky pre FAT32.'
    }
    PL = @{
        TITLE        = '[◆] Tworzenie instalacyjnego USB Windows'
        NO_ISO       = '[?] Podaj sciezke do pliku ISO:'
        SELECT_USB   = '[→] Wybierz dysk docelowy:'
        NO_USB       = '[✗] Nie znaleziono bezpiecznego urzadzenia USB.'
        WARNING      = '[!] UWAGA: WSZYSTKIE DANE ZOSTANA USUNIETE:'
        CONFIRM      = '[?] Aby potwierdzic, wpisz DOKLADNIE'
        CONFIRM_WORD = 'USUN'
        CANCEL       = '[✗] Operacja anulowana.'
        UNSAFE       = '[✗] Dysk nie jest bezpiecznym celem. Operacja zatrzymana.'
        STEP1        = '[↻] Tworzenie GPT i FAT32...'
        STEP3        = '[↻] Kopiowanie plikow instalacyjnych...'
        SPLIT        = '[↻] Dzielenie duzego install.wim...'
        DONE         = '[✓] Gotowe! USB jest przygotowane dla UEFI.'
        FAILED       = '[✗] Operacja nie powiodla sie.'
        CHOOSE       = '[✗] Nieprawidlowy wybor.'
        BAD_ISO      = '[✗] Plik ISO nie istnieje lub jest nieczytelny.'
        MISSING      = '[✗] ISO nie zawiera install.wim ani install.esd.'
        ESD_LARGE    = '[✗] install.esd jest zbyt duzy dla FAT32.'
    }
    DE = @{
        TITLE        = '[◆] Windows Installations-USB erstellen'
        NO_ISO       = '[?] ISO-Dateipfad eingeben:'
        SELECT_USB   = '[→] Ziellaufwerk waehlen:'
        NO_USB       = '[✗] Kein sicheres USB-Geraet gefunden.'
        WARNING      = '[!] WARNUNG: ALLE DATEN WERDEN GELOESCHT:'
        CONFIRM      = '[?] Zur Bestaetigung EXAKT eingeben'
        CONFIRM_WORD = 'LOESCHEN'
        CANCEL       = '[✗] Vorgang abgebrochen.'
        UNSAFE       = '[✗] Das Laufwerk ist kein sicheres Ziel. Vorgang gestoppt.'
        STEP1        = '[↻] GPT und FAT32 werden erstellt...'
        STEP3        = '[↻] Installationsdateien werden kopiert...'
        SPLIT        = '[↻] Grosses install.wim wird geteilt...'
        DONE         = '[✓] Fertig! USB ist fuer UEFI bereit.'
        FAILED       = '[✗] Vorgang fehlgeschlagen.'
        CHOOSE       = '[✗] Ungueltige Auswahl.'
        BAD_ISO      = '[✗] ISO-Datei existiert nicht oder ist nicht lesbar.'
        MISSING      = '[✗] ISO enthaelt weder install.wim noch install.esd.'
        ESD_LARGE    = '[✗] install.esd ist zu gross fuer FAT32.'
    }
    EN = @{
        TITLE        = '[◆] Windows Installation USB Creator'
        NO_ISO       = '[?] Enter ISO file path:'
        SELECT_USB   = '[→] Select target USB drive:'
        NO_USB       = '[✗] No safe USB device found.'
        WARNING      = '[!] WARNING: ALL DATA WILL BE ERASED:'
        CONFIRM      = '[?] To confirm, type EXACTLY'
        CONFIRM_WORD = 'ERASE'
        CANCEL       = '[✗] Operation cancelled.'
        UNSAFE       = '[✗] Drive is not a safe target. Operation stopped.'
        STEP1        = '[↻] Creating GPT and FAT32...'
        STEP3        = '[↻] Copying installation files...'
        SPLIT        = '[↻] Splitting large install.wim...'
        DONE         = '[✓] Done! USB is ready for UEFI.'
        FAILED       = '[✗] Operation failed.'
        CHOOSE       = '[✗] Invalid choice.'
        BAD_ISO      = '[✗] ISO file does not exist or is unreadable.'
        MISSING      = '[✗] ISO contains neither install.wim nor install.esd.'
        ESD_LARGE    = '[✗] install.esd is too large for FAT32.'
    }
}

# ---------------------------------------------------------------------------
# Výběr jazyka
# ---------------------------------------------------------------------------
Write-Host '◆ Linwin v1.3.1' -ForegroundColor Cyan
Write-Host '1) Čeština (CZ)  2) English (EN)  3) Polski (PL)  4) Deutsch (DE)  5) Slovenčina (SK)'

$lang = switch (Read-Host '>') {
    '1'     { 'CZ' }
    '3'     { 'PL' }
    '4'     { 'DE' }
    '5'     { 'SK' }
    default { 'EN' }
}
$t = $languages[$lang]
Write-Host $t.TITLE

$mountedHere = $false
$iso = $null

# ---------------------------------------------------------------------------
# Pomocné funkce
# ---------------------------------------------------------------------------
function Test-Target($disk) {
    return (
        $null -ne $disk -and
        $disk.BusType -eq 'USB' -and
        -not $disk.IsBoot -and
        -not $disk.IsSystem -and
        -not $disk.IsReadOnly -and
        -not $disk.IsOffline -and
        $disk.UniqueId -and
        $disk.Size -ge 8GB
    )
}

# ---------------------------------------------------------------------------
# Hlavní logika
# ---------------------------------------------------------------------------
try {
    # --- ISO ---------------------------------------------------------------
    $iso = Get-Item -LiteralPath ((Read-Host $t.NO_ISO).Trim('"'))

    if ($iso.PSIsContainer -or
        $iso.Extension -ne '.iso' -or
        $iso.FullName -notmatch '^[A-Za-z]:\\') {
        throw $t.BAD_ISO
    }

    $sourcePartition = Get-Partition -DriveLetter $iso.FullName.Substring(0, 1)
    $image = Get-DiskImage -ImagePath $iso.FullName

    if (-not $image.Attached) {
        $image = Mount-DiskImage -ImagePath $iso.FullName -PassThru
        $mountedHere = $true
    }

    $volumes = @($image | Get-Volume | Where-Object DriveLetter)
    if ($volumes.Count -ne 1) {
        throw $t.BAD_ISO
    }

    $source = "$($volumes[0].DriveLetter):\"
    $wim    = Join-Path $source 'sources\install.wim'
    $esd    = Join-Path $source 'sources\install.esd'

    if (-not (Test-Path -LiteralPath $wim) -and -not (Test-Path -LiteralPath $esd)) {
        throw $t.MISSING
    }

    if ((Test-Path -LiteralPath $esd) -and
        (Get-Item -LiteralPath $esd).Length -ge 4GB) {
        throw $t.ESD_LARGE
    }

    if (-not (Test-Path -LiteralPath (Join-Path $source 'efi\boot'))) {
        throw 'ISO has no UEFI boot directory.'
    }

    $files = @(Get-ChildItem -LiteralPath $source -Recurse -File -Force)

    $oversized = @($files | Where-Object {
        $_.Length -ge 4GB -and $_.FullName -ne $wim
    })
    if ($oversized.Count) {
        throw 'ISO contains unsupported large files.'
    }

    $required = ($files | Measure-Object Length -Sum).Sum + 256MB

    # --- Výběr USB disku ---------------------------------------------------
    $disks = @(Get-Disk | Where-Object {
        (Test-Target $_) -and
        $_.Number -ne $sourcePartition.DiskNumber -and
        [Math]::Min($_.Size - 16MB, 30GB) -ge $required
    })
    if (-not $disks.Count) {
        throw $t.NO_USB
    }

    Write-Host $t.SELECT_USB
    $disks | Format-Table Number, FriendlyName, SerialNumber, Size, UniqueId | Out-Host

    $number = 0
    if (-not [int]::TryParse((Read-Host '>'), [ref]$number)) {
        throw $t.CHOOSE
    }

    $selected = @($disks | Where-Object Number -eq $number)
    if ($selected.Count -ne 1) {
        throw $t.CHOOSE
    }
    $selected = $selected[0]

    # --- Kontrola cílového svazku -----------------------------------------
    # Conservative Windows backend: use an existing FAT32 USB volume.
    # Never repartition or erase a physical disk automatically.
    $parts = @(Get-Partition -DiskNumber $number | Where-Object DriveLetter)
    if ($parts.Count -ne 1) {
        throw 'Use a dedicated USB with one FAT32 volume and a drive letter.'
    }

    $volume = $parts[0] | Get-Volume
    if ($volume.FileSystem -ne 'FAT32' -or $volume.SizeRemaining -lt $required) {
        throw 'An empty FAT32 USB with sufficient free space is required.'
    }

    $target = "$($volume.DriveLetter):\"

    $existing = @(
        Get-ChildItem -LiteralPath $target -Force |
            Where-Object { $_.Name -notin @('System Volume Information', '$RECYCLE.BIN') }
    )
    if ($existing.Count) {
        throw 'USB must be empty. No existing files will be overwritten.'
    }

    # --- Potvrzení ---------------------------------------------------------
    Write-Host "$target $($selected.FriendlyName) $($selected.SerialNumber)" -ForegroundColor Yellow

    if ((Read-Host 'Type COPY to write installation files to this USB') -cne 'COPY') {
        throw $t.CANCEL
    }

    # --- Re-validace těsně před zápisem -----------------------------------
    $current     = Get-Disk -Number $number
    $currentPart = Get-Partition -DriveLetter $volume.DriveLetter

    if (-not (Test-Target $current) -or
        $current.UniqueId -ne $selected.UniqueId -or
        $currentPart.DiskNumber -ne $number) {
        throw $t.UNSAFE
    }

    # --- Kopírování --------------------------------------------------------
    Write-Host $t.STEP3
    & robocopy.exe $source $target /E /R:1 /W:1 /XF install.wim install.esd
    if ($LASTEXITCODE -ge 8) {
        throw 'Robocopy failed.'
    }

    $dest = Join-Path $target 'sources'

    if (Test-Path -LiteralPath $wim) {
        if ((Get-Item -LiteralPath $wim).Length -ge 4GB) {
            Write-Host $t.SPLIT
            & dism.exe /Split-Image "/ImageFile:$wim" "/SWMFile:$(Join-Path $dest 'install.swm')" /FileSize:3800
            if ($LASTEXITCODE -ne 0) {
                throw 'DISM failed.'
            }
        }
        else {
            Copy-Item -LiteralPath $wim -Destination $dest
        }
    }
    else {
        Copy-Item -LiteralPath $esd -Destination $dest
    }

    Write-Host $t.DONE -ForegroundColor Green
    Write-Host 'Safely eject the USB before unplugging.'
}
finally {
    if ($mountedHere) {
        Dismount-DiskImage -ImagePath $iso.FullName
    }
}
