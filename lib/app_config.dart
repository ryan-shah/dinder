/// Set by CI from `tool/ci_version.sh`.
const String appVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: 'dev',
);

/// True in PR previews, which use fake data and never call Google.
const bool demoMode = bool.fromEnvironment('DEMO_MODE');
