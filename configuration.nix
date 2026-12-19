{ config, lib, pkgs, inputs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  # Bootloader.
  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
    
    consoleLogLevel = 3;
    # initrd.verbose = false;
    # Early KMS: load the Intel GPU driver in the initrd so plymouth starts on
    # the real display instead of simpledrm and doesn't get torn down mid-boot.
    initrd.kernelModules = [ "i915" ];

    kernelParams = [
      "quiet"
      "rd.udev.log_level=3"
      "rd.systemd.show_status=auto"
    ];
    plymouth = {
      enable = true;
      theme = "v0idshil";
      # The initrd's fontconfig only knows this single file, so the script's
      # font name must match it ("CaskaydiaMono Nerd Font Bold").
      font = "${pkgs.nerd-fonts.caskaydia-mono}/share/fonts/truetype/NerdFonts/CaskaydiaMono/CaskaydiaMonoNerdFont-Bold.ttf";

      themePackages = [
        (pkgs.runCommand "plymouth-v0idshil-theme" {} ''
          themeDir=$out/share/plymouth/themes/v0idshil
          mkdir -p $themeDir

          cp ${./plymouth-v0idshil/v0idshil.script} $themeDir/v0idshil.script

          # Paths must point into the store; the NixOS plymouth module then
          # rewrites them to the initrd location.
          substitute ${./plymouth-v0idshil/v0idshil.plymouth} \
              $themeDir/v0idshil.plymouth \
              --replace-fail "@themeDir@" "$themeDir"
        '')
      ];
    };
  };

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  hardware.bluetooth.enable = true;
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;


  # Enable Flakes
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Set your time zone.
  time.timeZone = "Asia/Kolkata";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_IN";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_IN";
    LC_IDENTIFICATION = "en_IN";
    LC_MEASUREMENT = "en_IN";
    LC_MONETARY = "en_IN";
    LC_NAME = "en_IN";
    LC_NUMERIC = "en_IN";
    LC_PAPER = "en_IN";
    LC_TELEPHONE = "en_IN";
    LC_TIME = "en_IN";
  };

  # Enable the X11 windowing system.
  services.xserver = {
    enable = false;
    autoRepeatDelay = 200;
    autoRepeatInterval = 35;
  };

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = false;
  services.desktopManager.gnome.enable = false;

  programs.niri.enable = true;
  # services.displayManager.sddm.wayland.enable = true;

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        user = "greeter";
        command = "${pkgs.tuigreet}/bin/tuigreet --cmd niri-session";
      };
    };
    # greetd quits plymouth itself (below) instead of waiting for it.
    greeterManagesPlymouth = true;
  };

  # Keep the splash up until greetd actually starts: don't quit plymouth at
  # multi-user.target; greetd quits it right before launching, retaining the
  # last frame on screen until tuigreet draws over it.
  systemd.services.plymouth-quit.wantedBy = lib.mkForce [ ];
  systemd.services.plymouth-quit-wait.wantedBy = lib.mkForce [ ];
  systemd.services.greetd.serviceConfig.ExecStartPre =
    "-${config.boot.plymouth.package}/bin/plymouth quit --retain-splash";

  xdg.portal.enable = true;
  xdg.portal.wlr.enable = true;

  # # Configure keymap in X11
  # services.xserver.xkb = {
  #   layout = "us";
  #   variant = "";
  # };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  programs.zsh.enable = true;

  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  virtualisation = {
    containers.enable = true;
    podman = {
      enable = true;
      dockerCompat = false; # ensures podman isn't aliased as docker
      defaultNetwork.settings.dns_enabled = true; # Required for containers under podman-compose to be able to talk to each other.
    };
  };

  virtualisation.docker.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.v0idshil = {
    isNormalUser = true;
    description = "Sushil Kumar";
    extraGroups = [ "networkmanager" "wheel" "docker" "podman"];
    shell = pkgs.zsh;
    packages = with pkgs; [
    #  thunderbird
    ];
  };

  # Install firefox.
  programs.firefox.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # a compatibility layer that allows running pre-compiled, unpatched dynamically linked binaries from other Linux distributions
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
  ];

  services.udisks2.enable = true; # for enabling mounting support
  services.gvfs.enable = true; # for enabling mounting support
  security.polkit.enable = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
    curl
    git
    nix-output-monitor # live build/download progress for os-sw.sh
    nvd # package version diff between generations
    tree
    zoxide
    fzf
    bat
    polkit_gnome

    # niri
    xwayland-satellite
    alacritty
    fuzzel
    swaybg
    inputs.noctalia.packages."x86_64-linux".default
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.intone-mono
    nerd-fonts.caskaydia-mono
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Enable Ollama daemon
  services.ollama.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?

}
