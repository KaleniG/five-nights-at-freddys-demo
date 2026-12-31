{ lib
, stdenv
, makeWrapper
, makeDesktopItem
, copyDesktopItems
, winePackages
  # Not called "wine", or callPackage would fill in the stable 11.0.
, winePackage ? (if lib.versionAtLeast winePackages.stable.version "11.21" then winePackages.stable else winePackages.unstable)
, coreutils
, findutils
, gnugrep
, gnused
, libx11
, libxrandr
, libnotify
, p7zip
, util-linux
, xdotool
  # Where the game is kept, e.g. "$HOME/Games/FiveNightsAtFreddysDemo".
  # null: ~/.local/share/five-nights-at-freddys-demo
, gameFolder ? null
}:

let
  wrapperArgs = [
    "--set" "FIVENIGHTSATFREDDYSDEMO_PACKAGED" "1"
    "--prefix" "PATH" ":" (lib.makeBinPath [
      winePackage coreutils findutils gnugrep gnused libnotify p7zip util-linux xdotool
    ])
  ] ++ lib.optionals (gameFolder != null) [
    # Double quotes, so that $HOME in it works.
    "--run" ''export FIVENIGHTSATFREDDYSDEMO_DIR="''${FIVENIGHTSATFREDDYSDEMO_DIR:-${gameFolder}}"''
  ];
in
stdenv.mkDerivation {
  pname = "five-nights-at-freddys-demo";
  version = "1.0.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [ ./five-nights-at-freddys-demo ./icon.png ./bars.c ./cover.c ];
  };

  nativeBuildInputs = [ makeWrapper copyDesktopItems ];
  buildInputs = [ libx11 libxrandr ];
  dontConfigure = true;
  buildPhase = ''
    runHook preBuild
    $CC -O2 -Wall -Wextra -o bars bars.c -lX11
    $CC -O2 -Wall -Wextra -o cover cover.c -lX11 -lXrandr
    runHook postBuild
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "five-nights-at-freddys-demo";
      desktopName = "Five Nights at Freddy's Demo";
      comment = "The demo of the first five nights";
      exec = "five-nights-at-freddys-demo";
      icon = "five-nights-at-freddys-demo";
      categories = [ "Game" ];
      startupWMClass = "fivenightsdemo.exe";
    })
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 five-nights-at-freddys-demo $out/bin/five-nights-at-freddys-demo
    install -Dm644 icon.png $out/share/icons/hicolor/256x256/apps/five-nights-at-freddys-demo.png
    install -Dm755 bars $out/libexec/five-nights-at-freddys-demo/bars
    install -Dm755 cover $out/libexec/five-nights-at-freddys-demo/cover
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/five-nights-at-freddys-demo ${lib.escapeShellArgs wrapperArgs} --set FIVENIGHTSATFREDDYSDEMO_BARS $out/libexec/five-nights-at-freddys-demo/bars --set FIVENIGHTSATFREDDYSDEMO_COVER $out/libexec/five-nights-at-freddys-demo/cover
  '';

  meta = {
    description = "Setup and launcher for Five Nights at Freddy's Demo (2014) with Wine; the game itself is not included";
    homepage = "https://github.com/KaleniG/five-nights-at-freddys-demo";
    license = lib.licenses.mit;
    mainProgram = "five-nights-at-freddys-demo";
    platforms = [ "x86_64-linux" ];
  };
}
