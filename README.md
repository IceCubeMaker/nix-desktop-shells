# nix-desktop-shells

Pick a ready-made Wayland desktop — a shell plus the compositor it runs on —
and get a bootable session: the shell installed, its systemd user service
wired to the graphical session, UWSM session entries generated, portals and
dbus set up the same way for every combination.

```nix
{
  inputs.desktopShells.url = "github:IceCubeMaker/nix-desktop-shells";

  # in your NixOS configuration
  imports = [ inputs.desktopShells.nixosModules.default ];

  desktopShells = {
    enable = true;
    shell = "caelestia";
    windowManager = "hyprland";
    user = "alice";
  };
}
```

`home-manager` must already be a NixOS module in that configuration — most of
these shells are installed through their own home-manager module, which this
module adds to `home-manager.sharedModules`.

## Shells

| shell | what | compositors | installed via |
|---|---|---|---|
| `caelestia` | Quickshell desktop (Hyprland) | hyprland | `github:caelestia-dots/shell` (HM module) |
| `noctalia` | Quickshell desktop | hyprland, niri, sway, mango | nixpkgs `programs.noctalia` |
| `dankmaterialshell` | Quickshell desktop | hyprland, niri, sway, mango | nixpkgs `programs.dms-shell` |
| `wayle` | compositor-agnostic Quickshell shell | hyprland, niri, sway, mango | HM `services.wayle` |
| `ashell` | ready-to-go status bar | hyprland, niri, mango | HM `programs.ashell` |
| `zesis` | Hyprland shell (Quickshell) | hyprland | `github:zesis-shell/zesis` (HM module) |
| `colorshell` | Hyprland shell (AGS) | hyprland | `github:retrozinndev/colorshell` (HM module) |
| `matshell` | Material Design GTK4 shell (Astal/AGS) | hyprland | `github:Neurarian/matshell` (HM module) |

An unsupported `windowManager` for the chosen shell falls back to the first one
that shell supports (e.g. `niri` + `caelestia` → `hyprland`) instead of failing,
so a value left over from another shell cannot break the build.

## What it sets up for every combination

- the compositor (`programs.hyprland` / `niri` / `sway` / `mango`);
- UWSM: Hyprland's own `withUWSM`, and generated entries for the others, so
  `graphical-session.target` starts and the shells' user services bind to it;
- `services.displayManager.defaultSession = "<wm>-uwsm"`;
- `xdg.portal.config.common.default = "<wm>"` (portals through the compositor);
- `services.dbus.implementation = "dbus"` (forced — UWSM would otherwise switch
  to dbus-broker, which breaks systems that pin the reference implementation).

## Caveats

- `matshell` needs `matugenConfig = true`; upstream declares the config file
  unconditionally but only provides its contents when that is on. This module
  sets it.
- The shells' pins are this flake's, not the consumer's: bump them here with
  `nix flake update`.

## License

MIT.
