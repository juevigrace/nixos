# TablePlus: use the current upstream .deb.
#
# nixpkgs carries TablePlus 0.1.308, whose URL on deb.tableplus.com now 404s;
# its Wayback Machine fallback is currently rate limited (HTTP 429), so the
# source fetch fails. Upstream now publishes 27.6.2-410 with the same layout.
#
# Drop this overlay once nixpkgs ships a TablePlus version that builds.
_final: prev: {
  tableplus = prev.tableplus.overrideAttrs (old: {
    version = "27.6.2-410";

    src = prev.fetchurl {
      url = "https://deb.tableplus.com/debian/22/pool/main/t/tableplus/tableplus_27.6.2-410_amd64.deb";
      hash = "sha256-w742fXLIpiCvS8xZqDbyAneGMuPecK5J1mQHZxYp7QA=";
    };

    buildInputs = (old.buildInputs or []) ++ [
      prev.libepoxy
      prev.json-glib
    ];
  });
}
