import 'dart:async';

/// Abstraction layer for rewarded ads (AdMob / Unity Ads) so the app can
/// drop in `google_mobile_ads` RewardedAd without changing UI screens.
/// In MVP/offline mode, simulates a short 2-second sponsored tip countdown.
class RewardedAdService {
  static const int dailyLimit = 3;
  static const int rewardTicketsPerView = 2;

  /// Simulates showing a kid-safe rewarded sponsorship clip and returns `true`
  /// when the user earns the reward.
  static Future<bool> showRewardedClip({
    Duration duration = const Duration(seconds: 2),
  }) async {
    await Future<void>.delayed(duration);
    return true;
  }
}
