{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    systems.url = "github:nix-systems/default";
    pre-commit-hooks.url = "github:cachix/pre-commit-hooks.nix";
    ignoreBoy.url = "github:Ookiiboy/ignoreBoy";
    # Non-flake
    editorconfig.url = "github:Ookiiboy/editor-config/";
    editorconfig.flake = false;
  };

  outputs = {
    self,
    systems,
    nixpkgs,
    pre-commit-hooks,
    editorconfig,
    ignoreBoy,
    ...
  }: let
    forAllSystems = nixpkgs.lib.genAttrs (import systems);
  in {
    packages = forAllSystems (system: let
      pkgs = import nixpkgs {inherit system;};
    in rec {
      default = katrain;
      katrain = pkgs.python3Packages.buildPythonPackage rec {
        pname = "KaTrain";
        version = "v1.17.0";
        name = "${pname}-${version}";
        src = pkgs.fetchFromGitHub {
          owner = "sanderland";
          repo = "katrain";
          rev = "${version}";
          hash = "sha256-2DHamhxsOPKldRVxKHUoGKZn1Ao9l4D+TB4NkroixbA=";
        };
        nativeBuildInputs = with pkgs.python3Packages; [
          hatchling
          hatch-vcs
          uv-dynamic-versioning
        ];

        propagatedBuildInputs = with pkgs; [
          python313Packages.kivy
          python313Packages.chardet
          python313Packages.docutils
          python313Packages.screeninfo
          python313Packages.urllib3
          self.packages.${system}.kivymd
          self.packages.${system}.ffpyplayer
        ];
        pyproject = true;
        build-system = with pkgs.python3Packages; [setuptools];
      };
      kivymd = pkgs.python3Packages.buildPythonPackage rec {
        pname = "kivymd";
        version = "0.104.1";
        src = pkgs.fetchFromGitHub {
          owner = "kivymd";
          repo = "KivyMD";
          rev = "${version}";
          hash = "sha256-qWiZ5bKw4gQtTvhe4w0Cadk17TbFFQWC0hvSFz9K4xA=";
        };
        propagatedBuildInputs = with pkgs; [
          python313Packages.kivy
          python313Packages.hatchling
          python313Packages.pillow
        ];
        pyproject = true;
        build-system = with pkgs.python3Packages; [setuptools];
      };
      ffpyplayer = pkgs.python3Packages.buildPythonPackage {
        pname = "ffpyplayer";
        version = "4.5.3";
        format = "wheel";
        src = pkgs.fetchurl {
          url = "https://files.pythonhosted.org/packages/e2/ab/2fc7817e12e0498a17b3fd86710ff32252df73e32cce8cbb5c4780063875/ffpyplayer-4.5.3-cp313-cp313-manylinux_2_17_x86_64.manylinux2014_x86_64.whl";
          hash = "sha256-WGsEzVmxvDp1nZdy3igRckgOFmd4aTR0JJrh4SVKQn8=";
        };
      };
    });

    formatter = forAllSystems (system: let
      pkgs = import nixpkgs {inherit system;};
    in
      pkgs.alejandra);
    checks = forAllSystems (system: {
      pre-commit-check = pre-commit-hooks.lib.${system}.run {
        src = ./.;
        hooks = {
          # Nix
          alejandra.enable = true;
          deadnix.enable = true;
          statix.enable = true;
          flake-checker.enable = true;
          # JSON
          check-json.enable = true;
          # Generic - .editorconfig
          editorconfig-checker.enable = true;
        };
      };
    });
    devShells = forAllSystems (system: let
      pkgs = import nixpkgs {inherit system;};
      ignoreSettings = {
        github.languages = [];
        extraConfig = ''
          .pre-commit-config.yaml
          .editorconfig
        '';
      };
    in {
      default = pkgs.mkShell {
        # Environment Variables
        ENV = "dev";
        name = "Development_Shell";
        shellHook = ''
          if [ ! -d ".git" ]; then git init; fi
          ln -sf ${editorconfig}/.editorconfig ./.editorconfig
          ${self.checks.${system}.pre-commit-check.shellHook}
          ${ignoreBoy.lib.${system}.gitignore ignoreSettings}
        '';

        buildInputs = self.checks.${system}.pre-commit-check.enabledPackages;
      };
    });
  };
}
