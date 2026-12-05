{ pkgs, inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    (inputs.import-tree ./system)
    ./home/manager.nix
    (inputs.import-tree ./services)
    (inputs.import-tree ./programs)
    (inputs.import-tree ./hardware)
  ];

  swapDevices = [
    {
      device = "/dev/disk/by-uuid/040029bd-d2f5-491a-a841-fc11e6438fdc";
    }
  ];

  security.rtkit.enable = true;
  security.polkit.enable = true;
  security.pam.services = {
    login.fprintAuth = false;
    kde.fprintAuth = false;
    login.enableKwallet = true;
    sddm.enableKwallet = true;
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.permittedInsecurePackages = [
    "pnpm-10.34.0"
  ];

  virtualisation.docker = {
    enable = true;
  };

  # zoom issues on sway
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };

  users.users.aditya = {
    isNormalUser = true;
    description = "aditya";
    extraGroups = [
      "networkmanager"
      "wheel"
      "kvm"
    ];
    packages = with pkgs; [
      kdePackages.kate
    ];
  };

  nix.settings = {
    substituters = [
      "https://wrangler.cachix.org"
      "https://claude-code.cachix.org"
    ];
    trusted-public-keys = [
      "wrangler.cachix.org-1:N/FIcG2qBQcolSpklb2IMDbsfjZKWg+ctxx0mSMXdSs="
      "claude-code.cachix.org-1:YeXf2aNu7UTX8Vwrze0za1WEDS+4DuI2kVeWEE4fsRk="
    ];
  };

  environment.systemPackages = with pkgs; [
    kdePackages.kwallet
    kdePackages.kwallet-pam
    # inputs.pano-scrobbler.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.antigravity-nix.packages.x86_64-linux.google-antigravity-cli
    # cloudflare-warp
    wl-clipboard
    # inputs.wrangler.packages.x86_64-linux.wrangler
    android-file-transfer
    claude-code
  ];

  fonts.packages = with pkgs; [
    adwaita-fonts
    andika
    agave
  ];
}
