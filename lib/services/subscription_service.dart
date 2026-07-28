import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:voxofide/services/admin_settings_service.dart';

class SubscriptionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AdminSettingsService _adminSettings = AdminSettingsService();

  // Get user subscription info
  Future<Map<String, dynamic>> getUserSubscription(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        return {
          'status': 'Free',
          'plan': 'None',
          'isTrial': false,
          'trialExpired': false,
          'expiryDate': null,
          'recordingsLeft': 10,
        };
      }

      final data = userDoc.data()!;
      final status = data['subscriptionStatus'] as String? ?? 'Free';
      final plan = data['subscriptionPlan'] as String? ?? 'None';
      final trialExpiry = data['trialExpiry'] as Timestamp?;
      final subscriptionExpiry = data['subscriptionExpiry'] as Timestamp?;
      
      final isTrial = status == 'Trial';
      final now = DateTime.now();
      bool trialExpired = false;
      
      if (isTrial && trialExpiry != null) {
        trialExpired = trialExpiry.toDate().isBefore(now);
      }

      // Calculate recordings left for free users
      int recordingsLeft = 10;
      if (status == 'Free' || (isTrial && trialExpired)) {
        recordingsLeft = await _getFreeRecordingsLeft(userId);
      }

      return {
        'status': status,
        'plan': plan,
        'isTrial': isTrial,
        'trialExpired': trialExpired,
        'trialExpiry': trialExpiry?.toDate(),
        'expiryDate': subscriptionExpiry?.toDate(),
        'recordingsLeft': recordingsLeft,
      };
    } catch (e) {
      debugPrint('Error getting user subscription: $e');
      // Try to get free limit from admin settings as fallback
      int fallbackLimit = 10;
      try {
        fallbackLimit = await _adminSettings.getFreeUserMonthlyLimit();
      } catch (_) {}
      return {
        'status': 'Free',
        'plan': 'None',
        'isTrial': false,
        'trialExpired': false,
        'expiryDate': null,
        'recordingsLeft': fallbackLimit,
      };
    }
  }

  // Get free recordings left this month
  Future<int> _getFreeRecordingsLeft(String userId) async {
    try {
      // Get the free user monthly limit from admin settings
      final freeUserLimit = await _adminSettings.getFreeUserMonthlyLimit();
      
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      
      final audioDoc = await _firestore.collection('audiofiles').doc(userId).get();
      if (!audioDoc.exists || audioDoc.data() == null) {
        return freeUserLimit;
      }

      final data = audioDoc.data()!;
      final files = List<Map<String, dynamic>>.from(data['files'] ?? []);
      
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

      return (freeUserLimit - monthlyCount).clamp(0, freeUserLimit);
    } catch (e) {
      debugPrint('Error calculating free recordings: $e');
      // Fallback to default if admin settings fail
      return 10;
    }
  }

  // Check if trial has expired
  Future<bool> isTrialExpired(String userId) async {
    try {
      final subscription = await getUserSubscription(userId);
      return subscription['trialExpired'] as bool? ?? false;
    } catch (e) {
      return false;
    }
  }

  // Check if user can upload (has subscription or recordings left)
  Future<bool> canUpload(String userId) async {
    try {
      final subscription = await getUserSubscription(userId);
      final status = subscription['status'] as String? ?? 'Free';
      final isTrial = subscription['isTrial'] as bool? ?? false;
      final trialExpired = subscription['trialExpired'] as bool? ?? false;
      final recordingsLeft = subscription['recordingsLeft'] as int? ?? 0;

      // Premium/Pro users can always upload
      if (status == 'Premium' || status == 'Pro') {
        return true;
      }

      // Trial users can upload if trial hasn't expired
      if (isTrial && !trialExpired) {
        return true;
      }

      // Free users can upload if they have recordings left
      return recordingsLeft > 0;
    } catch (e) {
      debugPrint('Error checking upload permission: $e');
      return false;
    }
  }
}

