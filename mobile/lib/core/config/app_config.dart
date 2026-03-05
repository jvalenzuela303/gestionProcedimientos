/// App-level compile-time configuration.
///
/// Values are injected via `--dart-define` at build/run time.
/// Example: `flutter run --dart-define=MOCK_MODE=true`
///
/// In development, use `mobile/run_dev.sh` which reads these from
/// `infrastructure/.env` automatically.
library app_config;

/// When true, the login screen auto-fills and submits test credentials.
/// Always false in release builds — [bool.fromEnvironment] defaults to false
/// unless the flag is explicitly passed at compile time.
const bool kMockMode = bool.fromEnvironment('MOCK_MODE', defaultValue: false);

/// Default mock email injected when [kMockMode] is true.
const String kMockEmail =
    String.fromEnvironment('MOCK_EMAIL', defaultValue: 'dr.garcia@bariatricscl.com');

/// Default mock password injected when [kMockMode] is true.
const String kMockPassword =
    String.fromEnvironment('MOCK_PASSWORD', defaultValue: 'Test1234!');

/// Default mock email for the test patient account (dev only).
const String kMockPatientEmail =
    String.fromEnvironment('MOCK_PATIENT_EMAIL', defaultValue: 'paciente.test@bariatricscl.com');

/// Test patient password — same hash as doctor test account.
const String kMockPatientPassword =
    String.fromEnvironment('MOCK_PATIENT_PASSWORD', defaultValue: 'Test1234!');

/// Default mock email for the test admin account (dev only).
const String kMockAdminEmail =
    String.fromEnvironment('MOCK_ADMIN_EMAIL', defaultValue: 'admin@bariatricscl.com');

/// Test admin password.
const String kMockAdminPassword =
    String.fromEnvironment('MOCK_ADMIN_PASSWORD', defaultValue: 'Test1234!');
