import 'dart:io';

/// Run after `flutter create`: adds the internet permission, the app name and
/// keeps the screen awake friendly defaults for a game.
void main() {
  final f = File('android/app/src/main/AndroidManifest.xml');
  if (!f.existsSync()) {
    stderr.writeln('android folder not found. Run flutter create first.');
    exit(1);
  }
  var s = f.readAsStringSync();
  if (s.contains('android.permission.INTERNET')) {
    stdout.writeln('Manifest already patched.');
    return;
  }
  const perms = '''
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
    <uses-permission android:name="android.permission.VIBRATE"/>
''';
  s = s.replaceFirst('<application', '$perms    <application');
  s = s.replaceFirstMapped(RegExp(r'android:label="[^"]*"'), (m) => 'android:label="TypeJet"');
  f.writeAsStringSync(s);
  stdout.writeln('Manifest patched.');
}
