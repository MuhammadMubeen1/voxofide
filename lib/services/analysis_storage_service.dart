import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voxofide/services/openai_voice_analysis_service.dart';

class RecordedAnalysis {
  final String id;
  final String filePath;
  final String fileName;
  final DateTime dateRecorded;
  final VoiceAnalysisResult analysisResult;
  
  RecordedAnalysis({
    required this.id,
    required this.filePath,
    required this.fileName,
    required this.dateRecorded,
    required this.analysisResult,
  });
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'filePath': filePath,
      'fileName': fileName,
      'dateRecorded': dateRecorded.toIso8601String(),
      'analysisResult': analysisResult.toJson(),
    };
  }
  
  factory RecordedAnalysis.fromJson(Map<String, dynamic> json) {
    return RecordedAnalysis(
      id: json['id'] as String,
      filePath: json['filePath'] as String,
      fileName: json['fileName'] as String,
      dateRecorded: DateTime.parse(json['dateRecorded'] as String),
      analysisResult: VoiceAnalysisResult.fromJson(json['analysisResult'] as Map<String, dynamic>),
    );
  }
}

class AnalysisStorageService {
  static const String _storageKey = 'recorded_analyses';
  
  /// Save analysis result for a recording
  Future<void> saveAnalysis({
    required String filePath,
    required String fileName,
    required VoiceAnalysisResult analysisResult,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existingAnalyses = await getAllAnalyses();
      
      // Check if analysis already exists for this file
      final existingIndex = existingAnalyses.indexWhere((a) => a.filePath == filePath);
      
      final recordedAnalysis = RecordedAnalysis(
        id: existingIndex >= 0 
            ? existingAnalyses[existingIndex].id 
            : DateTime.now().millisecondsSinceEpoch.toString(),
        filePath: filePath,
        fileName: fileName,
        dateRecorded: DateTime.now(),
        analysisResult: analysisResult,
      );
      
      if (existingIndex >= 0) {
        existingAnalyses[existingIndex] = recordedAnalysis;
      } else {
        existingAnalyses.add(recordedAnalysis);
      }
      
      // Save to SharedPreferences
      final jsonList = existingAnalyses.map((a) => a.toJson()).toList();
      final jsonString = json.encode(jsonList);
      await prefs.setString(_storageKey, jsonString);
    } catch (e) {
      throw Exception('Error saving analysis: $e');
    }
  }
  
  /// Get all stored analyses
  Future<List<RecordedAnalysis>> getAllAnalyses() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_storageKey);
      
      if (jsonString == null || jsonString.isEmpty) {
        return [];
      }
      
      final jsonList = json.decode(jsonString) as List<dynamic>;
      return jsonList.map((json) => RecordedAnalysis.fromJson(json as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Error loading analyses: $e');
      return [];
    }
  }
  
  /// Get analysis for a specific file path
  Future<RecordedAnalysis?> getAnalysisForFile(String filePath) async {
    final analyses = await getAllAnalyses();
    try {
      return analyses.firstWhere((a) => a.filePath == filePath);
    } catch (e) {
      return null;
    }
  }
  
  /// Delete analysis for a specific file
  Future<void> deleteAnalysis(String filePath) async {
    try {
      final analyses = await getAllAnalyses();
      analyses.removeWhere((a) => a.filePath == filePath);
      
      final prefs = await SharedPreferences.getInstance();
      final jsonList = analyses.map((a) => a.toJson()).toList();
      final jsonString = json.encode(jsonList);
      await prefs.setString(_storageKey, jsonString);
    } catch (e) {
      throw Exception('Error deleting analysis: $e');
    }
  }
  
  /// Delete all analyses
  Future<void> deleteAllAnalyses() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
    } catch (e) {
      throw Exception('Error deleting all analyses: $e');
    }
  }
  
  /// Filter analyses by mood
  List<RecordedAnalysis> filterByMood(
    List<RecordedAnalysis> analyses,
    String moodFilter,
  ) {
    if (moodFilter == 'Mixed') {
      return analyses; // Show all for mixed
    }
    
    return analyses.where((analysis) {
      final primaryEmotion = analysis.analysisResult.primaryEmotion;
      final avgMood = analysis.analysisResult.moodTimeline.isNotEmpty
          ? analysis.analysisResult.moodTimeline.reduce((a, b) => a + b) / 
            analysis.analysisResult.moodTimeline.length
          : 7.0;
      
      switch (moodFilter) {
        case 'Calm':
          return avgMood > 6.66 || primaryEmotion == 'Calm';
        case 'Neutral':
          return avgMood >= 3.33 && avgMood <= 6.66;
        case 'Stressed':
          return avgMood < 3.33 || primaryEmotion == 'Angry' || primaryEmotion == 'Sad';
        default:
          return true;
      }
    }).toList();
  }
  
  /// Filter analyses by reliability level
  List<RecordedAnalysis> filterByReliability(
    List<RecordedAnalysis> analyses,
    String reliabilityLevel,
  ) {
    return analyses.where((analysis) {
      final reliability = analysis.analysisResult.reliability.level;
      return reliability == reliabilityLevel;
    }).toList();
  }
  
  /// Filter analyses by duration
  List<RecordedAnalysis> filterByDuration(
    List<RecordedAnalysis> analyses,
    int durationIndex,
  ) {
    return analyses.where((analysis) {
      final duration = analysis.analysisResult.duration;
      final durationMinutes = duration / 60;
      
      switch (durationIndex) {
        case 0: // Short (0-5 min)
          return durationMinutes >= 0 && durationMinutes < 5;
        case 1: // Medium (5-20 min)
          return durationMinutes >= 5 && durationMinutes < 20;
        case 2: // Long (20+ min)
          return durationMinutes >= 20;
        default:
          return true;
      }
    }).toList();
  }
  
  /// Filter analyses by date range
  List<RecordedAnalysis> filterByDateRange(
    List<RecordedAnalysis> analyses,
    DateTime? startDate,
    DateTime? endDate,
  ) {
    if (startDate == null && endDate == null) {
      return analyses;
    }
    
    return analyses.where((analysis) {
      final recordDate = analysis.dateRecorded;
      if (startDate != null && recordDate.isBefore(startDate)) {
        return false;
      }
      if (endDate != null && recordDate.isAfter(endDate.add(const Duration(days: 1)))) {
        return false;
      }
      return true;
    }).toList();
  }
  
  /// Search analyses by file name
  List<RecordedAnalysis> searchAnalyses(
    List<RecordedAnalysis> analyses,
    String searchQuery,
  ) {
    if (searchQuery.isEmpty) {
      return analyses;
    }
    
    final query = searchQuery.toLowerCase();
    return analyses.where((analysis) {
      return analysis.fileName.toLowerCase().contains(query);
    }).toList();
  }
}

