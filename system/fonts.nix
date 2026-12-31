{ pkgs, ... }:

{
  fonts.packages = [ pkgs.noto-fonts ];

  # The UI variants draw dotted letters like ج whole. The others add the dots
  # as positioned marks, which OpenCode Desktop misplaces.
  fonts.fontconfig.defaultFonts = {
    sansSerif = [
      "Noto Sans"
      "Noto Sans Arabic UI"
    ];
    serif = [
      "Noto Serif"
      "Noto Naskh Arabic UI"
    ];
  };

  # Chromium looks up fallback fonts with lang=en-us, and fontconfig ranks
  # English support above the weak default families, so DejaVu Sans would
  # still win for Arabic. Fallback lookups carry a charset, so give those
  # strong Noto families.
  fonts.fontconfig.localConf = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <match target="pattern">
        <test name="charset" compare="not_eq"><charset><int>0x10FFFF</int></charset></test>
        <edit name="family" mode="append" binding="strong">
          <string>Noto Sans</string>
          <string>Noto Sans Arabic UI</string>
        </edit>
      </match>
    </fontconfig>
  '';
}
