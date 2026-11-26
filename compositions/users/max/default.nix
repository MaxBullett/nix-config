{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (lib) mkIf mkMerge;
  userName = "max";
  secretKey = "passwords/${userName}";

in
mkMerge [
  {
    sops.secrets = {
      "${secretKey}" = {
        sopsFile = "${inputs.nix-secrets}/users/${userName}/secrets.yaml";
        neededForUsers = true;
      };
      "ssh/id_ed25519/private" = {
        sopsFile = "${inputs.nix-secrets}/users/${userName}/secrets.yaml";
        path = "/home/${userName}/.ssh/id_ed25519";
        mode = "0600";
        owner = userName;
      };
      "ssh/id_ed25519/public" = {
        sopsFile = "${inputs.nix-secrets}/users/${userName}/secrets.yaml";
        path = "/home/${userName}/.ssh/id_ed25519.pub";
        mode = "0644";
        owner = userName;
      };
      "ssh/work-config" = {
        sopsFile = "${inputs.nix-secrets}/users/${userName}/secrets.yaml";
        mode = "0600";
        owner = userName;
      };
      "atuin/key" = {
        sopsFile = "${inputs.nix-secrets}/users/${userName}/secrets.yaml";
        mode = "0600";
        owner = userName;
      };
      "atuin/session" = {
        sopsFile = "${inputs.nix-secrets}/users/${userName}/secrets.yaml";
        mode = "0600";
        owner = userName;
      };
    };

    users.users.${userName} = {
      isNormalUser = true;
      extraGroups = lib.flatten [
        "wheel"
        (lib.optional (config.networking.networkmanager.enable or false) "networkmanager")
        (lib.optional (config.virtualisation.docker.enable or false) "docker")
        (lib.optional (config.hardware.sane.enable or false) "scanner")
      ];
      hashedPasswordFile = config.sops.secrets."${secretKey}".path;
    };

    home-manager.users.${userName} = {
      domains = {
        shell = {
          nushell = {
            enable = true;
            shellAliases = {
              doco = "docker compose";
              jc = "journalctl";
              sc = "systemctl";
              edit = "hx";
              helix = "hx";
            };
          };
          starship.enable = true;
          atuin = {
            enable = true;
            sync = {
              enable = true;
              keyFile = config.sops.secrets."atuin/key".path;
              sessionFile = config.sops.secrets."atuin/session".path;
            };
          };
          carapace.enable = true;
          zoxide.enable = true;
        };

        editors.helix.enable = true;

        security = {
          ssh = {
            enable = true;
            extraConfig = ''
              Include ${config.sops.secrets."ssh/work-config".path}
            '';
            settings = {
              "github.com" = {
                IdentityFile = "~/.ssh/id_ed25519";
                IdentitiesOnly = true;
              };
              "10.10.10.101" = {
                User = "root";
                IdentityFile = "~/.ssh/id_ed25519";
                IdentitiesOnly = true;
              };
            };
          };
        };

        development = {
          direnv.enable = true;
          git = {
            enable = true;
            settings = {
              user = {
                name = "MaxBullett";
                email = "31956266+MaxBullett@users.noreply.github.com";
              };
            };
            signing = {
              enable = true;
              key = "~/.ssh/id_ed25519.pub";
            };
            lfs.enable = true;
          };
          github-cli.enable = true;
          claude = {
            code.enable = true;
            desktop.enable = true;
          };
          thinkrail.enable = true;
          jetbrains = {
            pycharm.enable = true;
            ideaUltimate.enable = true;
          };
          python.enable = true;
          node.enable = true;
        };

        tools = {
          yazi.enable = true;
          ripgrep.enable = true;
          xelatex.enable = true;
          screenshot-ocr = {
            enable = true;
            enableLanguages = [
              "deu"
              "eng"
              "fra"
              "rus"
            ];
          };
        };

        desktop.xdg = {
          enable = true;

          # Ephemeral - persisted on /persist
          desktop = {
            path = "desktop";
            mountPoint = "/persist";
          };
          download = {
            path = "downloads";
            mountPoint = "/persist";
          };
          publicShare = {
            path = "public";
            mountPoint = "/persist";
          };
          templates = {
            path = "templates";
            mountPoint = "/persist";
          };

          # Important data - persisted on /preserve (snapshotted)
          documents = {
            path = "documents";
            mountPoint = "/preserve";
          };
          music = {
            path = "music";
            mountPoint = "/preserve";
          };
          pictures = {
            path = "pictures";
            mountPoint = "/preserve";
          };
          videos = {
            path = "videos";
            mountPoint = "/preserve";
          };
        };

        applications = {
          firefox.enable = true;
          obs-studio = {
            enable = true;
            enableVirtualCamera = true;
          };
          figma-linux.enable = true;
          proton-pass.enable = true;
          vlc.enable = true;
          flatpak = {
            enable = true;
            bundlePackages = [
              {
                appId = "com.nuvio.media.desktop";
                url = "https://github.com/NuvioMedia/NuvioDesktop/releases/download/0.1.25-alpha/Nuvio-Linux-x86_64-0.1.25-alpha.flatpak";
                hash = "sha256-jTf5o0oEPxrW0UvCg7W7PDFyPBoxm4R4fS3rVp7RW/k=";
              }
            ];
          };
        };
      };

      home = {
        username = userName;
        homeDirectory = "/home/${userName}";
        stateVersion = "25.05";
      };
    };
  }

  # Custom directory persistence (non-XDG directories)
  (mkIf (config.domains.storage.btrfs.preservation.enable or false) {
    domains.storage.btrfs.preservation.mounts = {
      "/persist".users.${userName} = {
        directories = [
          {
            directory = "code";
            how = "symlink";
          }
          ".local/share/fonts"
        ];
        files = [ ];
      };
      "/preserve".users.${userName} = {
        directories = [
          {
            directory = "work";
            how = "symlink";
          }
        ];
        files = [ ];
      };
    };
  })
]
