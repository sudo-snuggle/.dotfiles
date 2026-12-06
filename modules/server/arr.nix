{ pkgs, ... }:

let
  tz = "Asia/Colombo";
  puid = "1000"; # Verify with `id -u yasiru`
  pgid = "1000"; # Verify with `id -g yasiru`
  dlRoot = "/home/yasiru/Downloads/arr";
  mediaRoot = "/mnt/ext/arr";
  dockerBase = "/home/yasiru/docker";
  netName = "arr-net";
  dnsOpts = [
    "--dns=8.8.8.8"
    "--dns=1.1.1.1"
  ];
  netOpts = dnsOpts ++ [
    "--network=${netName}"
  ];
in
{
  systemd.tmpfiles.rules = [
    # SSD staging folders (active downloads)
    "d ${dlRoot} 0775 yasiru users -"
    "d ${dlRoot}/movies 0775 yasiru users -"
    "d ${dlRoot}/tv 0775 yasiru users -"
    # HDD library folders (only accessed on import & playback)
    "d ${mediaRoot} 0775 yasiru users -"
    "d ${mediaRoot}/movies 0775 yasiru users -"
    "d ${mediaRoot}/tv-shows 0775 yasiru users -"
    "d ${mediaRoot}/telegram 0775 yasiru users -"
    
    # Container configs & cache on SSD
    "d ${dockerBase}/qbittorrent/config 0775 yasiru users -"
    "d ${dockerBase}/prowlarr/config 0775 yasiru users -"
    "d ${dockerBase}/radarr/config 0775 yasiru users -"
    "d ${dockerBase}/sonarr/config 0775 yasiru users -"
    "d ${dockerBase}/jellyfin/config 0775 yasiru users -"
    "d ${dockerBase}/jellyfin/cache 0775 yasiru users -"
  ];

  systemd.services.arr-permissions = {
    description = "Ensure ownership and read/write permissions for *arr directories";
    after = [ "systemd-tmpfiles-setup.service" ];
    requires = [ "systemd-tmpfiles-setup.service" ];
    before = [
      "docker-qbittorrent.service"
      "docker-prowlarr.service"
      "docker-radarr.service"
      "docker-sonarr.service"
      "docker-jellyfin.service"
    ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      for dir in "${mediaRoot}" "${dlRoot}" "${dockerBase}"; do
        if [ -e "$dir" ]; then
          ${pkgs.coreutils}/bin/chown -R ${puid}:${pgid} "$dir"
          ${pkgs.coreutils}/bin/chmod -R u+rwX,g+rwX "$dir"
        fi
      done
    '';
  };

  systemd.services.docker-network-arr = {
    description = "Ensure ${netName} Docker bridge network exists";
    after = [ "docker.service" ];
    requires = [ "docker.service" ];
    before = [
      "docker-qbittorrent.service"
      "docker-prowlarr.service"
      "docker-radarr.service"
      "docker-sonarr.service"
      "docker-jellyfin.service"
    ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${pkgs.docker}/bin/docker network inspect ${netName} >/dev/null 2>&1 || \
        ${pkgs.docker}/bin/docker network create ${netName}
    '';
  };

  virtualisation.oci-containers.containers = {
    qbittorrent = {
      image = "lscr.io/linuxserver/qbittorrent:latest";
      ports = [
        "260:8080"
        "6881:6881"
        "6881:6881/udp"
      ];
      autoStart = false;
      volumes = [
        "${dockerBase}/qbittorrent/config:/config"
        "${dlRoot}:${dlRoot}:rw"
      ];
      environment = {
        TZ = tz;
        PUID = puid;
        PGID = pgid;
        WEBUI_PORT = "8080";
      };
      extraOptions = netOpts;

    };

    prowlarr = {
      image = "lscr.io/linuxserver/prowlarr:latest";
      ports = [
        "9696:9696"
      ];
      volumes = [
        "${dockerBase}/prowlarr/config:/config"
      ];
      environment = {
        TZ = tz;
        PUID = puid;
        PGID = pgid;
      };
      extraOptions = netOpts;
    };

    radarr = {
      image = "lscr.io/linuxserver/radarr:latest";
      ports = [
        "7878:7878"
      ];
      volumes = [
        "${dockerBase}/radarr/config:/config"
        "${dlRoot}:${dlRoot}:rw"
        "${mediaRoot}/movies:${mediaRoot}/movies:rw"
      ];
      environment = {
        TZ = tz;
        PUID = puid;
        PGID = pgid;
      };
      extraOptions = netOpts;
    };

    sonarr = {
      image = "lscr.io/linuxserver/sonarr:latest";
      ports = [
        "8989:8989"
      ];
      volumes = [
        "${dockerBase}/sonarr/config:/config"
        "${dlRoot}:${dlRoot}:rw"
        "${mediaRoot}/tv-shows:${mediaRoot}/tv-shows:rw"
      ];
      environment = {
        TZ = tz;
        PUID = puid;
        PGID = pgid;
      };
      extraOptions = netOpts;
    };

    jellyfin = {
      image = "lscr.io/linuxserver/jellyfin:latest";
      ports = [
        "8096:8096"
      ];
      volumes = [
        "${dockerBase}/jellyfin/config:/config"
        "${dockerBase}/jellyfin/cache:/cache:rw"
        "${mediaRoot}/movies:${mediaRoot}/movies:rw"
        "${mediaRoot}/tv-shows:${mediaRoot}/tv-shows:rw"
        "/mnt/ext/music-vid:/music-vid:rw"
        "/mnt/ext/telegram:/downloads"
      ];
      environment = {
        TZ = tz;
        PUID = puid;
        PGID = pgid;
      };
      extraOptions = netOpts;
    };
  };
}