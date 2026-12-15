# Networking configuration
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.modules.networking;
in {
  options.modules.networking = {
    enable = lib.mkEnableOption "networking configuration";

    hostName = lib.mkOption {
      type = lib.types.str;
      default = "nixos";
      description = "System hostname";
    };

    enableNetworkManager = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable NetworkManager";
    };

    nameservers = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "1.1.1.1" # Cloudflare
        "1.0.0.1" # Cloudflare secondary
        "8.8.8.8" # Google
        "8.8.4.4" # Google secondary
      ];
      description = "DNS nameservers";
    };

    allowedTCPPorts = lib.mkOption {
      type = lib.types.listOf lib.types.port;
      # 5432 deliberately NOT here — postgres is localhost-only.
      default = [3000 5173 8080 8081 993 5678 5000 8083 8085 9990 4318 4317];
      description = "Allowed TCP ports in firewall";
    };

    allowedUDPPorts = lib.mkOption {
      type = lib.types.listOf lib.types.port;
      default = [
        4242 # lan-mouse (keyboard/mouse sharing with the Windows machine, DTLS)
        5353 # mDNS: adb finds a phone with Wireless debugging on (Android Studio Pair over Wi-Fi)
      ];
      description = "Allowed UDP ports in firewall";
    };
  };

  config = lib.mkIf cfg.enable {
    networking = {
      hostName = cfg.hostName;
      networkmanager.enable = cfg.enableNetworkManager;
      nameservers = cfg.nameservers;

      firewall = {
        enable = true;
        allowedTCPPorts = cfg.allowedTCPPorts;
        allowedUDPPorts = cfg.allowedUDPPorts;
      };
    };

    # Increase download buffer size for Nix
    nix.settings.download-buffer-size = 104857600; # 100MB
  };
}
