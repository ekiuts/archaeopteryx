# Archaeopteryx

An **Arch Linux + Hyprland (Wayland)** desktop, a slimmer Arch-native re-creation of the Garuda Hyprland experience.

Everything under `config/` and `system/` mirrors files that live in `$HOME`
(via symlinks or copies created by `install.sh`). This repo is the single
source of truth for the desktop configuration, and `setup.sh` bootstraps a
fresh Arch install.

## Repo layout

```
├── install.sh               symlink/copy repo files into $HOME
├── setup.sh                 one-command bootstrap for a fresh Arch install
├── build.sh                 build a self-extracting USB installer
├── extras.sh                optional apps/tools
├── README.md                this document
├── .bashrc / .bash_profile
├── config/                  mirrors ~/.config
│   ├── hypr/                compositor: hyprland.lua (Lua), hypridle, hyprlock,
│   │   │                    hyprsunset, hyprtoolkit
│   │   └── settings/        general, keybinds, autostart, window_rules
│   ├── mako/                notifications: config
│   ├── gtk-3.0/             GTK theme settings
│   ├── gtk-4.0/             GTK theme settings
│   ├── waybar/              bar: config.jsonc, style.css, helper scripts
│   ├── wlogout/             power menu: layout, style.css
│   └── yazi/                terminal file manager
└── system/                  root-owned files
    ├── ly/config.ini        display manager (numlock on at login)
    ├── pacman.d/hooks/      snapper pre/post-upgrade snapshots
    └── systemd/             zram-generator.conf, grub-btrfsd override
```

## Stack

| Role            | Tool                                           | Config                               |
| --------------- | ---------------------------------------------- | ------------------------------------ |
| Display manager | ly (TUI, numlock on)                           | `system/ly/config.ini`               |
| Compositor      | Hyprland 0.57 (Lua)                            | `config/hypr/`                       |
| Bar             | waybar (`hyprland/workspaces`)                 | `config/waybar/`                     |
| Launcher        | hyprlauncher (daemon + toggle)                 | autostart, keybinds                  |
| Power menu      | wlogout (hyprlock / exit / poweroff)           | `config/wlogout/`                    |
| Notifications   | mako                                           | `config/mako/config`                 |
| Wallpaper       | solid black (Hyprland `misc:background_color`) | `config/hypr/settings/general.lua`   |
| Display color   | hyprsunset (day/night)                         | `config/hypr/hyprsunset.conf`        |
| Idle / lock     | hypridle + hyprlock                            | `config/hypr/`                       |
| Polkit agent    | hyprpolkitagent                                | `config/hypr/settings/autostart.lua` |
| Networking      | NetworkManager + nm-applet                     | autostart                            |
| Audio           | pipewire / wireplumber                         | user services                        |
| Terminal        | kitty                                          | keybinds                             |
| Files           | yazi (+ Thunar as GTK file-picker backend)     | `config/yazi/`                       |
| Editor          | zed                                            | —                                    |
| Rollback        | btrfs + snapper + grub-btrfs                   | `system/`                            |
| GTK theming     | Adwaita dark + Papirus-Dark                    | gsettings + `gtk-3.0/settings.ini`   |

### Session flow

`ly` greets you on the login TTY with a session chooser → select **Hyprland**
→ ly launches `start-hyprland` → Hyprland loads `hyprland.lua` (which
requires the `settings/` modules) → `autostart.lua` launches `waybar`,
`hyprlauncher -d`, `hyprsunset`, `mako`, `hypridle`, `nm-applet`,
`udiskie`, `hyprpolkitagent`, and `wl-paste --watch cliphist` (text+image).
Num Lock is enabled at the ly prompt (`numlock = true` in `system/ly/config.ini`).

> The config is **Lua** (Hyprland ≥0.55). The old `hyprland.conf` is ignored
> when `hyprland.lua` is present. Reference: `/usr/share/hypr/stubs/hl.meta.lua`.

## Keybindings (from `config/hypr/settings/keybinds.lua`)

| Keys                      | Action                                 |
| ------------------------- | -------------------------------------- |
| `W-K`                     | Terminal (kitty)                       |
| `W-Z`                     | Editor (zed)                           |
| `W-B`                     | Browser (brave)                        |
| `W-T`                     | Files (thunar)                         |
| `W-M`                     | Editor (kitty micro)                   |
| `W-V`                     | Media (mpv --idle=yes)                 |
| `W-D`                     | Launcher (hyprlauncher)                |
| `W-S-S`                   | Power menu (hyprshutdown)              |
| `W-Y`                     | Files in terminal (kitty yazi)         |
| `W-Q`                     | Close window                           |
| `W-F`                     | Fullscreen                             |
| `W-Space`                 | Toggle float                           |
| `W-X`                     | Toggle split                           |
| `W-S-H`                   | Previous workspace                     |
| `W-S-Q` / `W-L`           | Lock screen (hyprlock)                 |
| `W-S-V`                   | PipeWire control center (hyprpwcenter) |
| `Print`                   | Screenshot output (hyprshot)           |
| `S-Print`                 | Screenshot region (hyprshot)           |
| `W-←/→/↑/↓`               | Move focus                             |
| `W-1…0` / `W-S-1…0`       | Switch / move to workspace             |
| `W-S` / `W-S-S`           | Toggle / move to scratchpad `magic`    |
| `XF86Audio*` / brightness | Volume / backlight (locked+repeat)     |

## Networking

NetworkManager (`nm-applet` in the tray) handles Ethernet and Wi-Fi;
`wpa_supplicant` is pulled in as a dependency. The `NetworkManager` and
`systemd-timesyncd` services are enabled.

## Idle / lock

`hypridle` locks after 5 minutes (`pidof hyprlock || hyprlock`) and turns the
display off after 5.5 minutes (`hyprctl dispatch dpms off/on`). `hyprlock`
shows a solid dark background with time + date (see `config/hypr/hyprlock.conf`).

## Fonts / icons / theme

- UI font: **JetBrainsMono Nerd Font** (`ttf-jetbrains-mono-nerd`).
- Icons: **Papirus-Dark** (`papirus-icon-theme`).
- GTK theme/cursor: **Adwaita** with dark preference, **Papirus-Dark** icons — applied
  via gsettings (`color-scheme prefer-dark`) and `config/gtk-3.0/settings.ini`
  (`gtk-application-prefer-dark-theme=1`).
  waybar module glyphs (workspaces, mpris status) come from the Nerd Font,
  not the icon theme (waybar renders text only; icon themes apply to tray
  icons).
- Yazi uses its default quit behavior; there is no extra quit-confirmation
  setting in `config/yazi/yazi.toml`.

## Rollback safety (btrfs + snapper)

- `snapper` configs for `/` and `/home` (btrfs subvolumes `@`, `@home`,
  `@snapshots`, `@log`).
- Pacman pre/post hooks (`system/pacman.d/hooks/`) snapshot `/` on every
  package install/upgrade/remove.
- `grub-btrfsd` (with the `/.snapshots` override) exposes rollback entries
  in GRUB after `sudo grub-mkconfig -o /boot/grub/grub.cfg`.
- `zram-generator` enables a zstd-compressed `zram0` swap device.

## Reproducing from a fresh Arch install

1. Base install Arch (`archinstall`) with **btrfs** (compression on, noCoW off), GRUB, and NetworkManager enabled; create your user in `wheel`, skip any desktop environment.
2. Install base tooling:
   ```sh
   sudo pacman -S base-devel git
   ```
3. (Optional) Plug in the USB with your `arch_install/` key backup (`.gitconfig`,
   `.ssh/`, `.gnupg/`), then clone and bootstrap:
   ```sh
   git clone <this-repo>
   cd repo && ./setup.sh
   ```
   If the stick isn't auto-mounted (TTY-only install): `lsblk -f` to find it,
   then `sudo mkdir -p /mnt/usb && sudo mount /dev/disk/by-label/<LABEL> /mnt/usb`.
4. Reboot and log in at the **ly** prompt, choosing the Hyprland session.
5. (Optional) Install extra apps/tools:
   ```sh
   ./extras.sh
   ```

> Using the self-contained USB installer instead? Only step 1 applies. The
> executable performs steps 2–3 from its embedded repo, and offers step 5
> after the base install. See
> [Self-contained USB installer](#self-contained-usb-installer).

`setup.sh` is idempotent and aims for a **minimal bootable Hyprland desktop**.
It does the following:

1. Builds **paru** (AUR helper) if missing.
2. Installs the minimal `PACKAGES` set (boot + Hyprland shell + networking/audio
   - basics). Optional apps live in `extras.sh`.
3. Runs `install.sh` to symlink configs into `$HOME`.
4. Enables system services: `bluetooth`, `NetworkManager`,
   `systemd-timesyncd`; configures `ufw` (deny incoming, allow outgoing + SSH)
   and enables it; and user services `pipewire`/`pipewire-pulse` sockets,
   `wireplumber`, `xdg-user-dirs`, `gnome-keyring`, `p11-kit`.
5. Adds the user to `wheel` and `input`.
6. Installs `system/ly/config.ini` (login manager),
   `system/systemd/zram-generator.conf`, and the `grub-btrfsd` override; creates
   snapper configs for `/` and `/home`. If a root snapper config exists, also
   installs `system/pacman.d/hooks/*.hook` and enables `snapper-*.timer` and
   `grub-btrfsd`; otherwise those are skipped with a warning.
7. Sets GTK theme/icon/color-scheme via gsettings.
8. If a USB `arch_install` folder (`.gitconfig`, `.ssh/`, `.gnupg/`) is present,
   restores keys and git identity from it: identity is read from the backup's
   `.gitconfig`, commit signing is enabled when the GPG key is present, and an
   SSH key is generated if none was restored. Without it, these steps are
   skipped.
9. Prints a summary.

`extras.sh` contains optional packages (media, dev tools, virtualization,
printing, diagnostics, etc.) and is intentionally separate so the base install
stays small and reliable. `setup.sh` now asks after the base install whether to
run it; answer `y` to install the extras or press Enter to skip.

## Self-contained USB installer

Build a single executable containing the repo:

```sh
./build.sh
# -> dist/desktop.run
```

Copy `dist/desktop.run` to a USB stick, boot the target Arch installation,
and run it as your normal user:

```sh
./desktop.run
# If the USB filesystem does not preserve the executable bit:
bash ./desktop.run
```

If the stick isn't auto-mounted (TTY-only install): `lsblk -f` to find it, then
`sudo mkdir -p /mnt/usb && sudo mount /dev/disk/by-label/<LABEL> /mnt/usb`.

The executable extracts the bundle to a temporary directory and runs
`setup.sh --copy-repo`, so:

- The repo's version of every dotfile is **copied** into `$HOME`; existing real
  files are never adopted back into the repo.
- Anything replaced is moved to `~/.repo-backup/<timestamp>-<pid>/` first.
- After the base install, it asks whether to run `extras.sh` (default:
  skip). Use `--run-post-install` or `--skip-post-install` to answer
  non-interactively.
- `--post-install-only` reruns just the optional package step.

To restore GPG/SSH keys and git config, put a folder named `arch_install/`
next to the executable on the USB, containing `.gitconfig`, `.gnupg/`, and
`.ssh/`. The `.gitconfig` is the source of your git identity (name, email,
signing key). GPG public keys, ownertrust, and
`private-keys-v1.d/*.key` files are restored automatically; SSH keys are copied
with `0600` permissions. Alternatively, build with
`./build.sh --with-secrets` to embed `./secrets` in the executable (only
for a trusted/encrypted USB).

The executable bootstraps an already-booted Arch system; it is not a bootable
Arch ISO. It needs network access to install packages.

## Gotchas & lessons learned

- **Hyprland's config is Lua (≥0.55).** `hyprland.lua` wins over any stale
  `hyprland.conf`. Use `hyprctl reload` after edits; the dispatcher names in
  `keybinds.lua` can drift between releases — check
  `/usr/share/hypr/stubs/hl.meta.lua` if a binding stops working.
- **Layer blur needs both a layer rule and `decoration.blur` enabled.**
  waybar, hyprlauncher, and wlogout get the Garuda blur/dim look via
  `window_rules.lua` (wlogout's layer namespace is `logout_dialog`).
- **Don't build labwc-era leftovers.** The old repo tracked labwc/fuzzel/mako;
  this install is a native Hyprland stack (hyprlauncher/mako/
  wlogout/hyprsunset). `sudo pacman -Rns <pkg>` can pull in unwanted removals —
  remove packages one at a time with plain `-R`.
- **Login is `ly`** (session selection + `numlock = true` at the prompt).
  `setup.sh` enables `ly@tty1` and disables `getty@tty1`. Note: ly ≥1.4 ships
  the binary as `ly-dm` and a per-TTY template unit (there is no `ly.service`).
- **No wallpaper daemon.** The background is a solid color set by Hyprland's
  `misc:background_color` in `general.lua` (no image file is used).
- **wlogout layout is a bare list of JSON objects** (one per button, no array
  wrapper, no `class` field in wlogout 1.2.2; the layout field is `label`, and
  `style.css` targets `button`/IDs).
