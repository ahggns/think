{
  description = "think - keep your computer awake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    pyproject-nix = {
      url = "github:pyproject-nix/pyproject.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    uv2nix = {
      url = "github:pyproject-nix/uv2nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.pyproject-nix.follows = "pyproject-nix";
    };
    pyproject-build-systems = {
      url = "github:pyproject-nix/build-system-pkgs";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.pyproject-nix.follows = "pyproject-nix";
      inputs.uv2nix.follows = "uv2nix";
    };
  };

  outputs = { self, nixpkgs, flake-utils, pyproject-nix, uv2nix, pyproject-build-systems }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        lib = pkgs.lib;

        # Python and uv versions pinned by flake.lock; update with: nix flake update
        python = pkgs.python314;

        workspace = uv2nix.lib.workspace.loadWorkspace { workspaceRoot = ./.; };
        overlay = workspace.mkPyprojectOverlay { sourcePreference = "wheel"; };
        editableOverlay = workspace.mkEditablePyprojectOverlay { root = "$REPO_ROOT"; };

        # Some PyAutoGUI deps are old sdist-only packages that use setuptools
        # without declaring it — add it explicitly for each.
        setuptoolsOverrides = final: prev:
          lib.genAttrs
            [ "mouseinfo" "pyautogui" "pygetwindow" "pyrect" "pyscreeze" "pytweening" ]
            (name: prev.${name}.overrideAttrs (old: {
              nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.setuptools ];
            }));

        pythonSet = (pkgs.callPackage pyproject-nix.build.packages {
          inherit python;
        }).overrideScope (lib.composeManyExtensions [
          pyproject-build-systems.overlays.wheel
          overlay
          setuptoolsOverrides
        ]);

        devPythonSet = pythonSet.overrideScope editableOverlay;
      in
      {
        packages.default = pkgs.writeShellScriptBin "think" ''
          exec ${pythonSet.mkVirtualEnv "think-env" workspace.deps.default}/bin/think "$@"
        '';

        devShells.default = pkgs.mkShell {
          packages = [
            (devPythonSet.mkVirtualEnv "think-dev-env" workspace.deps.all)
            pkgs.uv
            pkgs.direnv
            pkgs.nix-direnv
          ];
          env = {
            UV_NO_SYNC = "1";
            UV_PYTHON = python.interpreter;
            UV_PYTHON_DOWNLOADS = "never";
          };
          shellHook = ''
            unset PYTHONPATH
            export REPO_ROOT=$(git rev-parse --show-toplevel)
          '';
        };
      }
    );
}
