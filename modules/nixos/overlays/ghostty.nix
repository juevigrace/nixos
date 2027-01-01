# Ghostty: only allow inline (t=d) data for the kitty graphics protocol.
#
# The file-based transmission mediums (t=f, t=t, t=s) let any process that can
# write escape sequences to the terminal -- for example, a server you SSH
# into -- probe local files for existence/size, hang the terminal on FIFOs,
# and unlink matching files in the temp dir or /dev/shm. There is no upstream
# fix in a release yet (ghostty-org/ghostty#15603), so restrict loading to
# `t=d`. Well-behaved clients fall back to inline image data, which still
# works.
#
# Drop this overlay once a Ghostty release restricts the file mediums itself.
_final: prev: {
  ghostty = prev.ghostty.overrideAttrs (old: {
    postPatch =
      (old.postPatch or "")
      + ''
        substituteInPlace src/termio/Termio.zig \
          --replace-fail '.allWithTempDir(global.tmpDirPath())' '.direct'
      '';
  });
}
