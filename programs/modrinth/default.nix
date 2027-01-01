{
  helpers,
  lib,
  osConfig,
  pkgs,
  ...
}: let
  # Minecraft and Modrinth's other game processes inherit this environment.
  useNvidia = osConfig.networking.hostName == "laila";

  nvidiaArgs = [
    "--set" "__NV_PRIME_RENDER_OFFLOAD" "1"
    "--set" "__NV_PRIME_RENDER_OFFLOAD_PROVIDER" "NVIDIA-G0"
    "--set" "__GLX_VENDOR_LIBRARY_NAME" "nvidia"
    "--set" "__VK_LAYER_NV_optimus" "NVIDIA_only"
  ];

  # The nixpkgs wrapper only puts X11 libraries on LD_LIBRARY_PATH. With
  # SDL3, Minecraft's Java process also needs the Wayland client libraries;
  # otherwise SDL falls back to XWayland even when a Wayland session is
  # available. Adding them to the launcher's runtime dependencies makes them
  # available to every process Modrinth App starts.
  modrinth-app-base = pkgs.unstable.modrinth-app.overrideAttrs (old: {
    runtimeDependencies =
      old.runtimeDependencies
      + ":"
      + pkgs.lib.makeLibraryPath (with pkgs.unstable; [
        wayland
        libxkbcommon
        libdecor
      ]);
  });

  modrinth-app = pkgs.symlinkJoin {
    name = "modrinth-app-wayland";
    paths = [modrinth-app-base];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      mv "$out/bin/ModrinthApp" "$out/bin/.ModrinthApp-unwrapped"

      # X11 enforcement is disabled so SDL can select Wayland when available.
      makeWrapper "$out/bin/.ModrinthApp-unwrapped" "$out/bin/ModrinthApp" \
        --argv0 ModrinthApp \
        ${lib.escapeShellArgs (lib.optionals useNvidia nvidiaArgs)}
        # --set XDG_SESSION_TYPE x11 \
        # --set SDL_VIDEO_DRIVER x11
    '';
  };

  # Copy exported modpacks into the repo and open committed packs in
  # Modrinth App. See README.md in this directory.
  modrinth-pack = pkgs.writeShellApplication {
    name = "modrinth-pack";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.util-linux
    ];
    text = ''
      set -euo pipefail

      packs_dir="${helpers.repo}/programs/modrinth/packs"
      modrinth_app="${modrinth-app}/bin/ModrinthApp"

      usage() {
        cat <<'EOF'
      Usage:
        modrinth-pack add [FILE.mrpack ...]   Copy exports into programs/modrinth/packs/
                                              (no arguments: all .mrpack in ~/Downloads)
        modrinth-pack list                    List packs in programs/modrinth/packs/
        modrinth-pack import [PACK ...]       Open packs in Modrinth App
                                              (names may omit .mrpack; no arguments: all packs)
      EOF
      }

      cmd="''${1:-}"
      if [ -z "$cmd" ] || [ "$cmd" = "-h" ] || [ "$cmd" = "--help" ]; then
        usage
        exit 0
      fi
      shift

      case "$cmd" in
        add)
          if [ "$#" -eq 0 ]; then
            shopt -s nullglob
            files=("$HOME"/Downloads/*.mrpack)
            shopt -u nullglob
            if [ "''${#files[@]}" -eq 0 ]; then
              echo "No .mrpack files in $HOME/Downloads; pass files explicitly." >&2
              exit 1
            fi
          else
            files=("$@")
          fi

          mkdir -p "$packs_dir"
          for src in "''${files[@]}"; do
            case "$src" in
              *.mrpack) ;;
              *)
                echo "Not a .mrpack file: $src" >&2
                exit 1
                ;;
            esac
            if [ ! -f "$src" ]; then
              echo "No such file: $src" >&2
              exit 1
            fi

            dest="$packs_dir/$(basename "$src")"
            if [ "$src" -ef "$dest" ] 2>/dev/null; then
              echo "Already in packs: $(basename "$src")"
              continue
            fi
            cp -f "$src" "$dest"
            echo "Copied $(basename "$src") to programs/modrinth/packs/"
          done
          echo "Commit programs/modrinth/packs/ and push to share the pack(s)."
          ;;
        list)
          shopt -s nullglob
          packs=("$packs_dir"/*.mrpack)
          shopt -u nullglob
          if [ "''${#packs[@]}" -eq 0 ]; then
            echo "No packs in programs/modrinth/packs/."
            exit 0
          fi
          for pack in "''${packs[@]}"; do
            basename "$pack"
          done
          ;;
        import)
          if [ "$#" -eq 0 ]; then
            shopt -s nullglob
            files=("$packs_dir"/*.mrpack)
            shopt -u nullglob
            if [ "''${#files[@]}" -eq 0 ]; then
              echo "No packs in programs/modrinth/packs/." >&2
              exit 1
            fi
          else
            files=()
            for name in "$@"; do
              case "$name" in
                *.mrpack)
                  if [ -f "$name" ]; then
                    files+=("$name")
                  elif [ -f "$packs_dir/$name" ]; then
                    files+=("$packs_dir/$name")
                  else
                    echo "No such pack: $name" >&2
                    exit 1
                  fi
                  ;;
                *)
                  if [ -f "$packs_dir/$name.mrpack" ]; then
                    files+=("$packs_dir/$name.mrpack")
                  elif [ -f "$name" ]; then
                    files+=("$name")
                  else
                    echo "No such pack: $name" >&2
                    exit 1
                  fi
                  ;;
              esac
            done
          fi

          for pack in "''${files[@]}"; do
            echo "Opening $(basename "$pack") in Modrinth App..."
            setsid -f "$modrinth_app" "$pack" >/dev/null 2>&1
            sleep 1
          done
          ;;
        *)
          echo "Unknown command: $cmd" >&2
          usage >&2
          exit 2
          ;;
      esac
    '';
  };
in {
  # Minecraft mod manager and launcher (unfree), plus the modpack helper.
  home.packages = [modrinth-app modrinth-pack];
}
