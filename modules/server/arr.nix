{ ... }:

let
  tz = "Asia/Colombo";
  puid = "1000"; # Verify with `id -u yasiru`
  pgid = "1000"; # Verify with `id -g yasiru`
  dlRoot = "/home/yasiru/Downloads/arr";
  mediaRoot = "/mnt/ext/arr";
  dockerBase = "/home/yasiru/docker";
  dnsOpts = [
    "--dns=8.8.8.8"
    "--dns=1.1.1.1"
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
    # Container configs & cache on SSD
    "d ${dockerBase}/qbittorrent/config 0775 yasiru users -"
    "d ${dockerBase}/prowlarr/config 0775 yasiru users -"
    "d ${dockerBase}/radarr/config 0775 yasiru users -"
    "d ${dockerBase}/sonarr/config 0775 yasiru users -"
    "d ${dockerBase}/jellyfin/config 0775 yasiru users -"
    "d ${dockerBase}/jellyfin/cache 0775 yasiru users -"
  ];

  virtualisation.oci-containers.containers = {
    qbittorrent = {
      image = "lscr.io/linuxserver/qbittorrent:latest";
      ports = [
        "8080:8080"
        "6881:6881"
        "6881:6881/udp"
      ];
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
      extraOptions = dnsOpts;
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
      extraOptions = dnsOpts;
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
      extraOptions = dnsOpts;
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
      extraOptions = dnsOpts;
    };

    jellyfin = {
      image = "lscr.io/linuxserver/jellyfin:latest";
      ports = [
        "8096:8096"
      ];
      volumes = [
        "${dockerBase}/jellyfin/config:/config"
        "${dockerBase}/jellyfin/cache:/cache:rw"
        "${mediaRoot}/movies:${mediaRoot}/movies:ro"
        "${mediaRoot}/tv-shows:${mediaRoot}/tv-shows:ro"
      ];
      environment = {
        TZ = tz;
        PUID = puid;
        PGID = pgid;
      };
      extraOptions = dnsOpts;
    };
  };
}