{ requireFile }:

requireFile {
  name = "Alicia.exe";
  hash = "sha256-oF1R7wSayVna75vtCGmPih0FAO7fVIhwj/HTZTpbTWg=";
  message = ''
    The FPS unlock patch (Alicia.exe) is not bundled in this repo.
    DM Chrommd or Sighthound on Discord for a copy, then add it to the nix store:

      nix-store --add-fixed sha256 Alicia.exe
  '';
}
