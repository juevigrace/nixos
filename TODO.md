# Streaming projects TODO

Goal: build our own streaming tools instead of learning off-the-shelf overlay
services. Initial scope is chat, follows, and alerts across Twitch, Kick,
YouTube, and TikTok.

## Ground rules

- **Independent projects.** Each tool gets its own codebase/process and works
  on its own. No project depends on another, and none requires OBS to run.
- **OBS integration is deferred.** These may eventually be installed as OBS
  plugins or integrated some other way; that is not decided yet. Each project
  should work standalone first, without requiring OBS. Current OBS setup lives
  in `programs/obs-studio/`.
- **Never commit credentials.** API keys, client secrets, OAuth access/refresh
  tokens, and channel IDs stay outside the repo (for example in
  `~/.config/<project>/` or an untracked env file). Do not put secrets in Nix
  files; the Nix store is world-readable.
- **Check platform APIs before building.** Chat, follow, and alert support
  differs per platform and changes over time. Prefer official APIs, note quotas
  and ToS limits, and fall back only where necessary.

## Platform notes

- [ ] **Twitch** — check Helix/EventSub and IRC for chat, follows, subs, bits,
      and raids.
- [ ] **YouTube** — check Data API live chat and subscriptions/memberships
      (no direct "follow" equivalent); watch quota limits.
- [ ] **Kick** — verify current official API/OAuth and event/chat options.
- [ ] **TikTok** — verify what live chat/follow/alert data is officially
      available; support may be limited.

## Projects

### 1. Unified multi-platform chat

- [ ] Connect to live chat on each supported platform.
- [ ] Normalize messages into one format: platform, timestamp, author, badges,
      emotes, and text.
- [ ] Combine all chats into one feed, with optional per-platform filtering.
- [ ] Later/stretch: send messages from one place, moderation tools, chat log.

### 2. Follows tracker

- [ ] Listen for new follows on each platform (or the closest equivalent).
- [ ] Keep a local history and show recent follows and totals.
- [ ] Handle platforms that do not provide real-time or historical follow data.
- [ ] Later/stretch: include subs/memberships and export history.

### 3. Alerts

- [ ] Listen for alert-worthy events per platform: follows, subs/memberships,
      donations/tips, raids, etc. where available.
- [ ] Queue alerts so they do not overlap and support a test mode.
- [ ] Make each platform/event type configurable (visual and sound).
- [ ] Keep alerts usable on their own, independent of the follows tracker.

## Later

- [ ] Decide how each project integrates with OBS (plugin, browser source,
      local API, etc.) once the standalone tools exist.
- [ ] Consider a small shared config/credential helper only if duplication
      becomes painful; do not couple the projects just for this.
- [ ] Consider additional platforms or events beyond the initial four.

## Modrinth instances

- [x] Move `programs/modrinth.nix` to `programs/modrinth/default.nix` and
      document the modpack workflow: export instances from Modrinth App as
      `.mrpack` files under `programs/modrinth/packs/`, commit them, and import
      them on the other machine.
- [x] Keep Modrinth App's live state out of the repo (`~/.local/share/ModrinthApp`,
      `app.db`, caches, and sessions). Optionally add a small helper script to
      copy new exports into `packs/` and open them with `ModrinthApp`.
