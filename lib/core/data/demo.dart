/// Demo build for showing the app to a client without a server:
/// `flutter build apk --dart-define=DEMO=true`. It runs on the built-in sample data
/// and the sign-in screen offers one-tap logins for each role.
///
/// True in a demo build.
const bool kDemo = bool.fromEnvironment('DEMO');

/// Sign-ins that work on the sample data.
const demoLogins = <({String role, String phone, String secret})>[
  (role: 'Owner', phone: '9876543210', secret: 'mandi1234'),
  (role: 'Manager', phone: '9840233445', secret: '1234'),
  (role: 'Worker', phone: '9944455210', secret: '1234'),
];
