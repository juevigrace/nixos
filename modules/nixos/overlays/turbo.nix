# turbo-unwrapped 2.11.14 does not build with Rust >= 1.100 because the
# `box_patterns` feature was removed. Backport the upstream migration to
# `deref_patterns` (vercel/turborepo#14365) until nixpkgs updates turbo
# (NixOS/nixpkgs#607394).
#
# Drop this overlay once nixpkgs ships turbo >= 2.11.18.
_final: prev: {
  turbo-unwrapped = prev.turbo-unwrapped.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace crates/turborepo-cache/src/lib.rs \
          --replace-fail '#![feature(box_patterns)]' '#![feature(deref_patterns)]'
        substituteInPlace crates/turborepo-cache/src/multiplexer.rs \
          --replace-fail 'box turborepo_api_client::Error::CacheDisabled { .. },' \
            'deref!(turborepo_api_client::Error::CacheDisabled { .. }),'
        substituteInPlace crates/turborepo-lsp/src/lib.rs \
          --replace-fail '#![feature(box_patterns)]' '#![feature(deref_patterns)]' \
          --replace-fail 'Err(DaemonConnectorError::Handshake(box DaemonError::VersionMismatch(message)))' \
            'Err(DaemonConnectorError::Handshake(deref!(DaemonError::VersionMismatch(message))))'
      '';
  });
}
