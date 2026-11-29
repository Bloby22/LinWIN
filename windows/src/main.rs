#![cfg(windows)]
use std::{
    fs,
    io::{self, Write},
    path::{Path, PathBuf},
    process::Command,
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
}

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

fn drive_root(input: &str) -> Option<String> {
    let value = input.trim().trim_matches('"').trim_end_matches(['\\', '/']);
    let letter = value.strip_suffix(':').unwrap_or(value);
    if letter.len() == 1 && letter.as_bytes()[0].is_ascii_alphabetic() {
        Some(format!("{}:\\", letter.to_ascii_uppercase()))
    } else {
        None
    }
}

fn volume(root: &str) -> Option<u32> {
    let w = wide(root);
    let mut serial = 0;
    let mut fs = [0u16; 32];
    unsafe {
        if GetDriveTypeW(w.as_ptr()) != 2 {
            return None;
        }
        if GetVolumeInformationW(
            w.as_ptr(),
            std::ptr::null_mut(),
            0,
            &mut serial,
            std::ptr::null_mut(),
            std::ptr::null_mut(),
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

fn empty(root: &Path) -> io::Result<bool> {
    for e in fs::read_dir(root)? {
        let n = e?.file_name();
        if n != "System Volume Information" && n != "$RECYCLE.BIN" {
            return Ok(false);
        }
    }
    Ok(true)
}

fn copy_tree(src: &Path, dst: &Path, base: &Path) -> io::Result<()> {
    for e in fs::read_dir(src)? {
        let e = e?;
        let p = e.path();
        let target = dst.join(e.file_name());
        if p == base.join("sources").join("install.wim")
            || p == base.join("sources").join("install.esd")
        {
            continue;
        }
        if e.file_type()?.is_dir() {
            fs::create_dir(&target)?;
            copy_tree(&p, &target, base)?;
        } else {
            let mut input = fs::File::open(&p)?;
            let mut output = fs::OpenOptions::new()
                .write(true)
                .create_new(true)
                .open(&target)?;
            io::copy(&mut input, &mut output)?;
        }
    }
    Ok(())
}

fn run() -> Result<(), Box<dyn std::error::Error>> {
    if std::env::args().any(|a| a == "--version") {
        println!("1.3.1");
        return Ok(());
    }
    println!("◆ Linwin v1.3.1\n1) Čeština\n2) English\n3) Polski\n4) Deutsch\n5) Slovenčina");
    let l = ask(">")?.parse::<usize>().unwrap_or(2);
    let t = &TEXT[if (1..=5).contains(&l) { l - 1 } else { 1 }];
    println!("{}", t[0]);
    // Detect mounted Windows installation media before asking for a source.
    let mut sources = Vec::new();
    for c in b'A'..=b'Z' {
        let root = format!("{}:\\", c as char);
        let w = wide(&root);
        if unsafe { GetDriveTypeW(w.as_ptr()) } == 5 {
            let p = PathBuf::from(root);
            if p.join("efi/boot").is_dir()
                && (p.join("sources/install.wim").is_file()
                    || p.join("sources/install.esd").is_file())
            {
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
                let p = PathBuf::from(root);
                if p.join("efi/boot").is_dir()
                    && (p.join("sources/install.wim").is_file()
                        || p.join("sources/install.esd").is_file())
                {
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
    if esd.is_file() && esd.metadata()?.len() >= 4 * 1024 * 1024 * 1024 {
        return Err("ESD exceeds FAT32 limit".into());
    }
    let (root, id) = loop {
        let mut disks = Vec::new();
        for c in b'A'..=b'Z' {
            let root = format!("{}:\\", c as char);
            if let Some(id) = volume(&root) {
                if fs::canonicalize(&root).ok().as_ref() != Some(&src)
                    && empty(Path::new(&root)).unwrap_or(false)
                {
                    println!("{}: {}", disks.len() + 1, root);
                    disks.push((root, id));
                }
            }
        }
        if disks.is_empty() {
            println!("{}", t[3]);
            println!("[!] USB must be removable, empty and FAT32.");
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
            disks.iter().find(|(candidate, _)| candidate == &root)
        } else {
            None
        };
        if let Some((root, id)) = selected {
            break (root.clone(), *id);
        }
        println!("{}", t[5]);
    };
    let root = &root;
    println!("[!] {root}");
    if ask("Type COPY to confirm:")? != "COPY" {
        return Err(t[4].into());
    }
    if volume(root) != Some(id) || !empty(Path::new(root))? {
        return Err(t[5].into());
    }
    let dst = Path::new(root);
    println!("{}", t[6]);
    copy_tree(&src, dst, &src)?;
    let out = dst.join("sources");
    if wim.is_file() && wim.metadata()?.len() >= 4 * 1024 * 1024 * 1024 {
        println!("{}", t[7]);
        let status = Command::new("dism.exe")
            .arg("/Split-Image")
            .arg(format!("/ImageFile:{}", wim.display()))
            .arg(format!("/SWMFile:{}", out.join("install.swm").display()))
            .arg("/FileSize:3800")
            .status()?;
        if !status.success() {
            return Err("DISM failed".into());
        }
    } else {
        let p = if wim.is_file() { wim } else { esd };
        let mut input = fs::File::open(&p)?;
        let mut output = fs::OpenOptions::new()
            .write(true)
            .create_new(true)
            .open(out.join(p.file_name().unwrap()))?;
        io::copy(&mut input, &mut output)?;
        output.sync_all()?;
    }
    println!("{}", t[8]);
    Ok(())
}

fn main() {
    if let Err(e) = run() {
        eprintln!("[✗] {e}");
        std::process::exit(1);
    }
}
