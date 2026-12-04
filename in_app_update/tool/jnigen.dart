import 'dart:io';

import 'package:jnigen/jnigen.dart';

void main(List<String> args) async {
  final packageRoot = Platform.script.resolve('../');
  final generator = JniGenerator(
    input: Input(
      // Optional. List of directories that contain the source files for which to generate bindings.
      sourcePath: [packageRoot.resolve('android/src/main/kotlin')],
      // Optional. Configuration to search for Android SDK libraries.
      androidSdk: AndroidSdk(
        addGradleDeps: true,
        androidExample: packageRoot.resolve('example/'),
      ),
      // Required. List of classes or packages for which bindings should be generated.
      classes: [
        'dev.roszkowski.appupdate.InstallStateUpdatedListenerProxy',
        'com.google.android.play.core.appupdate.AppUpdateManager',
        'com.google.android.play.core.appupdate.AppUpdateManagerFactory',
        'com.google.android.play.core.appupdate.AppUpdateInfo',
        'com.google.android.play.core.appupdate.AppUpdateOptions',
        'com.google.android.play.core.install.model.AppUpdateType',
        'com.google.android.play.core.install.model.InstallStatus',
        'com.google.android.play.core.install.model.InstallErrorCode',
        'com.google.android.play.core.install.model.UpdateAvailability',
        'com.google.android.play.core.install.model.UpdatePrecondition',
        'com.google.android.play.core.install.model.ActivityResult',
        'com.google.android.play.core.install.InstallStateUpdatedListener',
        'com.google.android.play.core.listener.StateUpdatedListener',
        'com.google.android.play.core.install.InstallState',
        'com.google.android.play.core.install.InstallException',
        'com.google.android.gms.tasks.Task',
        'com.google.android.gms.tasks.OnSuccessListener',
        'com.google.android.gms.tasks.OnFailureListener',
        'com.google.android.gms.tasks.OnCompleteListener',
        'com.google.android.gms.tasks.OnCanceledListener',
        'com.google.android.gms.tasks.OnTokenCanceledListener',
        'com.google.android.gms.tasks.RuntimeExecutionException',
      ],
    ),
    output: Output(
      // jnigen emits constructors that `prefer_initializing_formals` flags since Dart 3.12.
      preamble: '// ignore_for_file: prefer_initializing_formals',
      dart: DartOutput(
        // Required. Output path for generated bindings.
        path: packageRoot.resolve('lib/src/bindings.g.dart'),
        // Optional. Write bindings into a single file (instead of one file per class).
        structure: OutputStructure.singleFile,
      ),
    ),
  );
  await generator.generate();
}
