/// Build-time configuration. Pass with --dart-define, never hard-code secrets.
class Env {
  static const revenueCatAppleKey = String.fromEnvironment('RC_APPLE_KEY');
  static const revenueCatGoogleKey = String.fromEnvironment('RC_GOOGLE_KEY');
  static const proEntitlement = 'pro';

  /// Personal build for the owner's own phone (`--dart-define=PERSONAL=true`): runs without
  /// Firebase or RevenueCat, keeps data on the phone, and unlocks the Pro features that
  /// don't need the server. AI features still need Firebase + an API key.
  static const personal = bool.fromEnvironment('PERSONAL');
  static const privacyUrl = String.fromEnvironment('PRIVACY_URL', defaultValue: 'https://raffa.app/privacy');
  static const termsUrl = String.fromEnvironment('TERMS_URL', defaultValue: 'https://raffa.app/terms');
}
