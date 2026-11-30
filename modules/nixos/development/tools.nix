# Development tools configuration
{ config, lib, pkgs, ... }:

let
  cfg = config.modules.development.tools;
in
{
  options.modules.development.tools = {
    enable = lib.mkEnableOption "development tools";

    enableLSP = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable Language Server Protocol servers";
    };

    enableFormatters = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable code formatters";
    };

    enableDebuggers = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable debuggers";
    };

    enableNeovim = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable Neovim editor";
    };

    enableTerraform = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable Terraform";
    };

    enableWireshark = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable Wireshark network analyzer";
    };

    enablePrisma = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable Prisma ORM support";
    };
  };

  config = lib.mkIf cfg.enable {
    # Enable Neovim system-wide
    programs.neovim.enable = cfg.enableNeovim;

    # Enable Wireshark
    programs.wireshark = lib.mkIf cfg.enableWireshark {
      enable = true;
      package = pkgs.wireshark;
    };

    environment.systemPackages = with pkgs;
      # Core development tools
      [
        git
        gh
        vim
        curl
        wget
        jq
        fd
        tree
        sqlite
        fzf
        skim
        ripgrep
        direnv
        devbox
        entr
        parallel
      ]

      # LSP servers
      ++ (lib.optionals cfg.enableLSP [
        nil  # Nix LSP
        vscode-langservers-extracted        # html/css/json/eslint servers
        nginx-language-server
        sqls
        # TODO(2026-10-05): semgrep commented out to unbreak the rebuild on
        # nixpkgs 8c6b395. semgrep 1.172.0 pins `pyjwt~=2.13.0` but this pin
        # ships pyjwt 2.14.0, so pythonRuntimeDepsCheckHook rejects the wheel:
        #   "pyjwt~=2.13.0 not satisfied by version 2.14.0"
        # Not cached either (404) — hydra fails the same build, so waiting does
        # not help; nixpkgs has to relax the bound upstream.
        # Restore by deleting this comment, or re-apply the one-line override in
        # `git stash list` -> "wip: anyio/semgrep overrides + pgadmin pin ...",
        # which sets pythonRelaxDeps = [ "pyjwt" ] (2.14 is a compatible minor
        # bump; semgrep only uses pyjwt for app-token auth).
        # Check: p.semgrep cached again? -> 200 means upstream fixed it.
        # semgrep
        marksman
        graphql-language-service-cli        # graphql-lsp — (graphql +lsp)
        terraform-ls                        # terraform LSP (terraform-mode)
        dockerfile-language-server          # docker-langserver — (docker +lsp)
      ])

      # Formatters
      ++ (lib.optionals cfg.enableFormatters [
        stylua
        alejandra
        kulala-fmt
        pgformatter
        shfmt
        taplo
        dfmt
        sqlfluff
      ])

      # Debuggers
      ++ (lib.optionals cfg.enableDebuggers [
        vscode-js-debug
        vscode-extensions.firefox-devtools.vscode-firefox-debug
      ])

      # Terraform
      ++ (lib.optionals cfg.enableTerraform [
        terraform
      ])

      # Linters
      ++ [
        # TODO: hadolint 2.15.1 fails to build in pinned nixpkgs (language-docker needs time>=1.12.2,<1.14; not cached). Check: re-enable after flake update once cache.nixos.org has it.
        # hadolint     # Dockerfile (flycheck dockerfile-hadolint)
        libxml2      # xmllint
        shellcheck   # shell — bash-language-server shells out to it for diagnostics
        tflint       # Terraform (flycheck terraform-tflint)
        yamllint     # YAML (flycheck yaml-yamllint)
      ]

      # Misc tools
      ++ [
        # gnupg comes from the security module (next to gpg-agent config)
        openssl
        zip
        unzip
        gzip
        util-linux
        lsof
        xclip
        sonar-scanner-cli
        ngrok
        sshpass
        audit
      ]

      # Playwright (E2E testing)
      # google-chrome is referenced by the systemd.tmpfiles rule below that satisfies
      # playwright-cli's hardcoded /opt/google/chrome/chrome lookup on Linux.
      ++ [
        playwright-driver
        google-chrome
      ]

      # Prisma
      ++ (lib.optionals cfg.enablePrisma [
        prisma
        prisma-engines
      ]);

    # playwright-cli hardcodes /opt/google/chrome/chrome for the "chrome" channel on Linux
    # (--browser only accepts chrome|firefox|webkit|msedge, no chromium, no env override).
    # Symlink it to the Nix-managed google-chrome so the lookup resolves.
    systemd.tmpfiles.rules = [
      "d /opt               0755 root root - -"
      "d /opt/google        0755 root root - -"
      "d /opt/google/chrome 0755 root root - -"
      "L+ /opt/google/chrome/chrome - - - - ${pkgs.google-chrome}/bin/google-chrome-stable"
    ];

    # Session variables for editors/tools
    environment.sessionVariables = {
      EDITOR = "nvim";
      PAGER = "less";
      BROWSER = "firefox";
      FILE_MANAGER = "ranger";
      PDF_VIEWER = "zathura";
      TERMINAL = "kitty";
    };

    environment.variables = lib.mkMerge [
      # Prisma environment variables
      (lib.mkIf cfg.enablePrisma {
        PRISMA_SCHEMA_ENGINE_BINARY = "${pkgs.prisma-engines}/bin/schema-engine";
        PRISMA_QUERY_ENGINE_BINARY = "${pkgs.prisma-engines}/bin/query-engine";
        PRISMA_QUERY_ENGINE_LIBRARY = "${pkgs.prisma-engines}/lib/libquery_engine.node";
      })

      # Playwright: point npm playwright-core at Nix-built browsers instead of
      # letting it download glibc-linked ones that can't run on NixOS.
      # Browsers match playwright-driver's version — npm playwright-core must be
      # on the same minor version to resolve them (older versions keep working
      # via CHROME_PATH / the chrome channel, unaffected by these vars).
      {
        PLAYWRIGHT_BROWSERS_PATH = "${pkgs.playwright-driver.browsers}";
        PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "true";
      }
    ];
  };
}
