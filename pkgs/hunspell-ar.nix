{ fetchurl, runCommand }:

let
  rev = "79195b017e6d70151337856c59e7d13d311d6630";
  fetch =
    file: hash:
    fetchurl {
      url = "https://raw.githubusercontent.com/LibreOffice/dictionaries/${rev}/ar/${file}";
      inherit hash;
    };
  aff = fetch "ar.aff" "sha256-zsMLhiEAHklhj+sFrsGYTF/Pv30uwwmQHVy/ZlhSF6M=";
  dic = fetch "ar.dic" "sha256-Kj5TZ/YcFYNzTbnWZzT1YD5r5cLSJ89cXNfkylhuNP4=";
in
# Ayaspell, as LibreOffice ships it. nixpkgs has no Arabic Hunspell dictionary.
runCommand "hunspell-dict-ar" { } ''
  install -Dm444 ${aff} $out/share/hunspell/ar.aff
  install -Dm444 ${dic} $out/share/hunspell/ar.dic
''
