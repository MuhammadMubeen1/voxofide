import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class ApiKeySyncService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Sync API key from Firestore to SharedPreferences
  /// This should be called when the app starts or when admin updates settings
  Future<void> syncApiKeyFromFirestore() async {
    try {
      final settingsDoc = await _firestore.collection('admin').doc('settings').get();
      if (settingsDoc.exists && settingsDoc.data() != null) {
        final data = settingsDoc.data()!;
        final apiKey = data['openaiApiKey'] as String?;
        
        if (apiKey != null && apiKey.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('openai_api_key', apiKey);
          debugPrint('API key synced from Firestore to SharedPreferences');
        }
      }
    } catch (e) {
      debugPrint('Error syncing API key from Firestore: $e');
    }
  }

  /// Get API key from SharedPreferences (for app use)
  Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('openai_api_key');
  }
}

