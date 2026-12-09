import 'package:flutter/services.dart';

abstract class PermissionHelpService {
  Future<Map<String, bool?>> getStatuses();
  Future<bool> openSettings(String kind);
}

class PlatformPermissionHelpService implements PermissionHelpService {
  PlatformPermissionHelpService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.okhati/permission_help');

  final MethodChannel _channel;

  @override
  Future<Map<String, bool?>> getStatuses() async {
    final Map<String, Object?>? result =
        await _channel.invokeMapMethod<String, Object?>(
      'getStatuses',
    );
    if (result == null) throw PlatformException(code: 'empty_status');
    return <String, bool?>{
      for (final MapEntry<String, Object?> entry in result.entries)
        entry.key: entry.value is bool ? entry.value! as bool : null,
    };
  }

  @override
  Future<bool> openSettings(String kind) async =>
      await _channel.invokeMethod<bool>('openSettings', <String, Object>{
        'kind': kind,
      }) ??
      false;
}
