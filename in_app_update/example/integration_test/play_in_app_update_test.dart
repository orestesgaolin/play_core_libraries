import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jni_flutter/jni_flutter.dart' as jnif;
import 'package:play_in_app_update/play_in_app_update.dart';
import 'package:play_in_app_update/wrapper.dart';

/// Runs against the real Play Core library on a device or emulator.
///
/// A build installed with `flutter test` is not distributed through Google
/// Play, so Play Core answers either with info reporting no available update
/// or, depending on the Play Store version and device, with an
/// `InstallException` (ERROR_APP_NOT_OWNED -10, or ERROR_API_NOT_AVAILABLE -3
/// without the Play Store). Each answer proves that the request went through
/// JNI to Play Core and the result came back through the Task listeners.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('checkForUpdate round-trips through Play Core', (tester) async {
    final updater = await PlayInAppUpdate.create();
    addTearDown(updater.dispose);

    try {
      final info = await updater.checkForUpdate().timeout(const Duration(seconds: 30));
      debugPrint('Play Core answered with: availability=${info.availability}, installStatus=${info.installStatus}, package=${info.packageName}, availableVersionCode=${info.availableVersionCode}');
      expect(info.packageName, 'com.example.appupdate_example');
    } on StateError catch (e) {
      debugPrint('Play Core answered with: ${e.message}');
      expect(e.message, contains('getAppUpdateInfo failed'));
      expect(e.message, contains('InstallException'));
      expect(e.message, matches(RegExp(r'Install Error\((-10|-3)\)')));
    }
  });

  testWidgets('Kotlin listener proxy can be registered with the manager', (tester) async {
    final context = jnif.androidApplicationContext.as(Context.type);
    final manager = AppUpdateManagerFactory.create(context);
    final callback = InstallStateUpdatedListenerProxy$InstallStateCallbackInterface.implement(
      $InstallStateUpdatedListenerProxy$InstallStateCallbackInterface(
        onStateUpdate: (state) {},
        onStateUpdate$async: true,
      ),
    );
    final proxy = InstallStateUpdatedListenerProxy(callback);
    final listener = proxy.as(InstallStateUpdatedListener.type);

    // Loads the Kotlin class from the plugin's AAR and hands it to Play Core,
    // which would throw if the class was missing or not a listener.
    expect(() => manager.registerListener(listener), returnsNormally);
    expect(() => manager.unregisterListener(listener), returnsNormally);

    proxy.release();
    callback.release();
    manager.release();
  });
}
