import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:triptrek/core/services/premium_service.dart';

final premiumServiceProvider = Provider<PremiumService>((_) => PremiumService());

final premiumProvider = FutureProvider<bool>((ref) async {
  return ref.read(premiumServiceProvider).isPremium();
});
