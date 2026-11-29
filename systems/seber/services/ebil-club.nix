{ lib, pkgs, ... }:

let
  tls = {
    forceSSL = true;
    sslCertificate = "/run/agenix/ssl-ebil-cert";
    sslCertificateKey = "/run/agenix/ssl-ebil-key";
  };

  mkSite =
    {
      name,
      sshPubkeys,
      canonical ? null,
      customPaths ? { },
    }:
    let
      defaultHost = "${name}.ebil.club";
      servedHost = if canonical != null then canonical else defaultHost;

      home = "/var/ebil.club/${name}";
      rootDir = "${home}/root";

      customLocations = lib.mapAttrs' (dir: p: {
        name = "/${dir}/";
        value = {
          alias = "${home}/${p}/";
          extraConfig = ''
            try_files $uri $uri/ =404;
          ''
          + lib.optionalString (dir == "xrpc") ''
            default_type application/json;
          '';
        };
      }) customPaths;
    in
    {
      services.nginx.virtualHosts = {
        "${servedHost}" = (
          {
            locations = {
              "/" = {
                root = rootDir;
                index = "index.html";
                extraConfig = "try_files $uri $uri/ =404;";
              };
              "= /" = {
                extraConfig = ''
                  if ($http_user_agent ~* "curl") {
                    return 302 /index.txt;
                  }
                '';
              };
              "/index.txt" = {
                root = rootDir;
                extraConfig = "try_files /index.txt @curl_fallback;";
              };
              "@curl_fallback".return =
                "200 'hi! this site is best viewed in a web browser :3 if u still want to curl it, try setting a different user-agent header'";
            }
            // customLocations;
            extraConfig = "error_page 404 /404.html;";
          }
          // tls
        );
      }
      // lib.optionalAttrs (canonical != null) {
        "${defaultHost}" = (
          {
            locations."/".return = "307 https://${canonical}$request_uri";
          }
          // tls
        );
      };

      users = {
        groups."${name}" = { };
        users."${name}" = {
          inherit home;
          createHome = false;
          isNormalUser = true;
          hashedPassword = "!";
          group = name;
          openssh.authorizedKeys.keys = map (
            key:
            ''command="${pkgs.rrsync}/bin/rrsync ~",restrict,no-agent-forwarding,no-port-forwarding,no-pty,no-user-rc,no-X11-forwarding ${key}''
          ) sshPubkeys;
        };
      };

      systemd.tmpfiles.rules = [
        "d ${home} 0750 ${name} nginx -"
        "d ${home}/root 2750 ${name} nginx -"
      ]
      ++ lib.mapAttrsToList (dir: _: "d ${home}/${dir} 2750 ${name} nginx -") customPaths;
    };
in
{
  imports = [
    (mkSite {
      name = "glorp.channel";
      sshPubkeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID9feAlrIVPuVS28tz54/m7pZkjHHL5aVhV2qwBPPceT"
      ];
      canonical = "glorp.channel";
    })
    (mkSite {
      name = "seba";
      sshPubkeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN7xlBanf8BNQXosqGT5QroBntpFUsy3g12fO/fPE414"
      ];
    })
    (mkSite {
      name = "evergarden";
      sshPubkeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAyvnWmxdPq+ztt2GevfT+Yc4E6X/uSHc4tfD2nwc1vq"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIObkVYhnLifnkE+0N07BH9mu0WJ1WWoGg3WM8wNn2ar"
      ];
      canonical = "evergarden.moe";
      customPaths = {
        gitea = "gitea";
        userstyles = "userstyles";

        ".well-known" = "bsky-feed/.well-known";
        "xrpc" = "bsky-feed/xrpc";
      };
    })
    (mkSite {
      name = "nunikii";
      sshPubkeys = [
        "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDY0nHqaw1FriPBnK/hsdVGO69RGu6k/FAYNtUmYCEUS3MN0+loQWRwV2zk0KlWwIP/sMtWH/QjX5oNGpSt9Oj9jmfjgdPkQcl+4B/u93V6wK6Xl+5FufkXbtzENakPQVLX4INyZ9gViuRE4eguPFeRYSckcboxfeqlM24OUT7gvtn4r3z6c0Yx8qit/GVn1F7/ozi0lrSGknEVFUr3ewoQZWm7rpd9SjbTutqLtX6quEQzn6GG/wNxUodnIPwflGgBlfzej2SekuzLvnE1VfaaBvzOZei4VdvY7JrbKN+zlkmuKtEaZB7fkwOxegHsFRxLjSzLasI84wbWt38KTlDxPLjWPq62rJZOnI1XILCUamt9fSTraDfYeHeTCjrlKKctX0l4fvMLG4ZE1wHsELShisZuN4dPb1BqTgEL3s7n60kXG4TTUbo/frXocVf7PX1QINfnWkUPXT4fWkhYV0XALqBpnXs9XJXbk7dCWoWIuwm8+R2svcGvdiIrVGMy9cCP4bIqNzZ7NlOAvIysgmnLcv5GsTv7YfBXrJFnBXScsacqJaH3BLVg+zVYXKvokjZJ0mEa260aMqJDS7lK+xbnBhwH3B+tOAaR7ZoB0c1j2JyFOjTLL9K1uw0dRyQB4b0ZWQ08ByNi1rYT/FHBHU/Jl1rocEUgwmUDFNFufIMwZQ=="
      ];
    })
    (mkSite {
      name = "thegail";
      canonical = "thegail.site";
      sshPubkeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHv4+Cmr0TOacEbIr1pex01VjJLL4Cpec3DPWFP+sxXt"
      ];
    })
    (mkSite {
      name = "cookie";
      sshPubkeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGFRfLSeKvR3RYJWKwfF7gRTs16kdVI0aoXjyAPZltNo"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIES+h7LSJ/ckcKgpz+cndpn1XAHBnMjuCCVGGVFLUE76"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHRcdBmZZAwCp/2CNn3odzENRZLoGRUwoEi/XP3awpQv"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJHAyxFHqRdt/uQLqNK5yOXSjALKYAnNXJxilyP0wZ7l"
      ];
    })
  ];

  services.nginx.virtualHosts = {
    "_" = {
      locations."/".return = "307 https://ebil.club";
      locations."/.well-known/atproto-did" = {
        proxyPass = "http://100.95.14.93";
        extraConfig = ''
          proxy_ssl_server_name on;
          proxy_set_header Host $host;
          proxy_set_header X-Forwarded-Host $host;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;
        '';
      };
      default = true;
    }
    // tls;

    "git.ebil.club" = {
      locations."/".return = "307 https://git.koi.rip$request_uri";
    }
    // tls;

    "ebil.club" = {
      locations = {
        "/" = {
          root = "/var/ebil.club/ebil.club";
          index = "index.html";
          extraConfig = "try_files $uri $uri/ =404;";
        };
      };
      extraConfig = "error_page 404 /404.html;";
    }
    // tls;
  };

  systemd.tmpfiles.rules = [
    "d /var/ebil.club 0755 root root -"
    "d /var/ebil.club/ebil.club 2750 koi nginx -"
  ];
}
