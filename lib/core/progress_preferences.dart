import 'package:shared_preferences/shared_preferences.dart';

/// The original keys remain unchanged for the single local demo profile.
/// Signed-in Firebase users always get their own isolated, local namespace.
class ProgressPreferences {
  static String _prefix = '';
  static void selectUser(String? uid) {
    _prefix = uid == null ? '' : 'finora_user.$uid.';
  }

  final SharedPreferences _prefs;
  final String _scope;
  ProgressPreferences._(this._prefs, this._scope);

  static Future<ProgressPreferences> getInstance() async {
    final scope = _prefix;
    return ProgressPreferences._(await SharedPreferences.getInstance(), scope);
  }

  int? getInt(String key) => _prefs.getInt('$_scope$key');
  String? getString(String key) => _prefs.getString('$_scope$key');
  List<String>? getStringList(String key) => _prefs.getStringList('$_scope$key');
  Future<bool> setInt(String key, int value) => _prefs.setInt('$_scope$key', value);
  Future<bool> setString(String key, String value) => _prefs.setString('$_scope$key', value);
  Future<bool> setStringList(String key, List<String> value) =>
      _prefs.setStringList('$_scope$key', value);
}
