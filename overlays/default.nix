# This file defines overlays
{ inputs, ... }: {

  # This one brings our custom packages from the 'pkgs' directory
  additions = final: _prev: import ../pkgs final.pkgs;

  # This one contains whatever you want to overlay
  # You can change versions, add patches, set compilation flags, anything really.
  # https://nixos.wiki/wiki/Overlays
  modifications = final: prev: {
    # example = prev.example.overrideAttrs (oldAttrs: rec {
    # ...
    # });

    freetube = prev.freetube.overrideAttrs (old: rec {
      version = "0.26.1";
      src = final.fetchFromGitHub {
        owner = "FreeTubeApp";
        repo = "FreeTube";
        tag = "v${version}-beta";
        hash = "sha256-usQGw3BSiAhzUpFgew+bo50K2s4bSCJk0CvwLXnae20=";
      };
      pnpmDeps = old.pnpmDeps.override {
        inherit version src;
        hash = "sha256-7cxg384UNK7hIGlwxwxXpn6z8nERmb62Wb9j7MsOfbE=";
      };
    });

    # TODO(2026-12-14) Remove once https://github.com/NixOS/nixpkgs/pull/599058 is merged
    filen-desktop =
      (prev.filen-desktop.override { electron = final.electron_43; }).overrideAttrs
        (old: rec {
          version = "3.0.55";
          src = final.fetchFromGitHub {
            owner = "FilenCloudDienste";
            repo = "filen-desktop";
            rev = "v${version}";
            hash = "sha256-c6MUwGcE7ZZZUsGoHOc90F3iav8xHoMwF5JGhMvZHKo=";
          };
          npmDeps = final.fetchNpmDeps {
            inherit src;
            name = "filen-desktop-${version}-npm-deps";
            hash = "sha256-/4cBOcySnCFadJxNOgB4DOBDAh43+lvcmOIecj3z7YQ=";
          };
          postPatch =
            builtins.replaceStrings [ ''"electron": "^43.0.0"'' ] [ ''"electron": "^43.8.12"'' ]
              old.postPatch;
        });

    # TODO(2026-12-28) Remove once nixpkgs fixes proton-vpn's pythonMetadataCheck (dist is proton_vpn_gtk_app)
    proton-vpn = prev.proton-vpn.overrideAttrs { dontCheckPythonMetadata = true; };

    # TODO(2026-12-28) Remove once nixpkgs ships footage >= 1.4.0 (1.3.2's ashpd 0.8 fails on rustc 1.100)
    footage = prev.footage.overrideAttrs (old: rec {
      version = "1.4.0";
      src = final.fetchFromGitLab {
        owner = "adhami3310";
        repo = "Footage";
        tag = "v${version}";
        hash = "sha256-QQAKmNTfk4EVvk1oHmKf+cQRy+izWS46j6M33FU6z0c=";
      };
      cargoDeps = final.rustPlatform.fetchCargoVendor {
        inherit (old) pname;
        inherit version src;
        hash = "sha256-sdKNxz7ZBQG03od7B6HqtikCHZ40/9HCrLK5D7P7d9c=";
      };
    });
  };

  # When applied, the unstable nixpkgs set (declared in the flake inputs) will
  # be accessible through 'pkgs.unstable'
  unstable-packages = final: _prev: {
    unstable = import inputs.nixpkgs-unstable {
      system = final.stdenv.hostPlatform.system;
      config.allowUnfree = true;
    };
  };

  nvchad = final: prev: {
    nvchad = inputs.nvchad4nix.packages.${final.stdenv.hostPlatform.system}.nvchad;
  };
}
