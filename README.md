# Editor on Fire on Debian / Ubuntu

Hand-off pack so **EoF works on Debian and Ubuntu** without building the old Allegro 4 makefile (that path is dead on modern Linux).

## How it works

Uses **Wine** to run the **official Windows** EoF build (RC + hotfix from CustomsForge).

That is the practical path. A native Linux binary is not maintained; `makefile.linux` needs Allegro 4 packages that distros no longer ship.

| Distro | Supported |
|--------|-----------|
| Ubuntu 22.04 / 24.04+ | Yes |
| Debian 12+ | Yes |
| Other Debian-like (Mint, Pop!, etc.) | Usually yes (same script) |

## Get it

- **GitHub:** https://github.com/JStillxSKS/EoF-Linux-Debian-Ubuntu  
  `git clone https://github.com/JStillxSKS/EoF-Linux-Debian-Ubuntu.git`
- Or copy/zip this folder (see `GET.md`).

## One-time setup (the person on Linux)

1. Clone or unzip onto their Debian/Ubuntu machine.
2. Open a terminal **in this folder**.
3. Run:

```bash
chmod +x install-eof.sh run-eof.sh
./install-eof.sh
```

4. When the script asks, download the **Windows** files from:

   https://ignition4.customsforge.com/eof

   - Full **Windows release candidate** (zip with `eof.exe`)
   - Latest **Windows hotfix** zip

5. Put both zips in the `downloads/` folder this script creates (or pass paths — see below).
6. Re-run if needed:

```bash
./install-eof.sh --from-downloads
```

7. Launch:

```bash
./run-eof.sh
```

Optional desktop launcher is offered at the end of install.

## Commands

| Command | What it does |
|---------|----------------|
| `./install-eof.sh` | Install Wine deps + set up a private Wine prefix + install EoF |
| `./install-eof.sh --from-downloads` | Only unpack/install EoF from zips already in `downloads/` |
| `./run-eof.sh` | Start EoF |
| `./run-eof.sh --winecfg` | Open Wine config (audio/Windows version tweaks) |

## If something fails

**Wine won’t install**

```bash
sudo dpkg --add-architecture i386
sudo apt update
sudo apt install -y wine wine64 wine32 winetricks
```

Then re-run `./install-eof.sh`.

**EoF opens but no / bad audio**

```bash
./run-eof.sh --winecfg
```

- Audio: try different drivers if listed  
- Applications → Windows Version: **Windows 10**

**Crashes on start**

- Confirm hotfix was extracted **into** the same folder as `eof.exe` (overwrite).  
- Run from terminal and read the error:

```bash
./run-eof.sh
```

**File dialogs / paths weird**

- Keep song projects under the Linux home folder and pick them through Wine’s `Z:` drive (maps to `/`).  
- Prefer paths without weird characters.

## What this does *not* do

- Does **not** revive the native `makefile.linux` Allegro 4 build.
- Does **not** replace Rocksmith Toolkit / Wwise / game-specific tools (those are separate).
- Is **not** an official raynebc Linux release — community hand-off using Wine.

## Layout after install

```
EoF-Linux-Debian-Ubuntu/
  install-eof.sh
  run-eof.sh
  README.md
  downloads/          # put Windows RC + hotfix zips here
  prefix/             # private Wine prefix (do not copy around carelessly)
  eof-windows/        # extracted Windows EoF tree
```

## Version / intent

- Target: popular desktop **Debian** and **Ubuntu**
- Method: Wine + official Windows EoF
- Goal: chart on Linux without a full native port
