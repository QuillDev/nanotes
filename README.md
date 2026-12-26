<p align="center">
  <img src="assets/logo.svg" alt="nanotes" width="320" />
</p>

<h1 align="center">nanotes</h1>

A floating Markdown scratchpad backed by plain `.md` files in a folder you own. Press <kbd>⌥</kbd>+<kbd>N</kbd> on macOS or <kbd>Alt</kbd>+<kbd>N</kbd> on Windows and Linux from any app to jot something down, and hit <kbd>Escape</kbd> to send it away. No proprietary database, no cloud lock-in, and out of your Dock or taskbar until you call it.

<p align="center">
  <img src="assets/screenshot.png" alt="nanotes overlay showing a Markdown note with a TypeScript code block and an inline image preview" width="520" />
</p>

## Why nanotes

- **One hotkey from anywhere.** Pops up over whatever you're doing and vanishes when you're done.
- **Just plain Markdown files.** One `.md` file per note in any folder you choose, auto-named from the first line and editable in any other tool.
- **Rich editing without the bloat.** Inline Markdown styling, syntax-highlighted code cards, clickable task checkboxes, and inline image previews.
- **Instant search.** Hit <kbd>⌘</kbd>+<kbd>P</kbd> (or <kbd>Ctrl</kbd>+<kbd>P</kbd>) to search titles and contents or pin notes to the top.
- **Optional self-hosted sync & MCP.** Run the sync server to share notes with Android and expose them to AI agents like [Nako](https://github.com/QuillDev/nako). See [docs/SYNC.md](docs/SYNC.md).

## Install

### macOS

```bash
brew install quilldev/tap/nanotes
```

### Windows

```powershell
irm https://raw.githubusercontent.com/QuillDev/nanotes/main/install.ps1 | iex
```

Or with WinGet: `winget install QuillDev.nanotes`

### Linux

```bash
curl -fsSL https://raw.githubusercontent.com/QuillDev/nanotes/main/install.sh | sh
```

### Android

Download the latest self-updating APK and point it at your sync server:

https://github.com/QuillDev/nanotes/releases/latest/download/nanotes.apk

## More

- [Sync & MCP guide](docs/SYNC.md)
- [Architecture & development](docs/architecture.md)
- [MIT License](LICENSE)
