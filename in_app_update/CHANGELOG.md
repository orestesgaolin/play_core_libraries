## 2.0.0

- **Breaking**: bindings regenerated with jnigen 1.1.1. Android framework types are now generated as typed stubs, so `AppUpdateManagerFactory.create` takes a `Context` and `AppUpdateManager.startUpdateFlow` takes an `Activity` instead of `JObject`. Convert the objects from `package:jni_flutter` with `.as(Context.type)` / `.as(Activity.type)`. The `PlayInAppUpdate` wrapper API is unchanged.
- **Breaking**: migrated the Android plugin to Built-in Kotlin; the minimum supported SDK is now Flutter 3.44 / Dart 3.12.
- Update `jni` to ^1.2.1 and `jni_flutter` to ^1.1.0.
- Update the example app to Gradle 9.5.0 and Android Gradle Plugin 9.3.1 and add on-device integration tests.

## 1.1.0-pre.1

- update jni to 1.0.0 and regenerate bindings

## 1.0.1

- Update SDK constraint to ^3.10.0

## 1.0.0

- Initial release
