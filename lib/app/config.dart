class Config {
  static const apiBase = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'https://lmd-backend-mat5.onrender.com/lmd/api/v1',
  );

  /// Production by default. Pass --dart-define=DEMO=true locally for sample data.
  static const demo = bool.fromEnvironment('DEMO', defaultValue: false);

  /// Live by default. Pass --dart-define=PAYMENT_ENV=sandbox for test builds.
  static const paymentEnv = String.fromEnvironment('PAYMENT_ENV', defaultValue: 'live');

  static const siteUrl = String.fromEnvironment(
    'SITE_URL',
    defaultValue: 'https://lastminutessdeal.com',
  );

  /// OTP login button on the sign-in page. The OTP screens and API calls stay in the code; switch on with --dart-define=OTP_LOGIN=true once SMS is connected.

  /// Web OAuth client ID (same as the back end's GOOGLE_CLIENT_ID). Pass --dart-define=GOOGLE_WEB_CLIENT_ID=…apps.googleusercontent.com
  static const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID', defaultValue: '453665092321-63jd0otge7icjd8geaa6scojd3b87jj1.apps.googleusercontent.com');
  static const otpLogin = bool.fromEnvironment('OTP_LOGIN', defaultValue: false);

  static const brand = 'Last Minutes Deal';
  static const company = 'TWWIOS Technologies Pvt. Ltd.';
  static const supportPhone = '+91 90674 44400';
  static const supportEmail = 'info@twwios.com';
  static const playStoreUrl = String.fromEnvironment(
    'PLAY_STORE_URL',
    defaultValue: 'https://play.google.com/store/apps/details?id=com.twwios.lmd',
  );
}
