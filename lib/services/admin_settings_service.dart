import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminSettingsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Map<String, dynamic>? _cachedSettings;
  DateTime? _cacheTimestamp;
  static const _cacheDuration = Duration(minutes: 5);

  Future<Map<String, dynamic>> getSettings({bool forceRefresh = false}) async {
    // Return cached settings if still valid
    if (!forceRefresh &&
        _cachedSettings != null &&
        _cacheTimestamp != null &&
        DateTime.now().difference(_cacheTimestamp!) < _cacheDuration) {
      return _cachedSettings!;
    }

    try {
      final settingsDoc = await _firestore.collection('admin').doc('settings').get();
      if (settingsDoc.exists && settingsDoc.data() != null) {
        _cachedSettings = settingsDoc.data();
        _cacheTimestamp = DateTime.now();
        return _cachedSettings!;
      }
    } catch (e) {
      debugPrint('Error loading admin settings: $e');
    }

    // Return default settings if not found
    return {
      'maintenanceMode': false,
      'allowNewRegistrations': true,
      'enableDeepfakeCheck': true,
      'maxRecordingsPerUser': 100,
      'maxFileSizeMB': 50,
      'freeUserMonthlyLimit': 10,
      'premiumUserMonthlyLimit': 100,
      'proUserMonthlyLimit': 1000,
      'trialUserMonthlyLimit': 5,
    };
  }

  Future<bool> isMaintenanceMode() async {
    final settings = await getSettings();
    return settings['maintenanceMode'] as bool? ?? false;
  }

  Future<bool> allowNewRegistrations() async {
    final settings = await getSettings();
    return settings['allowNewRegistrations'] as bool? ?? true;
  }

  Future<int> getMaxRecordingsPerUser() async {
    final settings = await getSettings();
    return settings['maxRecordingsPerUser'] as int? ?? 100;
  }

  Future<int> getMaxFileSizeMB() async {
    final settings = await getSettings();
    return settings['maxFileSizeMB'] as int? ?? 50;
  }

  Future<int> getFreeUserMonthlyLimit() async {
    final settings = await getSettings();
    return settings['freeUserMonthlyLimit'] as int? ?? 10;
  }

  Future<int> getPremiumUserMonthlyLimit() async {
    final settings = await getSettings();
    return settings['premiumUserMonthlyLimit'] as int? ?? 100;
  }

  Future<int> getProUserMonthlyLimit() async {
    final settings = await getSettings();
    return settings['proUserMonthlyLimit'] as int? ?? 1000;
  }

  Future<int> getTrialUserMonthlyLimit() async {
    final settings = await getSettings();
    return settings['trialUserMonthlyLimit'] as int? ?? 5;
  }

  Future<int> getMonthlyLimitForPlan(String subscriptionStatus) async {
    switch (subscriptionStatus.toLowerCase()) {
      case 'free':
        return await getFreeUserMonthlyLimit();
      case 'premium':
        return await getPremiumUserMonthlyLimit();
      case 'pro':
        return await getProUserMonthlyLimit();
      case 'trial':
        return await getTrialUserMonthlyLimit();
      default:
        return await getFreeUserMonthlyLimit();
    }
  }

  // Check if user can upload based on their subscription and limits
  Future<Map<String, dynamic>> checkUploadLimits({
    required String userId,
    required String subscriptionStatus,
    required int fileSizeMB,
  }) async {
    final settings = await getSettings();
    final maxFileSizeMB = settings['maxFileSizeMB'] as int? ?? 50;
    final maxRecordingsPerUser = settings['maxRecordingsPerUser'] as int? ?? 100;
    final freeUserMonthlyLimit = settings['freeUserMonthlyLimit'] as int? ?? 10;

    // Check file size limit
    if (fileSizeMB > maxFileSizeMB) {
      return {
        'allowed': false,
        'reason': 'File size exceeds maximum allowed size of ${maxFileSizeMB}MB',
      };
    }

    // Get user's current recordings
    final userDoc = await _firestore.collection('audiofiles').doc(userId).get();
    List<Map<String, dynamic>> files = [];
    if (userDoc.exists && userDoc.data() != null) {
      final data = userDoc.data()!;
      files = List<Map<String, dynamic>>.from(data['files'] ?? []);
    }

    // Check total recordings limit
    if (files.length >= maxRecordingsPerUser) {
      return {
        'allowed': false,
        'reason': 'You have reached the maximum limit of $maxRecordingsPerUser recordings',
      };
    }

    // Check monthly limit based on subscription plan
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    
    // Count recordings uploaded this month
    int monthlyCount = 0;
    for (var file in files) {
      final importedAtStr = file['importedAt'] as String?;
      if (importedAtStr != null) {
        try {
          final importedAt = DateTime.parse(importedAtStr);
          if (importedAt.isAfter(startOfMonth) || importedAt.isAtSameMomentAs(startOfMonth)) {
            monthlyCount++;
          }
        } catch (e) {
          debugPrint('Error parsing date: $e');
        }
      }
    }

    // Get monthly limit for the user's subscription plan
    final monthlyLimit = await getMonthlyLimitForPlan(subscriptionStatus);
    final planName = subscriptionStatus.isEmpty ? 'Free' : subscriptionStatus;

    if (monthlyCount >= monthlyLimit) {
      return {
        'allowed': false,
        'reason': '$planName users are limited to $monthlyLimit recordings per month. You have reached this limit.',
        'monthlyCount': monthlyCount,
        'limit': monthlyLimit,
      };
    }

    return {
      'allowed': true,
    };
  }

  void clearCache() {
    _cachedSettings = null;
    _cacheTimestamp = null;
  }
}

