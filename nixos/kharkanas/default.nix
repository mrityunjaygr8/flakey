# This is your system's configuration file.
# Use this to configure your system environment (it replaces /etc/nixos/configuration.nix)
{
  inputs,
  outputs,
  lib,
  config,
  pkgs,
  ...
}: {
  # You can import other NixOS modules here
  imports = [
    # If you want to use modules your own flake exports (from modules/nixos):
    # outputs.nixosModules.example

    # Or modules from other flakes (such as nixos-hardware):
    # inputs.hardware.nixosModules.common-cpu-amd
    # inputs.hardware.nixosModules.common-ssd

    # You can also split up your configuration and import pieces of it here:
    # ./users.nix

    # Import your generated (nixos-generate-config) hardware configuration
    ./hardware-configuration.nix
    ./disko-config.nix
    ../common
    ../../modules/nixos/gnome.nix
    ../../modules/nixos/gaming.nix
    # ../../modules/nixos/hyprland.nix
    ../../modules/nixos/rex.nix
    ../../modules/nixos/mango.nix
    ../../modules/nixos/dms-greeter.nix
  ];

  networking.hostName = "kharkanas";

  # Intel 3168 (8087:0aa7) rejects HCI_Enhanced_Setup_Synchronous_Connection
  # with HCI transport unit size 0. The 3efdadae3a25 backport in 6.18.66
  # broke HFP/SCO, so Bluetooth headset microphones capture only silence.
  # Backport the upstream HCI_QUIRK_BROKEN_HCI_TRANSPORT_UNIT_SIZE fix.
  boot.kernelPatches = [
    {
      name = "btusb-intel-hfp-quirk";
      patch = ../../patches/linux-btusb-intel-hfp-quirk.patch;
    }
  ];

  # Switch the headset back to A2DP as soon as the dictation microphone
  # releases. The default 4 s delay lets Hex resume media while the headset is
  # still in HFP; Firefox then pauses again when the sink switches to A2DP.
  services.pipewire.wireplumber.extraConfig."51-bt-autoswitch" = {
    "wireplumber.settings" = {
      "bluetooth.autoswitch-restore-timeout" = 0;
    };
  };

  # This desktop has no built-in microphone. Let Hex use the Bluetooth
  # headset's microphone through PipeWire, release it between dictations,
  # and pause/resume MPRIS media around the HFP profile switch.
  systemd.user.services.hex-kharkanas-mic = {
    description = "Apply kharkanas Hex microphone settings";
    wantedBy = ["mango-session.target"];
    before = ["hex.service"];
    serviceConfig = {
      Type = "oneshot";
      Environment = "HEX_APPLICATION_SUPPORT_DIR=/home/mgr8/.local/share/hex";
      ExecStart = "${pkgs.anomaly-hex}/bin/hex settings apply ${
        pkgs.writeText "hex-kharkanas-settings.json" (builtins.toJSON {
          microphone = "PipeWire Sound Server";
          avoid_bluetooth_microphone = false;
          release_microphone_while_idle = true;
          recording_audio_behavior = "pause_media";
        })
      }";
    };
  };

  # rex server group membership (see modules/nixos/rex.nix)
  users.groups.rex.members = ["mgr8"];
}
