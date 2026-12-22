let keys = import ./keys.nix;
in {
  "nix-github-pat.age".publicKeys = keys.all;
  "cliproxyapi-api-key.age".publicKeys = keys.all;
  "cliproxyapi-panel-key.age".publicKeys = keys.all;
  "deepseek-api-key.age".publicKeys = keys.all;
  "google-ai-studio-api-key.age".publicKeys = keys.all;
  "brave-api-key.age".publicKeys = keys.all;
  "anki-sync-key.age".publicKeys = keys.all;
}
