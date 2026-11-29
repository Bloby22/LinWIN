#![cfg(windows)]
use std::{
    ffi::c_void,
    fs,
    io::{self, IsTerminal, Read, Write},
    path::{Path, PathBuf},
    process::Command,
    ptr,
    time::{SystemTime, UNIX_EPOCH},
};

#[link(name = "kernel32")]
extern "system" {
    fn GetDriveTypeW(root: *const u16) -> u32;
    fn GetVolumeInformationW(
        root: *const u16,
        name: *mut u16,
        name_len: u32,
        serial: *mut u32,
        max_component: *mut u32,
        flags: *mut u32,
        fs_name: *mut u16,
        fs_len: u32,
    ) -> i32;
    fn GetDiskFreeSpaceExW(
        dir: *const u16,
        available: *mut u64,
        total: *mut u64,
        free: *mut u64,
    ) -> i32;
    fn GetSystemDirectoryW(buf: *mut u16, size: u32) -> u32;
    fn CreateFileW(
        name: *const u16,
        access: u32,
        share: u32,
        security: *mut c_void,
        creation: u32,
        flags: u32,
        template: *mut c_void,
    ) -> *mut c_void;
    fn DeviceIoControl(
        device: *mut c_void,
        code: u32,
        input: *const c_void,
        input_len: u32,
        output: *mut c_void,
        output_len: u32,
        returned: *mut u32,
        overlapped: *mut c_void,
    ) -> i32;
    fn CloseHandle(handle: *mut c_void) -> i32;
}

const DRIVE_REMOVABLE: u32 = 2;
const DRIVE_CDROM: u32 = 5;
const FILE_SHARE_READ_WRITE: u32 = 3;
const OPEN_EXISTING: u32 = 3;
const IOCTL_STORAGE_QUERY_PROPERTY: u32 = 0x002D_1400;
const BUS_TYPE_USB: u32 = 7;

// FAT32 cannot hold a single file of 4 GiB or more.
const FAT32_LIMIT: u64 = 4 * 1024 * 1024 * 1024;
// Free space kept in reserve on top of the size of the ISO content.
const MARGIN: u64 = 256 * 1024 * 1024;

const TEXT: [[&str; 10]; 5] = [
    [
        "[◆] Tvorba instalačního USB Windows",
        "[?] Zadej cestu k ISO souboru:",
        "[→] Vyber cílový USB disk:",
        "[✗] Nebylo nalezeno bezpečné USB zařízení.",
        "[✗] Operace zrušena.",
        "[✗] Disk není bezpečný cíl. Operace zastavena.",
        "[↻] Kopíruji instalační soubory...",
        "[↻] Rozděluji velký install.wim...",
        "[✓] Hotovo! USB je připravené pro UEFI.",
        "[✗] Operace selhala.",
    ],
    [
        "[◆] Windows Installation USB Creator",
        "[?] Enter ISO file path:",
        "[→] Select target USB drive:",
        "[✗] No safe USB device found.",
        "[✗] Operation cancelled.",
        "[✗] Drive is not a safe target. Operation stopped.",
        "[↻] Copying installation files...",
        "[↻] Splitting large install.wim...",
        "[✓] Done! USB is ready for UEFI.",
        "[✗] Operation failed.",
    ],
    [
        "[◆] Tworzenie instalacyjnego USB Windows",
        "[?] Podaj sciezke do pliku ISO:",
        "[→] Wybierz dysk docelowy:",
        "[✗] Nie znaleziono bezpiecznego urzadzenia USB.",
        "[✗] Operacja anulowana.",
        "[✗] Dysk nie jest bezpiecznym celem. Operacja zatrzymana.",
        "[↻] Kopiowanie plikow instalacyjnych...",
        "[↻] Dzielenie duzego install.wim...",
        "[✓] Gotowe! USB jest przygotowane dla UEFI.",
        "[✗] Operacja nie powiodla sie.",
    ],
    [
        "[◆] Windows Installations-USB erstellen",
        "[?] ISO-Dateipfad eingeben:",
        "[→] Ziellaufwerk waehlen:",
        "[✗] Kein sicheres USB-Geraet gefunden.",
        "[✗] Vorgang abgebrochen.",
        "[✗] Das Laufwerk ist kein sicheres Ziel. Vorgang gestoppt.",
        "[↻] Installationsdateien werden kopiert...",
        "[↻] Grosses install.wim wird geteilt...",
        "[✓] Fertig! USB ist fuer UEFI bereit.",
        "[✗] Vorgang fehlgeschlagen.",
    ],
    [
        "[◆] Vytvorenie instalacneho USB Windows",
        "[?] Zadaj cestu k ISO suboru:",
        "[→] Vyber cielovy USB disk:",
        "[✗] Nenaslo sa bezpecne USB zariadenie.",
        "[✗] Operacia zrusena.",
        "[✗] Disk nie je bezpecnym cielom. Operacia zastavena.",
        "[↻] Kopirujem instalacne subory...",
        "[↻] Rozdelujem velky install.wim...",
        "[✓] Hotovo! USB je pripravene pre UEFI.",
        "[✗] Operacia zlyhala.",
    ],
];

/// A verified USB target: drive root, FAT32 volume serial and device identity.
#[derive(Clone, PartialEq)]
struct Usb {
    root: String,
    serial: u32,
    device: String,
}

fn bad(msg: &str) -> io::Error {
    io::Error::new(io::ErrorKind::InvalidData, msg)
}

/// Append a line to the audit log in the temp directory.
fn log(msg: &str) {
    let secs = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0);
    let user = std::env::var("USERNAME").unwrap_or_default();
    if let Ok(mut f) = fs::OpenOptions::new()
        .create(true)
        .append(true)
        .open(std::env::temp_dir().join("linwin.log"))
    {
        let _ = writeln!(f, "{secs} [{user}] {msg}");
    }
}

fn ask(prompt: &str) -> io::Result<String> {
    print!("{prompt} ");
    io::stdout().flush()?;
    let mut s = String::new();
    if io::stdin().read_line(&mut s)? == 0 {
        return Err(io::Error::new(io::ErrorKind::UnexpectedEof, "Input closed"));
    }
    Ok(s.trim().to_owned())
}

fn wide(s: &str) -> Vec<u16> {
    s.encode_utf16().chain(Some(0)).collect()
}

/// The real Windows system directory, never a look-alike found through PATH.
fn system_dir() -> io::Result<PathBuf> {
    let mut buf = [0u16; 260];
    let n = unsafe { GetSystemDirectoryW(buf.as_mut_ptr(), buf.len() as u32) } as usize;
    if n == 0 || n >= buf.len() {
        return Err(bad("Cannot locate the Windows system directory"));
    }
    Ok(PathBuf::from(String::from_utf16_lossy(&buf[..n])))
}

/// DISM does not accept the verbatim prefix that canonicalize adds.
fn plain(p: &Path) -> String {
    let s = p.display().to_string();
    s.strip_prefix(r"\\?\").unwrap_or(&s).to_owned()
}

fn drive_root(input: &str) -> Option<String> {
    let value = input.trim().trim_matches('"').trim_end_matches(['\\', '/']);
    let letter = value.strip_suffix(':').unwrap_or(value);
    if letter.len() == 1 && letter.as_bytes()[0].is_ascii_alphabetic() {
        Some(format!("{}:\\", letter.to_ascii_uppercase()))
    } else {
        None
    }
}

/// Serial number of a removable FAT32 volume.
fn volume(root: &str) -> Option<u32> {
    let w = wide(root);
    let mut serial = 0;
    let mut fs = [0u16; 32];
    unsafe {
        if GetDriveTypeW(w.as_ptr()) != DRIVE_REMOVABLE {
            return None;
        }
        if GetVolumeInformationW(
            w.as_ptr(),
            ptr::null_mut(),
            0,
            &mut serial,
            ptr::null_mut(),
            ptr::null_mut(),
            fs.as_mut_ptr(),
            32,
        ) == 0
        {
            return None;
        }
    }
    let n = fs.iter().position(|&x| x == 0).unwrap_or(fs.len());
    if String::from_utf16_lossy(&fs[..n]) != "FAT32" {
        return None;
    }
    Some(serial)
}

/// Ask the storage driver for the real bus type. Only USB devices pass, and the
/// vendor, product and serial number identify the physical device.
fn usb_device(root: &str) -> Option<String> {
    let letter = root.chars().next()?;
    let path = wide(&format!(r"\\.\{letter}:"));
    // STORAGE_PROPERTY_QUERY: StorageDeviceProperty (0) + PropertyStandardQuery (0).
    let query = [0u8; 12];
    let mut buf = [0u8; 1024];
    let mut returned = 0u32;
    unsafe {
        let h = CreateFileW(
            path.as_ptr(),
            0,
            FILE_SHARE_READ_WRITE,
            ptr::null_mut(),
            OPEN_EXISTING,
            0,
            ptr::null_mut(),
        );
        if h as isize == -1 {
            return None;
        }
        let ok = DeviceIoControl(
            h,
            IOCTL_STORAGE_QUERY_PROPERTY,
            query.as_ptr() as *const c_void,
            query.len() as u32,
            buf.as_mut_ptr() as *mut c_void,
            buf.len() as u32,
            &mut returned,
            ptr::null_mut(),
        );
        CloseHandle(h);
        if ok == 0 || (returned as usize) < 36 {
            return None;
        }
    }
    let u32_at = |o: usize| u32::from_le_bytes([buf[o], buf[o + 1], buf[o + 2], buf[o + 3]]);
    if u32_at(28) != BUS_TYPE_USB {
        return None;
    }
    let text = |offset: u32| -> String {
        let o = offset as usize;
        if o == 0 || o >= buf.len() {
            return String::new();
        }
        let end = buf[o..]
            .iter()
            .position(|&b| b == 0)
            .map_or(buf.len(), |n| o + n);
        String::from_utf8_lossy(&buf[o..end]).trim().to_owned()
    };
    Some(format!(
        "{} {} [{}]",
        text(u32_at(12)),
        text(u32_at(16)),
        text(u32_at(24))
    ))
}

/// Accept a drive only if it is a removable FAT32 volume on a USB bus and is
/// not the system drive.
fn probe_usb(root: &str) -> Option<Usb> {
    let serial = volume(root)?;
    let device = usb_device(root)?;
    if let Ok(sys) = system_dir() {
        let sys_letter = sys
            .to_string_lossy()
            .chars()
            .next()
            .map(|c| c.to_ascii_uppercase());
        if sys_letter == root.chars().next().map(|c| c.to_ascii_uppercase()) {
            return None;
        }
    }
    Some(Usb {
        root: root.to_owned(),
        serial,
        device,
    })
}

fn free_space(root: &str) -> Option<u64> {
    let w = wide(root);
    let mut available = 0u64;
    let ok = unsafe {
        GetDiskFreeSpaceExW(w.as_ptr(), &mut available, ptr::null_mut(), ptr::null_mut())
    };
    if ok == 0 {
        None
    } else {
        Some(available)
    }
}

fn empty(root: &Path) -> io::Result<bool> {
    for e in fs::read_dir(root)? {
        let n = e?.file_name();
        if n != "System Volume Information" && n != "$RECYCLE.BIN" {
            return Ok(false);
        }
    }
    Ok(true)
}

fn is_windows_media(p: &Path) -> bool {
    p.join("efi/boot").is_dir()
        && (p.join("sources/install.wim").is_file() || p.join("sources/install.esd").is_file())
}

/// Path relative to the ISO root in lower case with backslashes, so that the
/// comparison does not depend on the letter case used in the image.
fn relative_lower(p: &Path, base: &Path) -> Option<String> {
    let rel = p.strip_prefix(base).ok()?;
    Some(rel.to_string_lossy().replace('/', "\\").to_lowercase())
}

fn is_install_image(p: &Path, base: &Path) -> bool {
    matches!(
        relative_lower(p, base).as_deref(),
        Some("sources\\install.wim") | Some("sources\\install.esd")
    )
}

fn is_install_wim(p: &Path, base: &Path) -> bool {
    relative_lower(p, base).as_deref() == Some("sources\\install.wim")
}

/// Walk the ISO before anything is written: reject links and files that FAT32
/// cannot hold, and add up the space that is needed.
fn scan_tree(dir: &Path, base: &Path, total: &mut u64) -> io::Result<()> {
    for e in fs::read_dir(dir)? {
        let e = e?;
        let p = e.path();
        let kind = e.file_type()?;
        if kind.is_symlink() {
            return Err(bad("ISO contains symbolic links"));
        }
        if kind.is_dir() {
            scan_tree(&p, base, total)?;
        } else {
            let len = e.metadata()?.len();
            if len >= FAT32_LIMIT && !is_install_wim(&p, base) {
                return Err(bad("ISO contains unsupported large files"));
            }
            *total += len;
        }
    }
    Ok(())
}

fn copy_file(from: &Path, to: &Path) -> io::Result<()> {
    let mut input = fs::File::open(from)?;
    let mut output = fs::OpenOptions::new()
        .write(true)
        .create_new(true)
        .open(to)?;
    io::copy(&mut input, &mut output)?;
    output.sync_all()
}

fn copy_tree(src: &Path, dst: &Path, base: &Path) -> io::Result<()> {
    for e in fs::read_dir(src)? {
        let e = e?;
        let p = e.path();
        let target = dst.join(e.file_name());
        if is_install_image(&p, base) {
            continue;
        }
        let kind = e.file_type()?;
        if kind.is_symlink() {
            return Err(bad("ISO contains symbolic links"));
        }
        if kind.is_dir() {
            fs::create_dir(&target)?;
            copy_tree(&p, &target, base)?;
        } else {
            copy_file(&p, &target)?;
        }
    }
    Ok(())
}

fn files_equal(a: &Path, b: &Path) -> io::Result<bool> {
    let mut fa = fs::File::open(a)?;
    let mut fb = fs::File::open(b)?;
    if fa.metadata()?.len() != fb.metadata()?.len() {
        return Ok(false);
    }
    let mut ba = vec![0u8; 1 << 20];
    let mut bb = vec![0u8; 1 << 20];
    loop {
        let n = fa.read(&mut ba)?;
        if n == 0 {
            return Ok(true);
        }
        fb.read_exact(&mut bb[..n])?;
        if ba[..n] != bb[..n] {
            return Ok(false);
        }
    }
}

/// Read every copied file back and compare it with the ISO.
fn verify_tree(src: &Path, dst: &Path, base: &Path) -> io::Result<()> {
    for e in fs::read_dir(src)? {
        let e = e?;
        let p = e.path();
        if is_install_image(&p, base) {
            continue;
        }
        let target = dst.join(e.file_name());
        if e.file_type()?.is_dir() {
            if !target.is_dir() {
                return Err(bad(&format!("Missing directory: {}", target.display())));
            }
            verify_tree(&p, &target, base)?;
        } else if !target.is_file() || !files_equal(&p, &target)? {
            return Err(bad(&format!("Verification failed: {}", target.display())));
        }
    }
    Ok(())
}

fn run() -> Result<(), Box<dyn std::error::Error>> {
    if std::env::args().any(|a| a == "--version") {
        println!("1.3.1");
        return Ok(());
    }
    // A destructive tool must not be driven by a pipe or an automated script.
    if !io::stdin().is_terminal() {
        return Err("An interactive terminal is required".into());
    }
    log("Linwin 1.3.1 started");
    println!("◆ Linwin v1.3.1\n1) Čeština\n2) English\n3) Polski\n4) Deutsch\n5) Slovenčina");
    let l = ask(">")?.parse::<usize>().unwrap_or(2);
    let t = &TEXT[if (1..=5).contains(&l) { l - 1 } else { 1 }];
    println!("{}", t[0]);
    // Detect mounted Windows installation media before asking for a source.
    let mut sources = Vec::new();
    for c in b'A'..=b'Z' {
        let root = format!("{}:\\", c as char);
        let w = wide(&root);
        if unsafe { GetDriveTypeW(w.as_ptr()) } == DRIVE_CDROM {
            let p = PathBuf::from(root);
            if is_windows_media(&p) {
                sources.push(p);
            }
        }
    }
    let src = if sources.len() == 1 {
        println!("[→] ISO: {}", sources[0].display());
        fs::canonicalize(&sources[0])?
    } else {
        loop {
            for p in &sources {
                println!("[→] ISO: {}", p.display());
            }
            let input = ask("Mounted Windows ISO drive (e.g. D:\\), Q = cancel:")?;
            if input.eq_ignore_ascii_case("q") {
                return Err(t[4].into());
            }
            if let Some(root) = drive_root(&input) {
                let p = PathBuf::from(&root);
                let w = wide(&root);
                // Only optical or mounted ISO drives are valid sources.
                if unsafe { GetDriveTypeW(w.as_ptr()) } == DRIVE_CDROM && is_windows_media(&p) {
                    if let Ok(p) = fs::canonicalize(p) {
                        break p;
                    }
                }
            }
            println!("[!] Invalid mounted ISO drive.");
        }
    };
    let wim = src.join("sources/install.wim");
    let esd = src.join("sources/install.esd");
    if !src.join("efi/boot").is_dir() || (!wim.is_file() && !esd.is_file()) {
        return Err("Invalid Windows ISO".into());
    }
    if esd.is_file() && esd.metadata()?.len() >= FAT32_LIMIT {
        return Err("ESD exceeds FAT32 limit".into());
    }
    // Check the whole ISO before touching any USB drive.
    let mut total = 0u64;
    scan_tree(&src, &src, &mut total)?;
    let required = total + MARGIN;
    log(&format!("ISO {} needs {} bytes", src.display(), required));

    let usb = loop {
        let mut disks: Vec<Usb> = Vec::new();
        for c in b'A'..=b'Z' {
            let root = format!("{}:\\", c as char);
            if let Some(u) = probe_usb(&root) {
                if fs::canonicalize(&root).ok().as_ref() != Some(&src)
                    && empty(Path::new(&root)).unwrap_or(false)
                    && free_space(&root).map_or(false, |f| f >= required)
                {
                    println!("{}: {} {}", disks.len() + 1, root, u.device);
                    disks.push(u);
                }
            }
        }
        if disks.is_empty() {
            println!("{}", t[3]);
            println!("[!] USB must be on a USB bus, empty, FAT32 and large enough.");
        }
        println!("{}", t[2]);
        let input = ask("1 / E: / E:\\ / R = refresh / Q = cancel:")?;
        if input.eq_ignore_ascii_case("q") {
            return Err(t[4].into());
        }
        if input.eq_ignore_ascii_case("r") {
            continue;
        }
        let selected = if let Ok(n) = input.parse::<usize>() {
            n.checked_sub(1).and_then(|i| disks.get(i))
        } else if let Some(root) = drive_root(&input) {
            disks.iter().find(|u| u.root == root)
        } else {
            None
        };
        if let Some(u) = selected {
            break u.clone();
        }
        println!("{}", t[5]);
    };
    let root = usb.root.clone();
    println!("[!] {} {}", root, usb.device);
    log(&format!("Target {} {} volume={:08X}", root, usb.device, usb.serial));

    // The drive letter is part of the phrase, so it cannot be confirmed blindly.
    let phrase = format!("COPY {}", &root[..1]);
    if ask(&format!("Type '{phrase}' to confirm:"))? != phrase {
        return Err(t[4].into());
    }

    // Re-check right before writing: same device, still empty, still enough room.
    if probe_usb(&root).as_ref() != Some(&usb)
        || !empty(Path::new(&root))?
        || !free_space(&root).map_or(false, |f| f >= required)
    {
        log("Re-validation failed, nothing was written");
        return Err(t[5].into());
    }

    // DISM is started from the system directory, never found through PATH.
    let dism = system_dir()?.join("dism.exe");
    if !dism.is_file() {
        return Err("dism.exe not found in the system directory".into());
    }

    let dst = Path::new(&root);
    println!("{}", t[6]);
    copy_tree(&src, dst, &src)?;
    let out = dst.join("sources");
    fs::create_dir_all(&out)?;

    let split = wim.is_file() && wim.metadata()?.len() >= FAT32_LIMIT;
    let mut copied_image: Option<(PathBuf, PathBuf)> = None;
    if split {
        println!("{}", t[7]);
        let status = Command::new(&dism)
            .arg("/Split-Image")
            .arg(format!("/ImageFile:{}", plain(&wim)))
            .arg(format!("/SWMFile:{}", plain(&out.join("install.swm"))))
            .arg("/FileSize:3800")
            .status()?;
        if !status.success() {
            return Err("DISM failed (run the program as Administrator)".into());
        }
    } else {
        let image = if wim.is_file() { wim.clone() } else { esd.clone() };
        let name = image.file_name().ok_or_else(|| bad("Invalid image name"))?;
        let target = out.join(name);
        copy_file(&image, &target)?;
        copied_image = Some((image, target));
    }

    // Verification: every file must read back identical to the ISO.
    println!("[↻] Verifying copied files...");
    verify_tree(&src, dst, &src)?;
    match copied_image {
        Some((from, to)) => {
            if !files_equal(&from, &to)? {
                return Err(bad("Verification failed: install image differs from the ISO").into());
            }
        }
        None => {
            let parts = fs::read_dir(&out)?
                .filter_map(|e| e.ok())
                .filter(|e| {
                    let n = e.file_name().to_string_lossy().to_lowercase();
                    n.starts_with("install") && n.ends_with(".swm")
                })
                .count();
            if parts < 2 {
                return Err(bad("Verification failed: split install.swm parts are missing").into());
            }
        }
    }
    log("Verification passed");

    println!("{}", t[8]);
    println!("Safely eject the USB before unplugging.");
    log(&format!("Completed successfully on {root}"));
    Ok(())
}

fn main() {
    if let Err(e) = run() {
        log(&format!("FAILED: {e}"));
        eprintln!("[✗] {e}");
        std::process::exit(1);
    }
}
