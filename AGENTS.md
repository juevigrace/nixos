# Agent instructions

Shared NixOS configuration for `tear` and `laila`.

## Commit and push finished work

- After completing a task, commit your changes and push them to
  `origin/master`. Do not leave finished work uncommitted or unpushed.
- Stage only the files changed for the task; stage explicit paths and do not
  use `git add -A` or `git add .`. Leave unrelated dirty files alone, in
  particular existing `flake.lock` changes from flake updates that were not
  part of the request.
- If the push is rejected because `origin/master` moved (for example commits
  from the other host), fetch and integrate the remote commits first; never
  force-push.
- Use the repo's commit style: `<area>: <summary>` in lowercase, for example
  `waybar: keep network icon visible when disconnected`.

## Repo conventions

- Programs live under `programs/` (one file or folder each), services under
  `services/`. Keep per-program documentation in the module folder when a
  behavior or workflow needs explanation.
- Prefer the stable package set (`pkgs.*`); use `pkgs.unstable.*` only for a
  package that needs unstable. User-level CLI/desktop tools belong in
  `programs/`; system-wide packages belong in `modules/nixos/default.nix`.
- Shared Home Manager config is imported by `users/juevigrace/home.nix`; gate
  host differences on `osConfig.networking.hostName` (or put them in the
  host's files under `hosts/`).
- Config files linked with `helpers.liveConfig` are editable in the repo and
  take effect without a rebuild (reload the affected program). Package and
  service changes need `./scripts/rebuild`.
- Never commit secrets, tokens, private keys, browser profile backups, or
  mutable app state/user data (see `.gitignore` and `README.md`). For example,
  Modrinth App live state (`~/.local/share/ModrinthApp`, `app.db`, caches,
  sessions) stays local; only `.mrpack` exports under
  `programs/modrinth/packs/` are tracked.

## Checks

- Run `nix flake check --no-build` to evaluate both hosts after changing Nix
  modules. `nix-instantiate --parse <file>` is a quick syntax check.
- `./scripts/rebuild` switches the current host; `./scripts/update` updates
  flake inputs.
- Keep `README.md` and module `README.md` files in sync with behavior changes,
  and check off `TODO.md` items when finished.
