{ lib
, writeShellApplication
, wineWow64Packages
, winetricks
}:

writeShellApplication {
  name = "alicia-runner";

  runtimeInputs = [
    wineWow64Packages.staging
    winetricks
  ];

  text = ''
    export WINEPREFIX="''${WINEPREFIX:-$HOME/.local/share/alicia/wineprefix}"

    if [ ! -d "$WINEPREFIX" ]; then
      echo "Initializing Wine prefix at $WINEPREFIX..."
      wineboot --init
    fi

    exec wine "$@"
  '';

  meta = with lib; {
    description = "Wine wrapper for running Alicia executables directly";
    platforms = [ "x86_64-linux" ];
    mainProgram = "alicia-runner";
  };
}
