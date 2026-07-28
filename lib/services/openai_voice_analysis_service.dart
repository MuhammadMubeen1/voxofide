import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

class VoiceAnalysisResult {
  final bool success;
  final double duration;
  final Map<String, double> emotions;
  final String primaryEmotion;
  final List<double> emotionScores;
  final ReliabilityScore reliability;
  final List<double> moodTimeline;
  final String? transcription;
  final Map<String, dynamic> analysis;

  VoiceAnalysisResult({
    required this.success,
    required this.duration,
    required this.emotions,
    required this.primaryEmotion,
    required this.emotionScores,
    required this.reliability,
    required this.moodTimeline,
    this.transcription,
    required this.analysis,
  });

  factory VoiceAnalysisResult.fromJson(Map<String, dynamic> json) {
    return VoiceAnalysisResult(
      success: json['success'] ?? false,
      duration: (json['duration'] ?? 0.0).toDouble(),
      emotions: Map<String, double>.from(
        (json['emotions'] as Map<String, dynamic>?)?.map(
          (key, value) => MapEntry(key, (value as num).toDouble()),
        ) ?? {},
      ),
      primaryEmotion: json['primary_emotion'] ?? 'Calm',
      emotionScores: (json['emotion_scores'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          [],
      reliability: ReliabilityScore.fromJson(json['reliability'] ?? {}),
      moodTimeline: (json['mood_timeline'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          [],
      transcription: json['transcription'],
      analysis: Map<String, dynamic>.from(json['analysis'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'duration': duration,
      'emotions': emotions,
      'primary_emotion': primaryEmotion,
      'emotion_scores': emotionScores,
      'reliability': reliability.toJson(),
      'mood_timeline': moodTimeline,
      'transcription': transcription,
      'analysis': analysis,
    };
  }
}

class ReliabilityScore {
  final double score;
  final String level;
  final int levelIndex;

  ReliabilityScore({
    required this.score,
    required this.level,
    required this.levelIndex,
  });

  factory ReliabilityScore.fromJson(Map<String, dynamic> json) {
    return ReliabilityScore(
      score: (json['score'] ?? 0.5).toDouble(),
      level: json['level'] ?? 'Medium',
      levelIndex: json['level_index'] ?? 2,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'score': score,
      'level': level,
      'level_index': levelIndex,
    };
  }
}

class OpenAIVoiceAnalysisService {
  static const String _whisperApiUrl = 'https://api.openai.com/v1/audio/transcriptions';
  static const String _chatApiUrl = 'https://api.openai.com/v1/chat/completions';
  
  Future<String?> _getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('openai_api_key');
  }

  Future<void> saveApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('openai_api_key', apiKey);
  }

  /// Transcribe audio using OpenAI Whisper API
  Future<String> transcribeAudio(String filePath) async {
    final apiKey = await _getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('OpenAI API key not set. Please configure it in admin settings.');
    }

    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('Audio file not found: $filePath');
    }

    final request = http.MultipartRequest('POST', Uri.parse(_whisperApiUrl));
    request.headers['Authorization'] = 'Bearer $apiKey';
    request.fields['model'] = 'whisper-1';
    request.fields['language'] = 'en';
    
    final fileExtension = filePath.split('.').last.toLowerCase();
    
    request.files.add(
      await http.MultipartFile.fromPath('file', filePath, filename: 'audio.$fileExtension'),
    );

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return jsonResponse['text'] as String? ?? '';
      } else {
        final errorBody = json.decode(response.body);
        throw Exception(errorBody['error']?['message'] ?? 'Transcription failed');
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Transcription error: $e');
    }
  }

  /// Analyze transcription for emotions and mood using GPT-4
  Future<Map<String, dynamic>> analyzeTranscription(String transcription, double duration) async {
    final apiKey = await _getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('OpenAI API key not set');
    }

    final prompt = '''You are analyzing a voice transcription for emotional content, mood, tone, and reliability. 

IMPORTANT: You MUST respond with ONLY valid JSON. No explanations, no markdown formatting, no code blocks, just pure JSON.

Analyze the transcription below considering:
- Emotional indicators: word choice, sentiment, intensity, context
- Mood progression: how emotions change throughout the conversation
- Overall tone: the general feeling or attitude conveyed
- Reliability indicators: confidence, certainty, hesitation, clarity

TRANSCRIPTION TO ANALYZE:
"$transcription"

AUDIO DURATION: ${duration.toStringAsFixed(1)} seconds

REQUIRED JSON FORMAT (respond with exactly this structure):
{
  "emotions": {
    "Happy": <number between 0.0 and 1.0>,
    "Excited": <number between 0.0 and 1.0>,
    "Sad": <number between 0.0 and 1.0>,
    "Angry": <number between 0.0 and 1.0>,
    "Calm": <number between 0.0 and 1.0>,
    "Surprised": <number between 0.0 and 1.0>
  },
  "primary_emotion": "<string: one of Happy, Excited, Sad, Angry, Calm, or Surprised>",
  "tone": "<string: brief description of overall tone in 10-20 words>",
  "mood_timeline": [<number 0-10>, <number 0-10>, <number 0-10>, <number 0-10>, <number 0-10>, <number 0-10>],
  "reliability_score": <number between 0.0 and 1.0>,
  "key_insights": ["<string: insight 1>", "<string: insight 2>", "<string: insight 3>"]
}

CRITICAL REQUIREMENTS:
1. All emotion values must be numbers (decimals allowed) between 0.0 and 1.0
2. primary_emotion must be exactly one of: Happy, Excited, Sad, Angry, Calm, Surprised
3. mood_timeline must be an array of exactly 6 numbers, each between 0.0 and 10.0, representing mood segments over time (use duration to distribute evenly)
4. reliability_score must be a number between 0.0 and 1.0 (higher = more reliable/confident speech)
5. key_insights must be an array of exactly 3 strings, each providing meaningful analysis
6. tone must be a concise string description
7. NO markdown, NO code blocks, NO explanation text - ONLY the JSON object

Return the JSON object now:''';

    final requestBody = {
      'model': 'gpt-4o-mini',
      'messages': [
        {
          'role': 'system',
          'content': 'You are an expert voice analysis AI specialized in emotion detection and mood analysis. Your responses are ALWAYS valid JSON objects only - no markdown, no explanations, no additional text. You are precise, accurate, and follow instructions exactly.',
        },
        {
          'role': 'user',
          'content': prompt,
        },
      ],
      'temperature': 0.3,
      'max_tokens': 1500,
      'response_format': {'type': 'json_object'},
    };

    try {
      final response = await http.post(
        Uri.parse(_chatApiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final content = jsonResponse['choices'][0]['message']['content'] as String;
        
        // Clean the content - remove markdown code blocks if present
        String cleanedContent = content.trim();
        
        // Remove markdown code block markers if present
        if (cleanedContent.startsWith('```json')) {
          cleanedContent = cleanedContent.substring(7);
        } else if (cleanedContent.startsWith('```')) {
          cleanedContent = cleanedContent.substring(3);
        }
        if (cleanedContent.endsWith('```')) {
          cleanedContent = cleanedContent.substring(0, cleanedContent.length - 3);
        }
        cleanedContent = cleanedContent.trim();
        
        // Extract JSON from response (in case there's extra text)
        final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(cleanedContent);
        if (jsonMatch != null) {
          try {
            return json.decode(jsonMatch.group(0)!) as Map<String, dynamic>;
          } catch (e) {
            debugPrint('Error parsing extracted JSON: $e');
          }
        }
        
        // Try parsing the cleaned content directly
        try {
          return json.decode(cleanedContent) as Map<String, dynamic>;
        } catch (e) {
          debugPrint('Error parsing JSON from response: $e');
          debugPrint('Response content: $cleanedContent');
          throw Exception('Failed to parse JSON response: $e');
        }
      } else {
        final errorBody = json.decode(response.body);
        throw Exception(errorBody['error']?['message'] ?? 'Analysis failed');
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Analysis error: $e');
    }
  }

  /// Parse duration string (MM:SS or HH:MM:SS format) to seconds
  /// Examples: "00:15" -> 15.0, "01:30" -> 90.0, "01:05:30" -> 3930.0
  double parseDurationString(String durationString) {
    if (durationString.isEmpty) {
      throw Exception('Duration string is empty');
    }
    
    try {
      final parts = durationString.split(':');
      if (parts.length == 2) {
        // MM:SS format
        final minutes = int.parse(parts[0]);
        final seconds = int.parse(parts[1]);
        return (minutes * 60 + seconds).toDouble();
      } else if (parts.length == 3) {
        // HH:MM:SS format
        final hours = int.parse(parts[0]);
        final minutes = int.parse(parts[1]);
        final seconds = int.parse(parts[2]);
        return (hours * 3600 + minutes * 60 + seconds).toDouble();
      } else {
        throw Exception('Invalid duration format: $durationString. Expected MM:SS or HH:MM:SS');
      }
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Error parsing duration string "$durationString": $e');
    }
  }

  /// Main analysis method
  /// [filePath] - Path to the audio file
  /// [duration] - Duration string in "MM:SS" or "HH:MM:SS" format (e.g., "00:15" or "01:05:30")
  Future<VoiceAnalysisResult> analyzeAudio(String filePath, String duration) async {
    try {
      // Step 1: Parse duration string to seconds
      final durationInSeconds = parseDurationString(duration);
      
      if (durationInSeconds <= 0) {
        throw Exception('Invalid duration: must be greater than 0 seconds');
      }

      // Step 2: Transcribe audio
      final transcription = await transcribeAudio(filePath);
      
      if (transcription.isEmpty) {
        throw Exception('No speech detected in audio');
      }

      // Step 3: Analyze transcription
      final analysis = await analyzeTranscription(transcription, durationInSeconds);

      // Step 4: Parse emotions
      final emotions = Map<String, double>.from(
        (analysis['emotions'] as Map<String, dynamic>?)?.map(
          (key, value) => MapEntry(key, (value as num).toDouble()),
        ) ?? {},
      );

      // Ensure all emotions are present
      const allEmotions = ['Happy', 'Excited', 'Sad', 'Angry', 'Calm', 'Surprised'];
      for (final emotion in allEmotions) {
        if (!emotions.containsKey(emotion)) {
          emotions[emotion] = 0.0;
        }
      }

      // Get primary emotion
      final primaryEmotion = analysis['primary_emotion'] as String? ?? 
                           emotions.entries.reduce((a, b) => a.value > b.value ? a : b).key;

      // Get emotion scores in order
      final emotionScores = allEmotions.map((e) => emotions[e] ?? 0.0).toList();

      // Get mood timeline
      final moodTimeline = (analysis['mood_timeline'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble().clamp(0.0, 10.0))
              .toList() ??
          List.generate(6, (_) => 7.0);

      // Calculate reliability score
      final reliabilityScore = (analysis['reliability_score'] as num?)?.toDouble() ?? 0.7;
      final reliability = ReliabilityScore(
        score: reliabilityScore,
        level: reliabilityScore >= 0.7 ? 'High' : (reliabilityScore >= 0.4 ? 'Medium' : 'Low'),
        levelIndex: reliabilityScore >= 0.7 ? 3 : (reliabilityScore >= 0.4 ? 2 : 1),
      );

      return VoiceAnalysisResult(
        success: true,
        duration: durationInSeconds,
        emotions: emotions,
        primaryEmotion: primaryEmotion,
        emotionScores: emotionScores,
        reliability: reliability,
        moodTimeline: moodTimeline,
        transcription: transcription,
        analysis: analysis,
      );
    } catch (e) {
      throw Exception('Voice analysis failed: $e');
    }
  }

}

