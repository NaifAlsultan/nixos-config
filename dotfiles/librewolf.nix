{
  programs.librewolf = {
    enable = true;
    policies = {
      ExtensionSettings."addon@darkreader.org" = {
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/darkreader/latest.xpi";
        installation_mode = "normal_installed";
      };
      DisableBuiltinPDFViewer = false;
    };
    settings = {
      "browser.download.useDownloadDir" = false;
      "browser.toolbars.bookmarks.visibility" = "newtab";
      "browser.translations.automaticallyPopup" = false;
    };
  };
}
