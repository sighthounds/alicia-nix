{ config, lib, pkgs, ... }:

let
  cfg = config.programs.alicia;
in
{
  options.programs.alicia = {
    enable = lib.mkEnableOption "Story of Alicia (Alicia private server)";

    gamePath = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/alicia";
      description = "Path to the Alicia game directory (managed by alicia-manager).";
    };

    fpsPatch = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = ''
        Path to a patched Alicia.exe (FPS unlock). Replaces Alicia-tag10.exe
        on every home-manager activation. Uses git skip-worktree to hide the
        change from the launcher's integrity check.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      pkgs.alicia-manager
      pkgs.alicia-runner
    ];

    # FPS patch: replace Alicia-tag10.exe on every activation
    home.activation.aliciaFpsPatch = lib.mkIf (cfg.fpsPatch != null) (
      lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if [ -d "${cfg.gamePath}/.git" ]; then
          cp -f "${cfg.fpsPatch}" "${cfg.gamePath}/Alicia-tag10.exe"
          chmod 644 "${cfg.gamePath}/Alicia-tag10.exe"
          ${pkgs.git}/bin/git -C "${cfg.gamePath}" update-index --skip-worktree Alicia-tag10.exe 2>/dev/null || true
        fi
      ''
    );

    xdg.desktopEntries.alicia-manager = {
      name = "Story of Alicia";
      comment = "Story of Alicia - Horse Racing Game";
      exec = "alicia-manager";
      icon = "alicia-manager";
      categories = [ "Game" ];
      terminal = false;
    };
  };
}
