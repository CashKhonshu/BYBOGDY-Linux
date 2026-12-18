# BYBOGDY-Linux

Run the **VIctory Bogdy launcher** (AMD Port, PC Edition) on Linux through Proton.

This is an unofficial helper. The launcher, the emulator and all their work come from the
VIctory Bogdy project: **https://git.victorybogdy.com/victory-bogdy/victory-bogdy**.
Please report launcher and game problems there, and Linux setup problems here.

This repo holds no launcher binaries and no game files. `install.sh` downloads the official
launcher release from the link above. You need your own copy of the game.

## What it does

- Downloads the official Windows launcher (checksum-verified for v2.1.0).
- Makes a separate Proton prefix and installs Microsoft WebView2. The launcher is a Tauri
  app and shows "Could not find the WebView2 Runtime" without it.
- Adds a `bogdy` command and an app menu entry.
- Works with any Proton: latest GE-Proton (default), a specific GE release, UMU-Proton,
  Valve's Proton from Steam, or any folder you point it at.
- Has switches for native Wayland and HDR.
- Works around the launcher's folder picker, which under Wine won't accept a folder: set
  the game folder from the command line.
- Imports saves from a Windows install, keeping a backup of the old ones.

## Requirements

- x86_64 Linux with a Vulkan driver (Mesa RADV for AMD is what it's tested on)
- [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher), `python3`, `curl`

```sh
# Arch
sudo pacman -S umu-launcher python curl
# Fedora
sudo dnf install umu-launcher python3 curl
```

Steam isn't required. umu downloads its runtime and GE-Proton itself on first use.

## Install

```sh
git clone <this repo> && cd BYBOGDY-Linux
./install.sh                 # defaults: latest GE-Proton, XWayland
./install.sh --wayland       # native Wayland window
./install.sh --proton "Proton 10.0" --wayland --hdr
```

| Option | Meaning |
|---|---|
| `--proton NAME\|PATH` | `GE-Proton` (latest GE, default), `UMU-Proton`, a GE tag like `GE-Proton11-18`, an installed build name (see `bogdy proton`), or a path |
| `--wayland` | Proton's native Wayland driver instead of XWayland (Proton 10+/GE-Proton 10+) |
| `--hdr` | HDR output; needs `--wayland` and a compositor with HDR |
| `--home DIR` | where the prefix and launcher go (default `~/.local/share/bybogdy-linux`) |
| `--version X.Y.Z` | launcher release to download (default `2.1.0`) |
| `--no-webview`, `--no-desktop` | skip WebView2 / the menu entry |

Running `install.sh` again is safe. It keeps your settings and prefix and only updates what you pass.

## Use

```sh
bogdy                          # start the launcher
bogdy game-dir ~/Games/MyGame  # folder with game_scarlett_master.exe (or the exe itself)
bogdy import-saves <folder>    # a 'saves' folder, or any folder containing data/7952987A/saves
bogdy proton                   # installed Proton builds and which one is used
bogdy winetricks <verbs>       # winetricks inside the launcher's prefix
bogdy logs                     # fps, stutter and warning lines from the newest game session
bogdy info                     # paths and settings
```

Settings live in `~/.config/bybogdy-linux/bogdy.conf` (see [`bogdy.conf.example`](bogdy.conf.example)).
You can change `PROTON`, `WAYLAND`, `HDR` and `EXTRA_ENV` there at any time.

### Setting the game folder

Under Wine, the launcher's folder picker opens but doesn't accept a click on a folder. Close the
launcher and run:

```sh
bogdy game-dir /path/to/folder/with/game_scarlett_master.exe
```

This writes the folder into the launcher's `config.json` as a Wine path (`Z:\...`) and keeps a
`config.json.bak`. The launcher's config only exists after its first start, so start it once first.

### Bringing saves over from Windows

Mount the Windows drive read-only, then point `import-saves` at the old install. The game
always stores saves under `data/7952987A/saves`:

```sh
sudo mkdir -p /mnt/windows
sudo mount -t ntfs3 -o ro /dev/<windows-partition> /mnt/windows   # find it with: lsblk -f
bogdy import-saves "/mnt/windows/Users/<you>/Downloads/<old bogdy folder>"
```

The current saves are moved to `saves.bak-<date>` first, never deleted.

## Performance notes

- **The first session stutters a lot.** The game compiles tens of thousands of GPU pipelines the
  first time, which can keep every CPU thread busy for many minutes. They are cached in the
  prefix, so later sessions are much smoother. Don't delete the prefix.
- **8 GB cards:** at the Series S picture settings the game can go past 8 GB of VRAM and spill into
  system RAM, which causes stutter. Turning **Ray Tracing** off in the launcher frees roughly
  0.5 GB.
- The game is usually limited by the CPU, not the GPU. `bogdy logs` shows the frame time split
  (`ms on the GPU` against the total `ms/frame`).

## Troubleshooting

| Problem | Fix |
|---|---|
| "Could not find the WebView2 Runtime" | `bogdy winetricks -q webview2` |
| Download stalls or `HTTP/2 stream reset` | rerun `install.sh` (it already uses HTTP/1.1 with retries) |
| Window icons (minimize/close) are empty boxes | cosmetic: a Windows icon font is missing; close with your window manager |
| Window misbehaves with `WAYLAND=1` | set `WAYLAND=0` in `bogdy.conf` |
| Want Proton logs | `EXTRA_ENV="PROTON_LOG=1"` in `bogdy.conf`, log goes to `~/steam-*.log` |

## Uninstall

```sh
./uninstall.sh           # removes the command and menu entry, keeps prefix and saves
./uninstall.sh --purge   # also deletes the prefix (saves, game versions, shader cache)
```

## Credits

The launcher, emulator and port are by the VIctory Bogdy project:
https://git.victorybogdy.com/victory-bogdy/victory-bogdy. This repo only contains the Linux glue.
