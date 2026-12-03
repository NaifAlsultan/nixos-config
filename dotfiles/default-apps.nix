{
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "chromium-browser.desktop";
      "application/xhtml+xml" = "chromium-browser.desktop";
      "x-scheme-handler/http" = "chromium-browser.desktop";
      "x-scheme-handler/https" = "chromium-browser.desktop";
      "application/pdf" = "org.pwmt.zathura-pdf-mupdf.desktop";
      # Claude Code writes this handler's .desktop file itself at runtime.
      "x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
    };
  };
  xdg.configFile."mimeapps.list".force = true;
}
