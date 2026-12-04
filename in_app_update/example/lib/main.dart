// ignore_for_file: avoid_print

import 'package:appupdate_example/wrapper_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:play_in_app_update/play_in_app_update.dart';
import 'package:jni_flutter/jni_flutter.dart' as jnif;

void main() {
  runApp(const AppUpdatePage());
}

class AppUpdatePage extends StatefulWidget {
  const AppUpdatePage({super.key});

  @override
  State<AppUpdatePage> createState() => _AppUpdatePageState();
}

class _AppUpdatePageState extends State<AppUpdatePage> {
  AppUpdateManager? manager;
  Task<AppUpdateInfo?>? appInfoTask;
  Task? _updateTask;
  AppUpdateInfo? appUpdateInfo;
  bool isCanceled = false;
  List<String> logs = [];
  Stopwatch? stopwatch;
  int? installStatus;

  late OnSuccessListener<InstallStatus> onInstallSuccessListener;
  late OnFailureListener onFailureListener;
  late OnCanceledListener onCanceledListener;
  late OnSuccessListener<AppUpdateInfo> onAppUpdateSuccessListener;
  late InstallStateUpdatedListenerProxy$InstallStateCallbackInterface installStateUpdatedListener;
  InstallStateUpdatedListenerProxy? installStateUpdatedListenerProxy;

  @override
  void initState() {
    super.initState();
    stopwatch = Stopwatch()..start();
    onInstallSuccessListener = OnSuccessListener.implement(
      $OnSuccessListener(
        onSuccess$async: true,
        onSuccess: (result) {
          localPrint('Update success $result');
        },
      ),
    );
    onFailureListener = OnFailureListener.implement(
      $OnFailureListener(
        onFailure$async: true,
        onFailure: (e) {
          localPrint('Update failed');
          localPrint(e.toString());
        },
      ),
    );
    onCanceledListener = OnCanceledListener.implement(
      $OnCanceledListener(
        onCanceled: () {
          localPrint('Canceled');
          setState(() {
            isCanceled = true;
          });
        },
      ),
    );

    onAppUpdateSuccessListener = OnSuccessListener.implement(
      $OnSuccessListener<AppUpdateInfo>(
        onSuccess$async: true,
        onSuccess: (result) {
          setState(() {
            installStatus = result?.installStatus();
            appUpdateInfo = result;
          });
        },
      ),
    );
    installStateUpdatedListener = InstallStateUpdatedListenerProxy$InstallStateCallbackInterface.implement(
      $InstallStateUpdatedListenerProxy$InstallStateCallbackInterface(
        onStateUpdate$async: true,
        onStateUpdate: (state) {
          final status = state.installStatus();
          final bytes = state.bytesDownloaded();
          final total = state.totalBytesToDownload();
          final progress = total > 0 ? (bytes / total) * 100 : 0;
          final isCanceled = state.installErrorCode();

          setState(() {
            installStatus = status;
          });

          final message =
              'State update: ${mapInstallStatus(status)} '
              'Progress: ${progress.toStringAsFixed(2)}% '
              'Bytes: $bytes/$total '
              'Canceled: $isCanceled';

          localPrint(message);

          if (status == InstallStatus.DOWNLOADED) {
            localPrint('Downloaded, press Check for update to complete');
          }
        },
      ),
    );
  }

  void updateTest() {
    localPrint('Checking for update');
    final engineId = PlatformDispatcher.instance.engineId;
    if (engineId == null) {
      localPrint('Engine ID is null');
      return;
    }
    final context = jnif.androidApplicationContext.as(Context.type);

    manager = AppUpdateManagerFactory.create(context);

    localPrint('Got manager instance: $manager');
    appInfoTask = manager?.getAppUpdateInfo();

    localPrint('Got app info task: $appInfoTask');

    appInfoTask?.addOnSuccessListener(onAppUpdateSuccessListener);
    appInfoTask?.addOnFailureListener(onFailureListener);
    appInfoTask?.addOnCanceledListener(onCanceledListener);
  }

  @override
  void dispose() {
    if (installStateUpdatedListenerProxy != null && manager != null) {
      // Unregister to avoid callbacks hitting a disposed Dart port.
      manager?.unregisterListener(
        installStateUpdatedListenerProxy!.as(InstallStateUpdatedListener.type),
      );
      installStateUpdatedListenerProxy!.release();
      installStateUpdatedListenerProxy = null;
    }

    manager?.release();
    appUpdateInfo?.release();
    super.dispose();
  }

  void localPrint(String msg) {
    final msgWithTime = '${stopwatch!.elapsed.inSeconds}: $msg';
    logs.add(msgWithTime);
    print(msgWithTime);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('In-app Update test')),
        body: ListView(
          children: [
            // The Builder provides a context below MaterialApp, where the Navigator lives.
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const InAppWrapperUpdatePage(),
                    ),
                  );
                },
                child: const Text('See wrapper example'),
              ),
            ),
            ElevatedButton(onPressed: updateTest, child: const Text('Check for update')),
            if (appUpdateInfo != null) ...[
              Text('Update availability: ${convertToUpdateAvailability()}'),
              Text('Install status: ${convertToInstallStatus()}'),
              Text('Client version: ${appUpdateInfo!.clientVersionStalenessDays()}'),
              Text('Update priority: ${appUpdateInfo!.updatePriority()}'),
              Text('Available version code: ${appUpdateInfo!.availableVersionCode()}'),
            ],
            if (manager != null && appUpdateInfo != null)
              ElevatedButton(onPressed: onImmediateUpdate, child: Text('Start IMMEDIATE update flow')),
            if (manager != null && appUpdateInfo != null)
              ElevatedButton(onPressed: onFlexibleUpdate, child: Text('Start FLEXIBLE update flow')),
            if (installStatus == InstallStatus.DOWNLOADED)
              ElevatedButton(
                onPressed: () {
                  localPrint('Complete update');
                  manager?.completeUpdate();
                },
                child: Text('Complete update'),
              ),
            if (isCanceled) Text('Canceled'),
            ...logs.map((e) => Text(e)),
          ],
        ),
      ),
    );
  }

  void onFlexibleUpdate() {
    try {
      final engineId = PlatformDispatcher.instance.engineId;
      if (engineId == null) {
        localPrint('Engine ID is null');
        return;
      }
      final activity = jnif.androidActivity(engineId);
      if (activity == null) {
        localPrint('Activity is null');
        return;
      }

      final allowed = appUpdateInfo!.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE);

      if (!allowed) {
        localPrint('Update type not allowed');
        return;
      }

      _updateTask = manager?.startUpdateFlow(
        appUpdateInfo!,
        activity.as(Activity.type),
        AppUpdateOptions.newBuilder(AppUpdateType.FLEXIBLE) //
            .setAllowAssetPackDeletion(true)
            .build(),
      );

      installStateUpdatedListenerProxy = InstallStateUpdatedListenerProxy(installStateUpdatedListener);
      manager?.registerListener(
        installStateUpdatedListenerProxy!.as(InstallStateUpdatedListener.type),
      );
      _updateTask?.addOnSuccessListener(onInstallSuccessListener);
      _updateTask?.addOnFailureListener(onFailureListener);
      _updateTask?.addOnCanceledListener(onCanceledListener);
    } catch (e) {
      localPrint(e.toString());
    }
  }

  void onImmediateUpdate() {
    final engineId = PlatformDispatcher.instance.engineId;
    if (engineId == null) {
      localPrint('Engine ID is null');
      return;
    }
    final activity = jnif.androidActivity(engineId);
    if (activity == null) {
      localPrint('Activity is null');
      return;
    }

    final allowed = appUpdateInfo!.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE);

    if (!allowed) {
      localPrint('Update type not allowed');
      return;
    }

    _updateTask = manager?.startUpdateFlow(
      appUpdateInfo!,
      activity.as(Activity.type),
      AppUpdateOptions.newBuilder(AppUpdateType.IMMEDIATE).setAllowAssetPackDeletion(true).build(),
    );

    _updateTask?.addOnSuccessListener(onAppUpdateSuccessListener);
    _updateTask?.addOnFailureListener(onFailureListener);
    _updateTask?.addOnCanceledListener(onCanceledListener);
  }

  String convertToUpdateAvailability() {
    final value = appUpdateInfo!.updateAvailability();

    return switch (value) {
      UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS => 'DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS',
      UpdateAvailability.UPDATE_AVAILABLE => 'UPDATE_AVAILABLE',
      UpdateAvailability.UPDATE_NOT_AVAILABLE => 'UPDATE_NOT_AVAILABLE',
      UpdateAvailability.UNKNOWN => 'UNKNOWN',
      _ => 'UNKNOWN $value',
    };
  }

  String convertToInstallStatus() {
    final value = appUpdateInfo!.installStatus();

    return mapInstallStatus(value);
  }

  String mapInstallStatus(int value) {
    return switch (value) {
      InstallStatus.DOWNLOADED => 'DOWNLOADED',
      InstallStatus.DOWNLOADING => 'DOWNLOADING',
      InstallStatus.FAILED => 'FAILED',
      InstallStatus.INSTALLED => 'INSTALLED',
      InstallStatus.INSTALLING => 'INSTALLING',
      InstallStatus.PENDING => 'PENDING',
      InstallStatus.UNKNOWN => 'UNKNOWN',
      InstallStatus.REQUIRES_UI_INTENT => 'REQUIRES_UI_INTENT',
      _ => 'UNKNOWN $value',
    };
  }
}
