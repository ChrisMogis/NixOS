{ config, pkgs, ... }:

{
  imports = [
    # Inclut le résultat de la détection matérielle (disques, partitions)
    ./hardware-configuration.nix
  ];

  # =========================================================================
  # 1. DÉMARRAGE ET NOYAU (Intel Wildcat Lake / Acer Swift 14)
  # =========================================================================
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Noyau récent pour le support matériel Wildcat Lake
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # =========================================================================
  # 2. MATÉRIEL, GRAPHIQUES (Xe3), AUDIO (SOF), BLUETOOTH, EMPREINTES & SSD
  # =========================================================================
  hardware.enableAllFirmware = true;
  hardware.cpu.intel.updateMicrocode = true;
  hardware.bluetooth.enable = true;

  # Accélération graphique et décodage vidéo matériel Intel
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      vpl-gpu-rt
    ];
  };

  # Audio moderne via PipeWire (compatible puces SoundWire / SOF)
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Gestion thermique, batterie et mises à jour firmware UEFI
  services.power-profiles-daemon.enable = true;
  services.thermald.enable = true;
  services.fwupd.enable = true;

  # Maintenance périodique du SSD NVMe
  services.fstrim.enable = true;

  # Lecteur d'empreintes digitales (fprintd)
  services.fprintd.enable = true;
  # Optionnel uniquement si le capteur n'est pas reconnu nativement :
  # services.fprintd.tod.enable = true;
  # services.fprintd.tod.driver = pkgs.libfprint-2-tod1-elan;

  # =========================================================================
  # 3. MÉMOIRE VIVE (Optimisation pour 8 Go de RAM)
  # =========================================================================
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50; # Crée un espace compressé d'environ 4 Go max en RAM
  };

  # Évite le gel du système en cas de saturation de la RAM + zram
  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;
    freeSwapThreshold = 10;
  };

  # =========================================================================
  # 4. RÉSEAU, LANGUE ET CLAVIER (France)
  # =========================================================================
  networking.hostName = "acer-swift14";
  networking.networkmanager.enable = true;

  time.timeZone = "Europe/Paris";
  i18n.defaultLocale = "fr_FR.UTF-8";
  console.keyMap = "fr";

  # =========================================================================
  # 5. ENVIRONNEMENT DE BUREAU (GNOME + Wayland)
  # =========================================================================
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  services.xserver.xkb = {
    layout = "fr";
    variant = "";
  };

  # Montage automatique des clés USB et emplacements réseau (requis par Déjà Dup)
  services.gvfs.enable = true;

  # Requis par gnomeExtensions.appindicator
  services.udev.packages = [ pkgs.gnome-settings-daemon ];

  # Allège GNOME en retirant les applications préinstallées superflues
  environment.gnome.excludePackages = with pkgs; [
    epiphany       # Navigateur GNOME Web (doublon avec Chrome)
    geary          # Client mail
    totem          # Lecteur vidéo
    gnome-tour     # Visite guidée
    gnome-contacts
    gnome-weather
    gnome-maps
    yelp           # Aide GNOME
  ];

  # =========================================================================
  # 6. IMPRESSION SANS FIL & SCANNER RÉSEAU/USB (CUPS + SANE + Avahi)
  # =========================================================================
  services.printing = {
    enable = true;
    browsed.enable = true;
    drivers = with pkgs; [
      cups-filters
      gutenprint # Secours uniquement si un vieux modèle Wi-Fi refuse l'IPP
    ];
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  hardware.sane = {
    enable = true;
    extraBackends = [ pkgs.sane-airscan ];
  };

  # =========================================================================
  # 7. UTILISATEUR ET PAQUETS (Euro-Office, Chrome, Déjà Dup, Scanner, GNOME)
  # =========================================================================
  nixpkgs.config.allowUnfree = true;

  users.users.chris = {
    isNormalUser = true;
    description = "Chris";
    extraGroups = [ "networkmanager" "wheel" "scanner" "lp" "input" ];
  };

  environment.systemPackages = with pkgs; [
    euro-office-desktopeditors   # Suite bureautique Euro-Office (Texte, Tableur, Présentation, PDF)
    google-chrome                # Navigateur Google Chrome
    deja-dup                     # Outil de sauvegarde Déjà Dup ("Sauvegardes")
    simple-scan                  # Logiciel de numérisation ("Numériseur de documents")
    gnome-tweaks                 # Ajustements avancés de GNOME
    gnomeExtensions.appindicator # Icônes d'applications en arrière-plan dans la barre supérieure
    gnomeExtensions.caffeine     # Empêche la mise en veille et l'extinction de l'écran
    vim
    wget
    git
  ];

  # =========================================================================
  # 8. MAINTENANCE SYSTÈME
  # =========================================================================
  nix.settings.auto-optimise-store = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  system.stateVersion = "26.11";
}