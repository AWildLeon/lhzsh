{
  description = "LHZSH zsh configuration";

  inputs = {
    # The zsh plugins are git submodules under plugins/ (kept current by
    # Dependabot); fetch `self` with them so the package can use them directly.
    self.submodules = true;

    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      flake-parts,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];

      perSystem =
        {
          lib,
          pkgs,
          system,
          ...
        }:
        let
          lhzsh = import ./package.nix {
            inherit lib pkgs;
            src = self;
          };
        in
        {
          packages = {
            inherit lhzsh;
            default = lhzsh;
          };

          apps = {
            lhzsh = {
              type = "app";
              program = "${lhzsh}/bin/lhzsh";
            };
            default = self.apps.${system}.lhzsh;
          };
        };

      flake = {
        overlays.default = final: prev: {
          lhzsh = self.packages.${final.stdenv.hostPlatform.system}.lhzsh;
        };

        nixosModules.default =
          {
            config,
            lib,
            pkgs,
            ...
          }:
          let
            cfg = config.programs.lhzsh;
            package = cfg.package;
          in
          {
            options.programs.lhzsh = {
              enable = lib.mkEnableOption "LHZSH zsh configuration";
              package = lib.mkOption {
                type = lib.types.package;
                default = import ./package.nix {
                  inherit lib pkgs;
                  src = self;
                };
                defaultText = lib.literalExpression "inputs.lhzsh.packages.${pkgs.stdenv.hostPlatform.system}.lhzsh";
                description = "LHZSH package to install and source for interactive zsh shells.";
              };
              dataDir = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                description = "Writable directory for LHZSH state. If null, LHZSH chooses a per-user default at shell startup.";
              };
            };

            config = lib.mkIf cfg.enable {
              environment.systemPackages = [
                package
                pkgs.fastfetch-unwrapped
                # Normally installed by programs.zsh.enableCompletion, which we force off below.
                pkgs.nix-zsh-completions
              ];

              environment.pathsToLink = [ "/share/zsh" ];

              # Keep zsh registered as a system shell, but disable every bit of
              # NixOS's own zsh management so it contributes nothing to the
              # interactive config. LHZSH is fully self-contained (history,
              # compinit, completion, prompt, keybindings, aliases) and is the
              # single source of truth. With all the managed sections emptied,
              # nothing follows our interactiveShellInit to override LHZSH.
              programs.zsh = {
                enable = true;
                enableGlobalCompInit = lib.mkForce false;
                enableCompletion = lib.mkForce false;
                enableBashCompletion = lib.mkForce false;
                enableLsColors = lib.mkForce false;
                syntaxHighlighting.enable = lib.mkForce false;
                autosuggestions.enable = lib.mkForce false;
                promptInit = lib.mkForce "";
                setOptions = lib.mkForce [ ];
                shellAliases = lib.mkForce { };
                interactiveShellInit = lib.mkAfter ''
                  ${lib.optionalString (
                    cfg.dataDir != null
                  ) "export LHZSH_DATA_DIR=${lib.escapeShellArg cfg.dataDir}"}
                  source ${package}/share/lhzsh/config
                '';
              };
            };
          };

        homeManagerModules.default =
          {
            config,
            lib,
            pkgs,
            ...
          }:
          let
            cfg = config.programs.lhzsh;
            package = cfg.package;
          in
          {
            options.programs.lhzsh = {
              enable = lib.mkEnableOption "LHZSH zsh configuration";
              package = lib.mkOption {
                type = lib.types.package;
                default = import ./package.nix {
                  inherit lib pkgs;
                  src = self;
                };
                defaultText = lib.literalExpression "inputs.lhzsh.packages.${pkgs.stdenv.hostPlatform.system}.lhzsh";
                description = "LHZSH package to install and source for interactive zsh shells.";
              };
              dataDir = lib.mkOption {
                type = lib.types.str;
                default = "${config.xdg.dataHome}/lhzsh";
                description = "Writable directory for LHZSH state.";
              };
            };

            config = lib.mkIf cfg.enable {
              home.packages = [ package ];
              programs.fastfetch.enable = true;
              programs.fastfetch.package = pkgs.fastfetch-unwrapped;
              programs.zsh.enable = true;
              programs.zsh.initContent = lib.mkAfter ''
                export LHZSH_DATA_DIR=${lib.escapeShellArg cfg.dataDir}
                source ${package}/share/lhzsh/config
              '';
            };
          };
      };
    };
}
