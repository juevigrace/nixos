# Modrinth App

`default.nix` installs Modrinth App with the Wayland client libraries added to
its runtime dependencies, so Minecraft's SDL/Java process can use Wayland
instead of falling back to XWayland. On `laila` the wrapper also exports the
NVIDIA PRIME offload variables so Minecraft runs on the discrete GPU.

## Modpack workflow

Only exported modpacks are tracked in this repo. Export each instance from
Modrinth App as an `.mrpack` and keep it under `programs/modrinth/packs/`.

1. In Modrinth App, open the instance menu and choose **Export** to save an
   `.mrpack` file (usually into `~/Downloads`).
2. Copy the export into the repo with the helper:
   ```sh
   modrinth-pack add ~/Downloads/MyPack.mrpack
   # or copy every .mrpack from ~/Downloads:
   modrinth-pack add
   ```
   `modrinth-pack list` shows the committed packs.
3. Commit and push the new pack:
   ```sh
   git add programs/modrinth/packs/MyPack.mrpack
   git commit -m "modrinth: add MyPack modpack"
   git push
   ```
4. On the other machine, pull and import it:
   ```sh
   git pull
   modrinth-pack import          # all packs in programs/modrinth/packs/
   modrinth-pack import MyPack   # one pack; the .mrpack suffix is optional
   ```
   `modrinth-pack import` opens each pack with Modrinth App; accept the import
   prompt in the app. You can also open a pack directly:
   ```sh
   ModrinthApp ~/Projects/nixos/programs/modrinth/packs/MyPack.mrpack
   ```
5. Re-export over the same filename after changing the instance and commit
   again to update it. Use a new filename (for example `MyPack-1.2.mrpack`) if
   you want to keep the previous export alongside.

## Live state stays local

Modrinth App's mutable state lives in `~/.local/share/ModrinthApp` (`app.db`,
caches, cookies, sessions, profiles, and instance data), with database backups
under `~/.local/share/Modrinth`. Never copy that directory into the repo and
never commit `app.db`, caches, sessions, or instance folders. Only `.mrpack`
exports under `programs/modrinth/packs/` are tracked; `.gitignore` ignores
other `.mrpack` files and non-pack files in `packs/`.

Instances and worlds are local to each machine. An `.mrpack` contains the
modpack manifest and overrides, not saves or screenshots, so move those
separately if needed and keep them out of git.
