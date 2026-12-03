{
  lib,
  pkgs,
  crane,
  rustToolchainFor,
  profile ? "release",
  rustFlags ? [ ],
  dontStrip ? false,
  doInstallCargoArtifacts ? false,
  installCargoArtifactsMode ? "use-zstd",
}:
let
  craneLib = crane.overrideToolchain rustToolchainFor;
  rustToolchain = rustToolchainFor pkgs;
  root = ../.;
  src = lib.fileset.toSource {
    inherit root;
    fileset = lib.fileset.unions [
      (craneLib.fileset.commonCargoSources root)
    ];
  };

  commonArgs = {
    inherit src;
    strictDeps = true;

    env = {
      CARGO_PROFILE = profile;
    }
    # Use build.rustflags (lowest priority) so crane hooks and
    # target-specific rustflags are not silently overridden.
    // lib.optionalAttrs (rustFlags != [ ]) {
      CARGO_BUILD_RUSTFLAGS = lib.concatStringsSep " " rustFlags;
    };
  };

  cargoArtifacts = craneLib.buildDepsOnly commonArgs;

  mainProgram = (craneLib.crateNameFromCargoToml { inherit src; }).pname;
in
craneLib.buildPackage (
  commonArgs
  // {
    inherit
      cargoArtifacts
      dontStrip
      doInstallCargoArtifacts
      installCargoArtifactsMode
      ;

    # Tests run explicitly via `checks.test`, not on every package build.
    doCheck = false;

    passthru = {
      inherit
        cargoArtifacts
        commonArgs
        craneLib
        rustToolchain
        ;
    };

    meta = { inherit mainProgram; };
  }
)
