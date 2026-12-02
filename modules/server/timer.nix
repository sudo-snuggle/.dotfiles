{ pkgs, ... }:

let
  musicDir = "/home/yasiru/.d/Music";
in
{
  systemd.timers.docker-0030 = {
    description = "Start scheduled Docker containers at 12:30 AM";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 00:30:00";
      Persistent = false;
      AccuracySec = "1s";
    };
  };

  systemd.services.docker-0030 = {
    description = "12:30 AM Docker start";
    after = [ "docker.service" ];
    wants = [ "docker.service" ];
    path = with pkgs; [ docker systemd bash coreutils ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "docker-0030" ''
        set -euo pipefail

        systemctl start docker-pinchflat
        systemctl start docker-qbittorrent
      '';
    };
  };

  systemd.timers.docker-0630 = {
    description = "Stop scheduled Docker containers at 06:30 AM";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 06:30:00";
      Persistent = false;
      AccuracySec = "1s";
    };
  };

  systemd.services.docker-0630 = {
    description = "06:30 AM Docker stop";
    after = [ "docker.service" ];
    wants = [ "docker.service" ];
    path = with pkgs; [ docker systemd bash coreutils ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "docker-0630" ''
        set -euo pipefail

        systemctl stop docker-pinchflat
        systemctl stop docker-qbittorrent
      '';
    };
  };

  systemd.timers.music-organize = {
    description = "Run music organize and enrich scripts daily at 12:30 AM";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 00:30:00";
      Persistent = false;
      AccuracySec = "1s";
    };
  };

  systemd.services.music-organize = {
    description = "Daily Music Organize & Enrich";
    after = [ "docker-0030.service" ];
    wants = [ "docker-0030.service" ];
    path = with pkgs; [ python3 bash coreutils ];
    serviceConfig = {
      Type = "oneshot";
      User = "yasiru";
      WorkingDirectory = musicDir;
      ExecStart = pkgs.writeShellScript "music-organize" ''
        set -euo pipefail

        cd ${pkgs.lib.escapeShellArg musicDir}
        python3 -u stage1_organize.py
        python3 -u stage2_enrich.py
      '';
    };
  };




  systemd.timers.docker-qbit-keepalive = {
    description = "Start qBittorrent every 10 minutes between 3 AM and 5 AM";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 03,04:00,10,20,30,40,50:00";
      Persistent = false;
      AccuracySec = "1s";
    };
  };

  systemd.services.docker-qbit-keepalive = {
    description = "Ensure docker-qbittorrent is running";
    after = [ "docker.service" ];
    wants = [ "docker.service" ];
    path = with pkgs; [ systemd ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.systemd}/bin/systemctl start docker-qbittorrent";
    };
  };
}