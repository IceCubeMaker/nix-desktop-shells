# modules/prebuilt.nix
# Ready-made desktop environments: a compositor plus a complete shell, wired up
# and started for you. One option picks the shell, one the compositor.
#
#   desktopShells = {
#     enable = true;
#     shell = "caelestia";        # see the enum
#     windowManager = "hyprland"; # falls back to one the shell supports
#     user = "alice";             # whose home-manager config gets the shell
#   };
#
# The module self-gates on `enable`, so importing it is always safe: unselected
# shells are inert. It needs home-manager as a NixOS module (most shells are
# installed through their own home-manager module).
#
# This is a function of the flake's inputs, so the shell flakes are referenced
# here rather than passed through specialArgs:
#   nixosModules.default = import ./modules/prebuilt.nix inputs;
flakes:
{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (lib)
    mkIf
    mkMerge
    mkForce
    mkEnableOption
    mkOption
    types
    ;

  cfg = config.desktopShells;
  user = cfg.user;

  # Compositors each shell supports. The first entry is the fallback when the
  # selected compositor is not valid for the shell (e.g. a value left over from
  # another shell).
  supportedWms = {
    caelestia = [ "hyprland" ];
    noctalia = [
      "hyprland"
      "niri"
      "sway"
      "mango"
    ];
    dankmaterialshell = [
      "hyprland"
      "niri"
      "sway"
      "mango"
    ];
    wayle = [
      "hyprland"
      "niri"
      "sway"
      "mango"
    ];
    ashell = [
      "hyprland"
      "niri"
      "mango"
    ];
    zesis = [ "hyprland" ];
    colorshell = [ "hyprland" ];
    matshell = [ "hyprland" ];
  };

  supported = supportedWms.${cfg.shell} or [ "hyprland" ];
  wm =
    if builtins.elem cfg.windowManager supported then cfg.windowManager else builtins.head supported;

  compositorBinary = {
    hyprland = "hyprland";
    niri = "niri";
    sway = "sway";
    mango = "mango";
  };

  compositorName = {
    hyprland = "Hyprland";
    niri = "Niri";
    sway = "Sway";
    mango = "Mango";
  };
in
{
  options.desktopShells = {
    enable = mkEnableOption "a ready-made desktop environment (compositor + shell)";

    shell = mkOption {
      type = types.enum (builtins.attrNames supportedWms);
      default = "caelestia";
      description = "Which ready-made shell to install.";
    };

    windowManager = mkOption {
      type = types.enum (builtins.attrNames compositorBinary);
      default = "hyprland";
      description = ''
        Compositor to run the shell on. Invalid for the chosen shell (e.g.
        "niri" with caelestia) falls back to the first one it supports.
      '';
    };

    user = mkOption {
      type = types.str;
      description = "User whose home-manager configuration receives the shell.";
    };
  };

  config = mkIf cfg.enable (mkMerge [
    # ── 1. The compositor the environment runs on ──────────────────────────
    {
      programs.hyprland.enable = wm == "hyprland";
      programs.niri.enable = wm == "niri";
      programs.sway.enable = wm == "sway";
      programs.mango.enable = wm == "mango";
    }

    # ── 2. A uniform graphical session ─────────────────────────────────────
    # UWSM starts graphical-session.target on any compositor, which is what the
    # ready-made shells' user services bind to. Hyprland ships its own UWSM
    # session entry; the others are generated here so they all behave the same.
    (mkIf (wm == "hyprland") {
      programs.hyprland.withUWSM = true;
    })
    (mkIf (wm != "hyprland") {
      programs.uwsm.enable = true;
      programs.uwsm.waylandCompositors."${wm}" = {
        prettyName = compositorName.${wm};
        comment = "${compositorName.${wm}} session managed by UWSM";
        binPath = "/run/current-system/sw/bin/${compositorBinary.${wm}}";
      };
    })

    # ── 3. Session-wide settings shared by every prebuilt desktop ──────────
    {
      # UWSM would switch the system to dbus-broker (see its module). Systems
      # that pin the reference dbus implementation (to keep live setup switches
      # clean) keep it — UWSM explicitly supports this.
      services.dbus.implementation = mkForce "dbus";

      # Log straight into the UWSM session for the chosen compositor.
      services.displayManager.defaultSession = "${wm}-uwsm";

      # Route portals through the compositor, not the system's usual default.
      xdg.portal.config.common.default = mkForce wm;
    }

    # ── 4. The ready-made shell ────────────────────────────────────────────
    (mkIf (cfg.shell == "caelestia") {
      # The official home-manager module installs the shell (with its CLI) and
      # starts it as a systemd user service with the graphical session.
      home-manager.sharedModules = [ flakes.caelestia-shell.homeManagerModules.default ];
      home-manager.users."${user}".programs.caelestia = {
        enable = true;
        systemd.enable = true;
        cli.enable = true;
      };
    })

    (mkIf (cfg.shell == "noctalia") {
      programs.noctalia = {
        enable = true;
        systemd.enable = true;
        recommendedServices.enable = true;
      };
    })

    (mkIf (cfg.shell == "dankmaterialshell") {
      programs.dms-shell = {
        enable = true;
        systemd.enable = true;
      };
    })

    (mkIf (cfg.shell == "wayle") {
      # Wayle is a compositor-agnostic shell with its own systemd service.
      home-manager.users."${user}".services.wayle.enable = true;
    })

    (mkIf (cfg.shell == "ashell") {
      home-manager.users."${user}".programs.ashell = {
        enable = true;
        systemd.enable = true;
      };
    })

    (mkIf (cfg.shell == "zesis") {
      # zesis ships its config as a flake module; it runs via `quickshell -c zesis`.
      home-manager.sharedModules = [ flakes.zesis.homeModules.default ];
      home-manager.users."${user}".programs.zesis = {
        enable = true;
        systemd.enable = true;
        # Put the optional widget tools (screenshots, network, calendar, ...) on
        # the shell's PATH so the desktop works out of the box.
        batteriesIncluded.enable = true;
      };
    })

    (mkIf (cfg.shell == "colorshell") {
      # colorshell ships its config as a flake module.
      home-manager.sharedModules = [ flakes.colorshell.homeManagerModules.default ];
      home-manager.users."${user}".programs.colorshell.enable = true;
    })

    (mkIf (cfg.shell == "matshell") {
      # matshell ships its own home-manager module; `autostart` is what wires
      # it to the graphical session (off by default upstream). matugenConfig
      # must be true: upstream's module declares the matugen config.toml
      # home.file entry unconditionally but only gives it a `text` when this
      # is on, so leaving it at the module's own default (false) fails to
      # evaluate ("was accessed but has no value defined").
      home-manager.sharedModules = [ flakes.matshell.homeManagerModules.default ];
      home-manager.users."${user}".programs.matshell = {
        enable = true;
        compositor = wm;
        autostart = true;
        matugenConfig = true;
      };
    })
  ]);
}
