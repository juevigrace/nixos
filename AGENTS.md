# Agent instructions

Shared NixOS configuration for `tear` and `laila`.

## Commit and push finished work

- After completing a task, commit your changes and push them to
  `origin/master`. Do not leave finished work uncommitted or unpushed.
- Stage only the files changed for the task. Leave unrelated dirty files alone,
  in particular existing `flake.lock` changes from flake updates that were not
  part of the request.
- If the push is rejected because `origin/master` moved (for example commits
  from the other host), fetch and integrate the remote commits first; never
  force-push.
- Use the repo's commit style: `<area>: <summary>` in lowercase, for example
  `waybar: keep network icon visible when disconnected`.

## Repo conventions

- Programs live under `programs/` (one file or folder each), services under
  `services/`.
- Shared Home Manager config is imported by `users/juevigrace/home.nix`; gate
  host differences on `osConfig.networking.hostName`.
- Never commit secrets, tokens, private keys, browser profile backups, or
  mutable app state/user data (see `.gitignore` and `README.md`).
