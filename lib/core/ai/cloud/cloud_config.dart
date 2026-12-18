import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// The Firebase project and Gemini models, given at build time:
///
/// ```
/// flutter build appbundle --dart-define-from-file=cloud.json
/// ```
///
/// With no project given, every cloud feature is off and the app works on the phone alone. See docs/cloud-setup.md.
abstract final class CloudConfig {
  static const String _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String _senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String _storageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
  static const String _androidApiKey = String.fromEnvironment('FIREBASE_ANDROID_API_KEY');
  static const String _androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const String _iosApiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');
  static const String _iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const String _iosBundleId = String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');

  /// Gemini model for feedback and scenarios.
  static const String textModel = String.fromEnvironment('GEMINI_TEXT_MODEL', defaultValue: 'gemini-2.5-flash');

  /// Gemini model for real-time roleplay.
  static const String liveModel = String.fromEnvironment('GEMINI_LIVE_MODEL', defaultValue: 'gemini-live-2.5-flash-preview-native-audio-09-2025');

  /// True while the project is on Gemini's free tier, under which Google may use requests to improve its products. The
  /// consent screen says so. Set to false once the project is on the paid tier.
  static const bool freeTier = bool.fromEnvironment('GEMINI_FREE_TIER', defaultValue: true);

  /// Use the App Check debug provider: for emulators and local builds registered in the Firebase console.
  static const bool appCheckDebug = bool.fromEnvironment('APP_CHECK_DEBUG');

  /// Options for this platform, or null when the build has no Firebase project for it. Cloud is offered on Android and iOS.
  static FirebaseOptions? get options {
    if (kIsWeb || _projectId.isEmpty || _senderId.isEmpty) return null;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        if (_androidApiKey.isEmpty || _androidAppId.isEmpty) return null;
        return FirebaseOptions(
          apiKey: _androidApiKey,
          appId: _androidAppId,
          messagingSenderId: _senderId,
          projectId: _projectId,
          storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
        );
      case TargetPlatform.iOS:
        if (_iosApiKey.isEmpty || _iosAppId.isEmpty) return null;
        return FirebaseOptions(
          apiKey: _iosApiKey,
          appId: _iosAppId,
          messagingSenderId: _senderId,
          projectId: _projectId,
          storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
          iosBundleId: _iosBundleId.isEmpty ? null : _iosBundleId,
        );
      default:
        return null;
    }
  }
}
