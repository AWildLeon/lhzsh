{
  lib,
  pkgs,
  src,
}:
pkgs.stdenvNoCC.mkDerivation {
  pname = "lhzsh";
  version = "0.1.0";
  inherit src;

  nativeBuildInputs = [ pkgs.makeWrapper ];

  installPhase = ''
    runHook preInstall

    install -Dm755 bin/lhzsh "$out/bin/lhzsh"
    install -Dm644 config "$out/share/lhzsh/config"
    install -Dm644 alias.zsh "$out/share/lhzsh/alias.zsh"
    install -Dm644 theme.zsh "$out/share/lhzsh/theme.zsh"
    install -Dm644 fixenv.zsh "$out/share/lhzsh/fixenv.zsh"
    install -Dm644 fastfetch.jsonc "$out/share/lhzsh/fastfetch.jsonc"

    mkdir -p "$out/share/lhzsh/bin" "$out/share/lhzsh/plugins"
    ln -s "$out/bin/lhzsh" "$out/share/lhzsh/bin/lhzsh"
    ln -s ${./plugins/zsh-completions} "$out/share/lhzsh/plugins/zsh-completions"
    ln -s ${./plugins/zsh-history-substring-search} "$out/share/lhzsh/plugins/zsh-history-substring-search"

    cp -R eza-config "$out/share/lhzsh/eza-config"

    wrapProgram "$out/bin/lhzsh" \
      --set LHZSH_SOURCE "$out/share/lhzsh/config" \
      --prefix PATH : ${
        lib.makeBinPath [
          pkgs.coreutils
          pkgs.git
          pkgs.gnused
          pkgs.zsh
        ]
      }

    runHook postInstall
  '';

  meta = {
    description = "Opinionated zsh configuration with prompt, aliases, and bundled plugins";
    homepage = "https://github.com/AWildLeon/lhzsh";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "x86_64-darwin"
      "aarch64-darwin"
    ];
  };
}
