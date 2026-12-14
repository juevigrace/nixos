{
  description = "Shared NixOS config for tear (desktop) and laila (laptop)";

  # CachyOS EAC packages are prebuilt; this cache avoids compiling the
  # matching NVIDIA userspace and kernel packages locally.
  nixConfig = {
    extra-substituters = ["https://cache.lantian.pub/lantian"];
    extra-trusted-public-keys = ["lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="];
  };

  inputs = {
    # Latest stable release.
    #
    # If you ever want the WHOLE system on unstable, change this to
    #   "github:nixos/nixpkgs/nixos-unstable"
    # and change home-manager below to "master", then run:
    #   nix flake update
    #
    # For normal day-to-day use you do NOT need to do that: the overlay in
    # modules/nixos/default.nix gives you `pkgs.unstable.<package>` while the
    # rest of the system stays on stable.
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";

    # A second nixpkgs, used only for packages explicitly selected with
    # `pkgs.unstable.<name>`. This does not replace the stable package set.
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    # Home Manager tracks the same stable release as nixpkgs above.
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Wallpaper picker/daemon with a built-in Wallhaven browser and Matugen
    # integration. It ships prebuilt binaries, so this does not compile Rust.
    skwd-wall = {
      url = "github:liixini/skwd-wall/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # Prebuilt nix-index database for `command-not-found` / `nix-locate`.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Official native Linux Epic Games Launcher, packaged from Epic's .deb
    # with a multi-arch FHS runtime and updated daily. Follows our unstable
    # nixpkgs, which is the revision this flake currently tests against.
    epic-games-launcher = {
      url = "github:Hy4ri/epic-games-launcher-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Latest PokéBonk release metadata. The AppImage URL and hash are read
    # from this file at evaluation time, so no update script is needed.
    pokebonk-release = {
      type = "file";
      url = "https://github.com/CharcherGit/pokebonk-app/releases/latest/download/latest-linux.yml";
      flake = false;
    };

    # CachyOS-signed EAC kernel and bootloader packages. This flake refreshes
    # its prebuilt packages daily, so `nix flake update` keeps EAC current.
    cachyos = {
      url = "github:xddxdd/nix-cachyos-kernel";
    };
  };

  outputs = {
    nixpkgs,
    home-manager,
    ...
  } @ inputs: let
    # Hosts own their hardware and base system, and import the users they
    # need. The users then import the programs and services they want.
    mkHost = host:
      nixpkgs.lib.nixosSystem {
        specialArgs = {inherit inputs;};

        modules = [
          # Per-host system + hardware configuration. The host also imports
          # modules/nixos and the users it needs.
          ./hosts/${host}

          # Home Manager as a NixOS module (not standalone).
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = ".bkp";
              extraSpecialArgs = {inherit inputs;};
            };
          }
        ];
      };
  in {
    nixosConfigurations = {
      tear = mkHost "tear";
      laila = mkHost "laila";
    };
  };
}
