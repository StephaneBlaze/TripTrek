import 'package:shared_preferences/shared_preferences.dart';

class PremiumService {
  static const _key = 'is_premium';

  Future<bool> isPremium() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  /// Déverrouille le premium localement.
  /// À remplacer par un appel in_app_purchase pour la production.
  Future<void> unlock() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }
}
