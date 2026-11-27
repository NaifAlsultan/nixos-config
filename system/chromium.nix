{ pkgs, ... }:

{
  # In system, not Home Manager: Chromium reads its policies only from /etc.
  environment.systemPackages = [
    (pkgs.chromium.override { commandLineArgs = "--password-store=basic"; })
  ];

  programs.chromium = {
    enable = true;
    defaultSearchProviderEnabled = true;
    defaultSearchProviderSearchURL = "https://duckduckgo.com/?q={searchTerms}";
    defaultSearchProviderSuggestURL = "https://duckduckgo.com/ac/?q={searchTerms}&type=list";
    extraOpts = {
      ExtensionSettings =
        let
          normal = {
            installation_mode = "normal_installed";
            update_url = "https://clients2.google.com/service/update2/crx";
          };
        in
        {
          "ddkjiahejlhfcafbddmgiahcphecmpfh" = normal; # uBlock Origin Lite
          "eimadpbcbfnmbkopoojfekhnkhdbieeh" = normal; # Dark Reader
        };
      DefaultSearchProviderName = "DuckDuckGo";
      PasswordManagerEnabled = false;
      TranslateEnabled = false;
      DefaultBrowserSettingEnabled = false;
      PromptForDownloadLocation = true;

      MetricsReportingEnabled = false;
      UrlKeyedAnonymizedDataCollectionEnabled = false;
      SpellCheckServiceEnabled = false;
      AlternateErrorPagesEnabled = false;
      PrivacySandboxAdTopicsEnabled = false;
      PrivacySandboxSiteEnabledAdsEnabled = false;
      PrivacySandboxAdMeasurementEnabled = false;
      PrivacySandboxPromptEnabled = false;
      BlockThirdPartyCookies = true;
      NetworkPredictionOptions = 2;
      BrowserSignin = 0;
      SyncDisabled = true;
      GenAiDefaultSettings = 2;
      BackgroundModeEnabled = false;
      AutofillCreditCardEnabled = false;
      PaymentMethodQueryEnabled = false;
    };
  };
}
