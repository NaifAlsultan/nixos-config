{
  config,
  lib,
  pkgs,
  ...
}:

{
  programs.keepassxc.enable = true;

  # Not programs.keepassxc.settings: KeePassXC errors on every start when its
  # config is a read-only store link (home-manager#8257).
  home.activation.keepassxcSettings =
    let
      settings = (pkgs.formats.ini { }).generate "keepassxc.ini" {
        General = {
          ConfigVersion = 2;
          BackupBeforeSave = true;
        };
        PasswordGenerator = {
          Length = 20;
          SpecialChars = true;
        };
      };
    in
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run install -Dm644 ${settings} "${config.xdg.configHome}/keepassxc/keepassxc.ini"
    '';
}
