{ pkgs, ... }: {
  # All Rust tooling lives here. Toolchains are managed by rustup so versions
  # can be pinned per project. The Nix rustup package already exposes the
  # rustc, cargo, and rust-analyzer proxies in the profile's bin, so no PATH
  # tweak is needed. Mason does not install rust-analyzer (see the Neovim
  # lsp.lua config), letting the rustup proxy match the active toolchain.
  #
  # After the first switch, install the default toolchain and components:
  #   rustup default stable
  #   rustup component add rust-src rust-analyzer
  home.packages = [pkgs.rustup];
}
