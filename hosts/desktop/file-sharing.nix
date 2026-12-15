{
  systemd.tmpfiles.rules = [
    "d /home/naif/shared 0700 naif users - -"
  ];

  services.samba = {
    enable = true;
    openFirewall = false;
    nmbd.enable = false;
    winbindd.enable = false;

    settings = {
      global = {
        "server role" = "standalone server";
        "map to guest" = "never";
        "smb ports" = "445";
        "hosts allow" = "127.0.0.1 ::1 100.64.0.0/10 fd7a:115c:a1e0::/48";
        "hosts deny" = "ALL";
      };

      shared = {
        path = "/home/naif/shared";
        browseable = "yes";
        "read only" = "no";
        "guest ok" = "no";
        "valid users" = "naif";
        "vfs objects" = "streams_xattr";
        "create mask" = "0600";
        "directory mask" = "0700";
      };
    };
  };

  services.tailscale = {
    enable = true;
    openFirewall = true;
  };

  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 445 ];
}
