{
  autoPatchelfHook,
  fetchurl,
  lib,
  makeBinaryWrapper,
  stdenv,
  stdenvNoCC,
}: let
  manifest = builtins.fromJSON (builtins.readFile ./manifest.json);
  platformBySystem = {
    aarch64-darwin = "darwin_arm64";
    aarch64-linux = "linux_arm64";
    x86_64-linux = "linux_amd64";
  };
  platform =
    platformBySystem.${stdenvNoCC.hostPlatform.system}
    or (throw "antigravity does not support ${stdenvNoCC.hostPlatform.system}");
  release = manifest.platforms.${platform};
in
  stdenvNoCC.mkDerivation {
    pname = "antigravity-cli";
    version = manifest.version;

    src = fetchurl {
      inherit (release) url;
      hash = release.hash;
    };
    dontConfigure = true;
    dontBuild = true;
    # The release archive contains the bare binary, not a top-level directory.
    sourceRoot = ".";
    # Preserve upstream binaries and their signatures.
    dontStrip = true;

    nativeBuildInputs =
      [makeBinaryWrapper]
      ++ lib.optionals stdenvNoCC.hostPlatform.isLinux [autoPatchelfHook];

    buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [
      stdenv.cc.cc.lib
    ];

    installPhase = ''
      runHook preInstall

      install -Dm755 antigravity "$out/bin/agy"
      wrapProgram "$out/bin/agy" \
        --set AGY_CLI_DISABLE_AUTO_UPDATE 1

      runHook postInstall
    '';

    meta = {
      description = "Google Antigravity CLI";
      homepage = "https://antigravity.google/product/antigravity-cli";
      license = lib.licenses.unfree;
      mainProgram = "agy";
      platforms = builtins.attrNames platformBySystem;
      sourceProvenance = with lib.sourceTypes; [binaryNativeCode];
    };
  }
