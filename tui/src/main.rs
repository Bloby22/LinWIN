use std::{io::{self, IsTerminal}, process::Command, time::Duration};

use crossterm::{
    event::{self, Event, KeyCode, KeyEventKind},
    execute,
    terminal::{disable_raw_mode, enable_raw_mode, EnterAlternateScreen, LeaveAlternateScreen},
};
use ratatui::{
    backend::CrosstermBackend,
    layout::{Constraint, Direction, Layout},
    style::{Color, Modifier, Style},
    text::{Line, Span},
    widgets::{Block, Borders, List, ListItem, ListState, Paragraph, Wrap},
    Terminal,
};

const VERSION: &str = env!("CARGO_PKG_VERSION");
const BG: Color = Color::Rgb(15, 20, 28);
const FG: Color = Color::Rgb(220, 229, 236);
const ACCENT: Color = Color::Rgb(129, 219, 205);

#[derive(Clone, Copy)]
enum Operation { Devices, Doctor, IsoInfo, Create, Upgrade }

impl Operation {
    fn title(self) -> &'static str {
        match self {
            Self::Devices => "USB devices",
            Self::Doctor => "System doctor",
            Self::IsoInfo => "Downloaded ISO images",
            Self::Create => "Create installation media",
            Self::Upgrade => "Upgrade",
        }
    }
    fn description(self) -> &'static str {
        match self {
            Self::Devices => "View the operating system's read-only disk inventory.",
            Self::Doctor => "Check OS, executable paths and backend availability.",
            Self::IsoInfo => "Discover ISO images in Downloads. File names do not prove OS identity.",
            Self::Create => "Show instructions for the existing verified media creation workflow.",
            Self::Upgrade => "Show safe instructions for upgrading the source checkout.",
        }
    }
}

const ACTIONS: &[Operation] = &[
    Operation::Devices, Operation::Doctor, Operation::IsoInfo, Operation::Create, Operation::Upgrade,
];

const ICONS: [[&str; 5]; 5] = [
    ["  ## ", " ####", "#####", " ####", "  ## "],
    [" ### ", "# # #", " ### ", "  #  ", "  #  "],
    [" ### ", "#   #", "# # #", "#   #", " ### "],
    ["#####", "# # #", "#####", " # # ", " # # "],
    ["  #  ", " ### ", "#####", "  #  ", "  #  "],
];

struct App {
    selected: usize,
    detail: String,
    scroll: u16,
}

impl App {
    fn new() -> Self {
        Self {
            selected: 0,
            scroll: 0,
            detail: "Welcome. Arrow keys navigate; Enter opens details; Q quits.\nNo device is modified by this interface.".to_string(),
        }
    }
    fn activate(&mut self) {
        self.scroll = 0;
        let op = ACTIONS[self.selected];
        self.detail = match op {
            Operation::Devices => run_diagnostics(),
            Operation::Doctor => doctor(),
            Operation::IsoInfo => downloaded_isos(),
            Operation::Create => "The v2 TUI does not write disks. Use the existing Linux or Windows backend directly after inspecting its safety requirements. Creation is never launched automatically.".into(),
            Operation::Upgrade => "Source checkout commands (run from repository root):\nbash scripts/upgrade.sh --check\nbash scripts/upgrade.sh --upgrade\nbash scripts/upgrade.sh --backups\nbash scripts/upgrade.sh --rollback BRANCH\nPackaged binary updates are not supported yet.".into(),
        };
    }
}

fn doctor() -> String {
    let mut result = format!("LinWIN v{VERSION}\nPlatform: {}\n", std::env::consts::OS);
    for cmd in ["git", "bash", "pwsh", "lsblk", "sha256sum"] {
        let status = if find_executable(cmd) { "available" } else { "missing" };
        result.push_str(&format!("{cmd}: {status}\n"));
    }
    result
}

fn find_executable(command: &str) -> bool {
    let Some(paths) = std::env::var_os("PATH") else { return false; };
    let extensions: &[&str] = if cfg!(windows) { &["", ".exe", ".cmd"] } else { &[""] };
    std::env::split_paths(&paths).any(|p| {
        extensions.iter().any(|ext| p.join(format!("{command}{ext}")).is_file())
    })
}

fn run_diagnostics() -> String {
    // No disk-modifying commands are executed here. The OS backend owns device filtering.
    let result = if cfg!(windows) {
        Command::new("powershell.exe")
            .args(["-NoProfile", "-Command", "Get-Disk | Select-Object Number,FriendlyName,BusType,Size,IsBoot,IsSystem | Format-Table -AutoSize"])
            .output()
    } else {
        Command::new("lsblk")
            .args(["-o", "NAME,SIZE,TRAN,TYPE,MOUNTPOINTS"])
            .output()
    };
    match result {
        Ok(out) if out.status.success() => String::from_utf8_lossy(&out.stdout).into_owned(),
        Ok(out) => format!("Device listing failed: {}", String::from_utf8_lossy(&out.stderr)),
        Err(err) => format!("Unable to list devices: {err}"),
    }
}

fn downloads_dir() -> Option<std::path::PathBuf> {
    if cfg!(windows) {
        if let Ok(out) = Command::new("powershell.exe").args(["-NoProfile", "-NonInteractive", "-Command", "(New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path"]).output() {
            if out.status.success() {
                let path = std::path::PathBuf::from(String::from_utf8_lossy(&out.stdout).trim());
                if path.is_dir() { return Some(path); }
            }
        }
    } else if let Ok(out) = Command::new("xdg-user-dir").arg("DOWNLOAD").output() {
        if out.status.success() {
            let path = std::path::PathBuf::from(String::from_utf8_lossy(&out.stdout).trim());
            if path.is_dir() { return Some(path); }
        }
    }
    std::env::var_os(if cfg!(windows) { "USERPROFILE" } else { "HOME" })
        .map(|p| std::path::PathBuf::from(p).join("Downloads"))
}

fn scan_isos(dir: &std::path::Path) -> io::Result<Vec<(std::path::PathBuf, u64)>> {
    let mut files = Vec::new();
    for entry in std::fs::read_dir(dir)? {
        let entry = entry?;
        let path = entry.path();
        if entry.file_type()?.is_file() && path.extension().and_then(|s| s.to_str()).is_some_and(|s| s.eq_ignore_ascii_case("iso")) {
            files.push((path, entry.metadata()?.len()));
        }
    }
    files.sort_by(|a,b| a.0.cmp(&b.0));
    Ok(files)
}

fn downloaded_isos() -> String {
    let Some(dir) = downloads_dir() else { return "Downloads folder not found.".into(); };
    match scan_isos(&dir) {
        Ok(files) if files.is_empty() => format!("No ISO images found in {}", dir.display()),
        Ok(files) => {
            let mut result = format!("Downloads: {}\n\n", dir.display());
            for (path, size) in files {
                let name = path.file_name().unwrap_or_default().to_string_lossy();
                let lower = name.to_ascii_lowercase();
                let hint = if lower.contains("windows") || lower.contains("win11") || lower.contains("win10") { "Windows" }
                    else if ["ubuntu","debian","fedora","archlinux","linux","mint","opensuse"].iter().any(|s| lower.contains(*s)) { "Linux" }
                    else { "Unknown OS" };
                result.push_str(&format!("{name}\n  {hint} (filename hint) | {:.2} GiB\n  {}\n\n", size as f64 / 1073741824.0, path.display()));
            }
            result
        }
        Err(e) => format!("Cannot scan {}: {e}", dir.display()),
    }
}

fn iso_digest(path: &str) -> Result<(u64, String), String> {
    use sha2::{Digest, Sha256};
    use std::{fs::File, io::Read};
    if !std::fs::metadata(path).map_err(|e| e.to_string())?.is_file() {
        return Err("ISO path must reference a regular file".into());
    }
    let mut file = File::open(path).map_err(|e| format!("Cannot open ISO: {e}"))?;
    let metadata = file.metadata().map_err(|e| e.to_string())?;
    let size = metadata.len();
    if !metadata.is_file() {
        return Err("ISO path must reference a regular file".into());
    }
    let mut total = 0u64;
    let mut sha = Sha256::new();
    let mut buf = vec![0u8; 1024 * 1024];
    loop {
        let count = file.read(&mut buf).map_err(|e| e.to_string())?;
        if count == 0 { break; }
        total += count as u64;
        sha.update(&buf[..count]);
    }
    if total != size || file.metadata().map_err(|e| e.to_string())?.len() != size {
        return Err("File size changed during hashing; retry with a stable file".into());
    }
    Ok((size, format!("{:x}", sha.finalize())))
}

fn iso_info(path: &str) -> Result<String, String> {
    let (size, digest) = iso_digest(path)?;
    Ok(format!("File: {path}\nSize: {size} bytes\nSHA-256: {digest}\nHash verification requires an independently trusted expected hash."))
}

fn draw(frame: &mut ratatui::Frame, app: &App) {
    let full = frame.area();
    frame.render_widget(Block::default().style(Style::default().bg(BG)), full);
    let columns = Layout::default()
        .direction(Direction::Vertical)
        .constraints([Constraint::Length(5), Constraint::Min(10), Constraint::Length(2)])
        .split(full);
    let banner = Paragraph::new(vec![
        Line::from(vec![Span::styled(" LINWIN ", Style::default().fg(ACCENT).add_modifier(Modifier::BOLD)), Span::styled(format!("  v{VERSION}"), Style::default().fg(FG))]),
        Line::from(Span::styled(" Bootable media toolkit / safe preview ", Style::default().fg(Color::Gray))),
        Line::from(Span::styled(" ASCII pixel icons / no emoji or icon fonts ", Style::default().fg(Color::Gray))),
    ]).block(Block::default().borders(Borders::BOTTOM).border_style(Style::default().fg(ACCENT)));
    frame.render_widget(banner, columns[0]);
    let panes = Layout::default().direction(Direction::Horizontal)
        .constraints([Constraint::Percentage(45), Constraint::Percentage(55)]).split(columns[1]);
    let list_items: Vec<ListItem> = ACTIONS.iter().enumerate().map(|(i, item)| {
        if panes[0].height < 27 || panes[0].width < 36 {
            return ListItem::new(Line::from(vec![Span::styled("  ", Style::default().bg(ACCENT)), Span::raw(format!(" {}", item.title()))]));
        }
        let lines: Vec<Line> = ICONS[i].iter().enumerate().map(|(y, row)| {
            let mut spans = vec![Span::raw(" ")];
            for pixel in row.chars() {
                let color = if pixel == '#' { ACCENT } else { BG };
                spans.push(Span::styled("  ", Style::default().bg(color)));
            }
            if y == 2 { spans.push(Span::raw(format!("  {}", item.title()))); }
            Line::from(spans)
        }).collect();
        ListItem::new(lines)
    }).collect();
    let mut state = ListState::default().with_selected(Some(app.selected));
    frame.render_stateful_widget(
        List::new(list_items)
            .block(Block::default().borders(Borders::ALL).title(" ACTIONS "))
            .highlight_style(Style::default().fg(Color::White).add_modifier(Modifier::BOLD | Modifier::REVERSED)),
        panes[0],
        &mut state
    );
    let description = format!("{}\n\n{}", ACTIONS[app.selected].description(), app.detail);
    frame.render_widget(
        Paragraph::new(description).wrap(Wrap { trim: false }).scroll((app.scroll, 0))
            .block(Block::default().borders(Borders::ALL).title(" DETAILS ")),
        panes[1]
    );
    frame.render_widget(
        Paragraph::new(" Up/Down: select  Enter: open  PgUp/PgDn: scroll  Q/Esc: quit ")
            .style(Style::default().fg(ACCENT)),
        columns[2]
    );
}

fn run_tui() -> io::Result<()> {
    if !io::stdin().is_terminal() || !io::stdout().is_terminal() {
        return Err(io::Error::new(io::ErrorKind::Unsupported, "Interactive terminal required; use --help for CLI commands"));
    }
    enable_raw_mode()?;
    let mut stdout = io::stdout();
    if let Err(e) = execute!(stdout, EnterAlternateScreen) {
        let _ = disable_raw_mode();
        return Err(e);
    }
    let backend = CrosstermBackend::new(stdout);
    let mut terminal = match Terminal::new(backend) {
        Ok(t) => t,
        Err(e) => {
            let _ = disable_raw_mode();
            let _ = execute!(io::stdout(), LeaveAlternateScreen);
            return Err(e);
        }
    };
    let result = (|| {
        let mut app = App::new();
        loop {
            terminal.draw(|frame| draw(frame, &app))?;
            if !event::poll(Duration::from_millis(250))? { continue; }
            if let Event::Key(key) = event::read()? {
                if key.kind != KeyEventKind::Press { continue; }
                match key.code {
                    KeyCode::Char('q') | KeyCode::Esc => break,
                    KeyCode::Char('c') if key.modifiers.contains(event::KeyModifiers::CONTROL) => break,
                    KeyCode::PageDown => app.scroll = app.scroll.saturating_add(5),
                    KeyCode::PageUp => app.scroll = app.scroll.saturating_sub(5),
                    KeyCode::Down => { app.selected = (app.selected + 1) % ACTIONS.len(); app.scroll = 0; app.detail.clear(); },
                    KeyCode::Up => { app.selected = (app.selected + ACTIONS.len() - 1) % ACTIONS.len(); app.scroll = 0; app.detail.clear(); },
                    KeyCode::Enter => app.activate(),
                    _ => {}
                }
            }
        }
        Ok(())
    })();
    let cleanup = disable_raw_mode();
    let leave = execute!(terminal.backend_mut(), LeaveAlternateScreen);
    let show = terminal.show_cursor();
    result.and(cleanup).and(leave).and(show)
}

fn verify_iso(path: &str, expected: &str) -> Result<(), String> {
    if expected.len() != 64 || !expected.bytes().all(|b| b.is_ascii_hexdigit()) {
        return Err("Expected SHA-256 must contain exactly 64 hexadecimal characters".into());
    }
    let (_, actual) = iso_digest(path)?;
    if actual.eq_ignore_ascii_case(expected) { Ok(()) }
    else { Err(format!("SHA-256 mismatch: expected {expected}, calculated {actual}")) }
}

fn source_update(root: &str, action: &str, backup: Option<&str>) -> Result<(), String> {
    let root = std::fs::canonicalize(root).map_err(|e| e.to_string())?;
    let script = root.join("scripts").join("upgrade.sh");
    if !script.is_file() { return Err("Missing source checkout updater".into()); }
    let mut command = Command::new("bash");
    command.current_dir(&root).arg("scripts/upgrade.sh").arg(action);
    if let Some(name) = backup { command.arg(name); }
    let status = command.status().map_err(|e| format!("Cannot start Bash updater: {e}"))?;
    if status.success() { Ok(()) } else { Err(format!("Updater exited with {status}")) }
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    match args.as_slice() {
        [] => if let Err(e) = run_tui() { eprintln!("Terminal error: {e}"); std::process::exit(1); },
        [flag] if flag == "--version" || flag == "-V" => println!("LinWIN {VERSION}"),
        [flag] if flag == "--help" || flag == "-h" => println!("LinWIN {VERSION}\nUsage: linwin-tui [--version | --doctor | --devices | --isos | --iso-info FILE | --verify FILE SHA256 | --check-update ROOT | --upgrade ROOT | --backups ROOT | --rollback ROOT BRANCH]"),
        [flag, path, expected] if flag == "--verify" => match verify_iso(path, expected) {
            Ok(()) => println!("SHA-256 verified"),
            Err(e) => { eprintln!("{e}"); std::process::exit(1); }
        },
        [flag, root] if flag == "--check-update" || flag == "--upgrade" || flag == "--backups" => {
            let action = if flag == "--check-update" { "--check" } else { flag.as_str() };
            if let Err(e) = source_update(root, action, None) { eprintln!("{e}"); std::process::exit(1); }
        },
        [flag, root, backup] if flag == "--rollback" => {
            if let Err(e) = source_update(root, "--rollback", Some(backup)) { eprintln!("{e}"); std::process::exit(1); }
        },
        [flag] if flag == "--doctor" => print!("{}", doctor()),
        [flag] if flag == "--isos" => print!("{}", downloaded_isos()),
        [flag] if flag == "--devices" => print!("{}", run_diagnostics()),
        [flag, path] if flag == "--iso-info" => match iso_info(path) {
            Ok(info) => println!("{info}"),
            Err(e) => { eprintln!("{e}"); std::process::exit(1); },
        },
        _ => {
            eprintln!("Usage: linwin-tui [--version | --doctor | --devices | --isos | --iso-info FILE | --verify FILE SHA256 | --check-update ROOT | --upgrade ROOT | --backups ROOT | --rollback ROOT BRANCH]");
            std::process::exit(2);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn directory_is_rejected() { assert!(iso_digest(".").is_err()); }
    #[test]
    fn menu_is_stable() { assert_eq!(ACTIONS.len(), ICONS.len()); }
    #[test]
    fn version_is_current() { assert_eq!(VERSION, "1.5.0"); }
    #[test]
    fn digest_verification() {
        let path = std::env::temp_dir().join(format!("linwin-test-{}.iso", std::process::id()));
        std::fs::write(&path, b"abc").unwrap();
        let name = path.to_str().unwrap();
        let valid = verify_iso(name, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
        let invalid = verify_iso(name, &"0".repeat(64));
        std::fs::remove_file(path).unwrap();
        assert!(valid.is_ok());
        assert!(invalid.is_err());
    }
    #[test]
    fn malformed_digest_is_rejected() { assert!(verify_iso("unused", "bad").is_err()); }
    #[test]
    fn missing_iso_is_rejected() { assert!(iso_info("this-file-does-not-exist.iso").is_err()); }
}
