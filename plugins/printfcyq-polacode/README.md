# Polacode for Winc

Render code into a PNG screenshot inside the [Winc](https://winc.si) editor window, in the spirit of Polacode for VS Code. Rendering is done by the local [silicon](https://github.com/Aloxaf/silicon) binary; the preview opens as an **image tab** (zoomable, split-view friendly) and a **screenshot panel** dialog keeps the settings in one place. Everything runs inside the editor window - no external windows, no browser.

![Polacode screenshot panel](../../docs/images/panel.png)

## Workflow (all inside the editor)

| Command / button | Description |
| --- | --- |
| Polacode: Screenshot Preview (📷 toolbar) | **Renders the selection if any, otherwise the whole file**; the result overwrites `.polacode-preview.png` next to the file and opens as an image tab |
| Polacode: Save Screenshot PNG (💾 toolbar) | Same selection logic, saved with a timestamped name into Downloads (or the Output folder setting) and opened with the system viewer |
| Polacode Screenshot (📷 the only toolbar button) | Opens the screenshot panel: "Render preview" and "Save PNG" buttons on top, with theme, padding, padding color, transparent background, image ratio and window controls below - three functions in one button, no toolbar clutter |

Tweak a setting -> click "Render preview" -> the image tab refreshes; click again to re-render. 📷 opens the same panel directly. The screenshot/save commands remain in the command palette and context menus (file/tab/editor/project) and can be bound to shortcuts in Settings -> Shortcuts.

## Selection detection

When nothing is selected, Winc reports the selection start/end line and column as the caret position; the plugin uses that to decide automatically:

- **No selection** -> render the whole file (silicon detects the language from the extension)
- **Selection** -> render only the selected code (language inferred from the current file's extension, falling back to plain text)

No source-picking dialogs.

## Settings

| Setting | Default | Description |
| --- | --- | --- |
| Output folder | empty (Downloads) | Default location for Save Screenshot PNG |
| Theme | `Dracula` | The `--theme` argument of silicon; `silicon --list-themes` lists themes |
| Padding | `80` | Outer padding in pixels (`--pad-horiz` / `--pad-vert`), 0-1000 |
| Padding color | `#ffffff` | Padding and background color (`--background`), `#RGB(A)` / `#RRGGBB(AA)` |
| Transparent background | off | Fully transparent background (`--background '#fff0'`), overrides the padding color |
| Image ratio | `auto` | auto / 1:1 / 4:3 / 3:4 / 16:9 / 9:16 / 2.35:1 (two-pass padding adaptation, never crops) |
| Hide window controls | on | Skips the macOS-style window buttons |

Settings live under Settings -> Plugins -> Polacode and inside the screenshot panel dialog.

## Preview file

The preview is always written to `.polacode-preview.png` next to the current file (overwritten each time, no clutter); add it to `.gitignore`. Use the 💾 button or the save command to keep a real copy.

## Requirements

| System | Install silicon |
| --- | --- |
| macOS | `brew install silicon` (the plugin page offers an Install button when missing) |
| Arch Linux | `sudo pacman -S silicon` |
| Debian/Ubuntu (from source) | install the dependencies, then `cargo install silicon` |
| Fedora (from source) | same |
| Windows | `cargo install silicon --no-default-features` (needs a Rust/MSVC toolchain) |

Ubuntu dependencies: `sudo apt install expat libxml2-dev pkg-config libasound2-dev libssl-dev cmake libfreetype6-dev libexpat1-dev libxcb-composite0-dev libharfbuzz-dev libfontconfig1-dev g++`

WSL and SSH remote projects work too: commands run on the project's host.

## Install (development)

1. Winc -> Settings -> Plugins -> Add Plugin -> Load development plugin, and pick the plugin folder (`plugins/cyq-polacode/`).
2. Enable the plugin and approve the declared programs (`sh` on macOS/Linux, `powershell` on Windows, plus `silicon`; `brew` on macOS).
3. Manifest and script changes reload automatically.

## Known limitations

- Winc's declarative plugin system has no UI runtime (the `type: "code"` executable plugin kind is reserved upstream), so a beautify panel cannot be embedded into the editor window; the preview is "click to render", and the image tab + panel dialog combination is the best available today. If upstream opens executable plugins later, the beautify panel can be ported from a CPUI prototype (validated in 0.7.0).
- The image tab relies on Winc's external-change auto reload; if a version does not refresh it, close the tab and click 📷 again.
- Ratio adaptation grows the padding to approximate the target ratio (±1-2 pixels).
- The Windows script (`shot.ps1`) is written for PowerShell 5.1 and has not been tested against a real Windows setup yet.

## Publishing

To publish, keep the `plugins/<id>/` layout in your repository and open a pull request against [DEEIX-AI/winc-registry](https://github.com/DEEIX-AI/winc-registry), adding `plugins/<id>.toml` pinned to a full commit SHA.

## License

MIT
