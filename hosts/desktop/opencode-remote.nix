{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  hm = config.home-manager.users.naif;
  stateDir = "/var/lib/opencode-remote";
  workspace = "/home/naif/remote";
  shared = "/home/naif/shared";
  port = 4096;
  url = "http://127.0.0.1:${toString port}";
  passwordFile = "/var/lib/opencode-remote-password/password";

  opencode = hm.programs.opencode.package;
  serverClient = pkgs.symlinkJoin {
    name = "opencode-remote-client";
    paths = [ opencode ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/opencode --add-flags "--server ${url}"
    '';
  };
  agentBrowser = inputs.agent-browser.packages.${pkgs.stdenv.hostPlatform.system}.default;
  desktop = "${hm.home.path}/bin/opencode-desktop";
  profiles = "${hm.xdg.dataHome}/agent-browser/profiles";
  claude = hm.programs.claude-code.finalPackage;

  configDir = pkgs.linkFarm "opencode-remote-config" (
    lib.mapAttrsToList (name: file: {
      name = lib.removePrefix "opencode/" name;
      path = file.source;
    }) (lib.filterAttrs (name: file: file.enable && lib.hasPrefix "opencode/" name) hm.xdg.configFile)
  );

  gitConfig = pkgs.writeText "opencode-remote-gitconfig" (
    lib.generators.toGitINI {
      inherit (hm.programs.git.settings) user;
      init.defaultBranch = "main";
    }
  );

  startServer = pkgs.writeShellScript "start-opencode-remote" ''
    OPENCODE_PASSWORD="$(< "$CREDENTIALS_DIRECTORY/password")"
    export OPENCODE_PASSWORD
    exec ${opencode}/bin/opencode serve --hostname 127.0.0.1 --port ${toString port}
  '';

  opencodeRemote = pkgs.writeShellApplication {
    name = "opencode-remote";
    runtimeInputs = [
      opencode
      pkgs.curl
      pkgs.jq
      pkgs.qrencode
      agentBrowser
      config.services.tailscale.package
    ];
    text = ''
      url=${url}

      case "''${1-}" in
        pair)
          password=$(< ${passwordFile})
          host=$(tailscale status --json | jq -r '.Self.DNSName | rtrimstr(".")')
          code=$(curl -fsS -u "opencode:$password" -X POST "$url/api/pair" | jq -r .code)
          link="https://$host/auth/connect/$code"
          qrencode -t ansiutf8 "$link"
          echo "$link"
          echo "The link works once, within 5 minutes. The app or browser then stays signed in for 30 days."
          ;;
        desktop)
          OPENCODE_SERVER_PASSWORD=$(< ${passwordFile}) exec ${desktop} --server "$url" --directory ${workspace} "''${@:2}"
          ;;
        claude-login)
          cd /
          HOME=${stateDir} exec ${claude}/bin/claude auth login
          ;;
        browser-login)
          agent-browser login "''${2-main}"
          echo "If the profile is new, restart the server so its agents see it:"
          echo "  sudo systemctl restart opencode-remote"
          ;;
        help | -h | --help)
          echo "usage: opencode-remote [pair | desktop | claude-login | browser-login [name] | OPENCODE ARGS...]"
          echo
          echo "  pair          print a one-time pairing link and QR code for the app or a browser"
          echo "  desktop       open OpenCode Desktop on the sandboxed server in ~/remote"
          echo "  claude-login  sign the server in to Claude"
          echo "  browser-login [name]"
          echo "                sign in to sites in your agent-browser profile (default: main),"
          echo "                which the server's agents share"
          echo "  (otherwise)   run opencode against the sandboxed server, in ~/remote"
          echo "                unless already in ~/remote or ~/shared"
          ;;
        *)
          case "$PWD" in
            ${workspace} | ${workspace}/* | ${shared} | ${shared}/*) ;;
            *) cd ${workspace} ;;
          esac
          OPENCODE_PASSWORD=$(< ${passwordFile}) exec opencode --server "$url" "$@"
          ;;
      esac
    '';
  };
in
{
  environment.systemPackages = [
    opencodeRemote
    (pkgs.makeDesktopItem {
      name = "ai.opencode.remote";
      desktopName = "OpenCode Remote";
      exec = "${opencodeRemote}/bin/opencode-remote desktop";
      icon = "ai.opencode.desktop";
      startupWMClass = "ai.opencode.desktop";
      terminal = false;
      categories = [ "Development" ];
    })
  ];

  services.tailscale.enable = true;

  systemd.tmpfiles.rules = [
    "d ${workspace} 0700 naif users - -"
    "d ${stateDir}/.config 0700 naif users - -"
    "d ${stateDir}/.local 0700 naif users - -"
    "d ${stateDir}/.local/share 0700 naif users - -"
    "d ${stateDir}/.local/share/agent-browser 0700 naif users - -"
    "d ${profiles} 0700 naif users - -"
  ];

  systemd.services.opencode-remote-password = {
    description = "Generate the password of the remote OpenCode server";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      Group = "wheel";
      StateDirectory = "opencode-remote-password";
      StateDirectoryMode = "0750";
      UMask = "0027";
    };
    script = ''
      if [[ ! -s ${passwordFile} ]]; then
        head -c 24 /dev/urandom | base64 | tr '+/' '-_' > ${passwordFile}.new
        mv ${passwordFile}.new ${passwordFile}
      fi
    '';
  };

  systemd.services.opencode-remote = {
    description = "OpenCode server for remote access, sandboxed to ~/remote and ~/shared";
    wantedBy = [ "multi-user.target" ];
    requires = [ "opencode-remote-password.service" ];
    wants = [ "network-online.target" ];
    after = [
      "network-online.target"
      "opencode-remote-password.service"
    ];
    path = [
      serverClient
      claude
      pkgs.git
      pkgs.typst
      "/run/current-system/sw"
    ]
    ++ hm.programs.opencode.extraPackages;
    environment = {
      HOME = stateDir;
      GIT_CONFIG_GLOBAL = gitConfig;
      # Chrome's sandbox needs namespaces, which would also be open to the agent's shell. Without it, an exploited
      # renderer gets no more than the agent already has, inside this unit.
      AGENT_BROWSER_CHROME_ARGS = "--no-sandbox";
    };
    serviceConfig = {
      Type = "simple";
      User = "naif";
      Group = "users";
      StateDirectory = "opencode-remote";
      StateDirectoryMode = "0700";
      WorkingDirectory = workspace;
      LoadCredential = "password:${passwordFile}";
      ExecStart = "${pkgs.tini}/bin/tini -- ${startServer}";
      Restart = "always";
      RestartSec = 10;

      ProtectHome = "tmpfs";
      PrivatePIDs = true;
      InaccessiblePaths = [
        "-/run/user"
        "-/run/dbus"
      ];
      BindPaths = [
        workspace
        shared
        "${profiles}:${stateDir}/.local/share/agent-browser/profiles"
      ];
      BindReadOnlyPaths = [ "${configDir}:${stateDir}/.config/opencode" ];

      IPAddressDeny = [
        "link-local"
        "multicast"
        "10.0.0.0/8"
        "172.16.0.0/12"
        "192.168.0.0/16"
        "100.64.0.0/10"
        "fc00::/7"
      ];
      IPAddressAllow = [
        "100.100.100.100"
        "fd7a:115c:a1e0::53"
      ];

      NoNewPrivileges = true;
      CapabilityBoundingSet = "";
      ProtectSystem = "strict";
      PrivateTmp = true;
      PrivateDevices = false;
      DevicePolicy = "closed";
      DeviceAllow = [
        "/dev/dri/renderD128 rw"
        "/dev/dri/card1 rw"
      ];
      SupplementaryGroups = [ "video" ];
      SystemCallFilter = [ "~@raw-io" ];
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectKernelLogs = true;
      ProtectControlGroups = true;
      ProtectClock = true;
      ProtectHostname = true;
      ProtectProc = "invisible";
      RestrictSUIDSGID = true;
      RestrictNamespaces = true;
      RestrictRealtime = true;
      LockPersonality = true;
      RestrictAddressFamilies = [
        "AF_UNIX"
        "AF_INET"
        "AF_INET6"
        "AF_NETLINK"
      ];
      SystemCallArchitectures = "native";
    };
  };

  systemd.services.opencode-remote-serve = {
    description = "Serve the remote OpenCode server over tailnet-only HTTPS";
    wantedBy = [ "multi-user.target" ];
    wants = [
      "tailscaled.service"
      "opencode-remote.service"
    ];
    after = [
      "tailscaled.service"
      "opencode-remote.service"
    ];
    serviceConfig = {
      Type = "simple";
      ExecStartPre = "${config.services.tailscale.package}/bin/tailscale wait --timeout=30s";
      ExecStart = "${config.services.tailscale.package}/bin/tailscale serve --yes --https=443 ${url}";
      Restart = "always";
      RestartSec = 30;
    };
  };
}
