import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/screens/mood_screen/recording_details.dart';
import 'package:voxofide/screens/voice_screen/filter_screen.dart';
import 'package:voxofide/services/auth_service.dart';
import 'package:voxofide/services/openai_voice_analysis_service.dart';
import 'package:voxofide/localization/app_localizations.dart';
import 'package:voxofide/widgets/reusable_textformfield.dart';

class ViewRecordingScreen extends StatefulWidget {
  const ViewRecordingScreen({super.key});

  @override
  State<ViewRecordingScreen> createState() => _ViewRecordingScreenState();
}

class _ViewRecordingScreenState extends State<ViewRecordingScreen> {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<DocumentSnapshot>? _filesStreamSubscription;
  List<RecordModel> recordData = [];
  List<RecordModel> filteredRecordData = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _setupRecordingsStream();
  }

  @override
  void dispose() {
    _filesStreamSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _filterRecordings(String query) {
    if (query.isEmpty) {
      setState(() {
        filteredRecordData = recordData;
      });
      return;
    }

    final lowerQuery = query.toLowerCase();
    setState(() {
      filteredRecordData = recordData.where((record) {
        // Search in title (fileName)
        final titleMatch = record.title.toLowerCase().contains(lowerQuery);
        
        // Search in emotion/mood
        final emotionMatch = record.buttonOne.toLowerCase().contains(lowerQuery);
        
        // Search in reliability
        final reliabilityMatch = record.buttonTwo.toLowerCase().contains(lowerQuery);
        
        // Search in date
        final dateMatch = record.date.toLowerCase().contains(lowerQuery);
        
        return titleMatch || emotionMatch || reliabilityMatch || dateMatch;
      }).toList();
    });
  }

  void _setupRecordingsStream() {
    final user = _authService.currentUser;
    if (user == null) {
      setState(() {
        recordData = [];
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    _filesStreamSubscription = _firestore
        .collection('audiofiles')
        .doc(user.uid)
        .snapshots()
        .listen(
      (DocumentSnapshot snapshot) async {
        await _processRecordingsFromSnapshot(snapshot);
      },
      onError: (error) {
        debugPrint('Error listening to recordings stream: $error');
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      },
    );
  }

  Future<void> _processRecordingsFromSnapshot(DocumentSnapshot snapshot) async {
    if (!mounted) return;

    try {
      List<RecordModel> loadedRecordings = [];

      if (snapshot.exists && snapshot.data() != null) {
        final data = snapshot.data() as Map<String, dynamic>;
        final files = data['files'] as List<dynamic>? ?? [];

        for (var fileData in files) {
          // Only show files that have analysis
          final hasAnalysis = fileData['hasAnalysis'] as bool? ?? false;
          if (!hasAnalysis) continue;

          final analysis = fileData['analysis'] as Map<String, dynamic>?;
          if (analysis == null) continue;

          final fileName = fileData['fileName'] as String? ?? '';
          final duration = fileData['duration'] as String? ?? '';
          final importedAt = fileData['importedAt'] as String? ?? '';

          // Get primary emotion
          final primaryEmotion = analysis['primary_emotion'] as String? ?? 
                                 analysis['primaryEmotion'] as String? ?? 
                                 'Neutral';

          // Get reliability score and level
          final reliabilityScore = (analysis['reliability_score'] as num?)?.toDouble() ?? 0.5;
          final reliability = analysis['reliability'] as Map<String, dynamic>?;
          final localizations = AppLocalizations.of(context);
          String reliabilityLevel = localizations?.mediumReliability ?? 'Medium Reliability';
          if (reliability != null) {
            final level = reliability['level'] as String? ?? 'Medium';
            if (level.toLowerCase() == 'high') {
              reliabilityLevel = localizations?.highReliability ?? 'High Reliability';
            } else if (level.toLowerCase() == 'low') {
              reliabilityLevel = localizations?.lowReliability ?? 'Low Reliability';
            } else {
              reliabilityLevel = localizations?.mediumReliability ?? 'Medium Reliability';
            }
          } else {
            if (reliabilityScore >= 0.7) {
              reliabilityLevel = localizations?.highReliability ?? 'High Reliability';
            } else if (reliabilityScore >= 0.4) {
              reliabilityLevel = localizations?.mediumReliability ?? 'Medium Reliability';
            } else {
              reliabilityLevel = localizations?.lowReliability ?? 'Low Reliability';
            }
          }

          // Format date
          String formattedDate = '';
          if (importedAt.isNotEmpty) {
            try {
              final dateTime = DateTime.parse(importedAt);
              final formatter = DateFormat('MMM dd, yyyy', 'en_US');
              formattedDate = formatter.format(dateTime);
            } catch (e) {
              formattedDate = importedAt;
            }
          }

          loadedRecordings.add(RecordModel(
            title: fileName,
            buttonOne: primaryEmotion,
            buttonTwo: reliabilityLevel,
            time: duration,
            date: formattedDate,
            musicModel: MusicModel(
              title: fileName,
              time: fileData['fileSizeMB'] as String? ?? '0 MB',
              filePath: fileData['downloadUrl'] as String? ?? fileData['filePath'] as String? ?? '',
              duration: duration,
              date: importedAt,
            ),
            analysisResult: VoiceAnalysisResult.fromJson(analysis),
          ));
        }
      }

      // Sort by date (most recent first)
      loadedRecordings.sort((a, b) {
        try {
          final dateA = DateTime.parse(a.musicModel.date);
          final dateB = DateTime.parse(b.musicModel.date);
          return dateB.compareTo(dateA);
        } catch (e) {
          return 0;
        }
      });

      if (mounted) {
        setState(() {
          recordData = loadedRecordings;
          filteredRecordData = loadedRecordings; // Initialize filtered list
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error processing recordings from snapshot: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          AppLocalizations.of(context)?.analyzedRecordings ?? 'Analyzed Recordings',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF444444),
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => FilterScreen()));
            },
            icon: Icon(Icons.filter_list),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.only(left: 15, right: 15, bottom: 15),
        children: [
          SizedBox(height: 10),
          StatefulBuilder(
            builder: (context, setState) {
              return ReusableTextForm(
                controller: _searchController,
                prefixIcon: Icon(Icons.search, color: Color(0xff9CA3AF)),
                hintText: AppLocalizations.of(context)?.searchRecordings ?? "Search recordings...",
                onChanged: (value) {
                  setState(() {}); // Update the clear button visibility
                  _filterRecordings(value);
                },
                suffixIcon: _searchController.text.isNotEmpty
                    ? GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          _filterRecordings('');
                          setState(() {}); // Update UI
                        },
                        child: Icon(Icons.clear, color: Color(0xff9CA3AF)),
                      )
                    : null,
              );
            },
          ),
          SizedBox(height: 26),
          if (_isLoading)
            Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: CircularProgressIndicator(),
              ),
            )
          else if (filteredRecordData.isEmpty)
            Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Text(
                  _searchController.text.isNotEmpty
                      ? (AppLocalizations.of(context)?.noRecordingsMatchSearch ?? 'No recordings match your search.')
                      : (AppLocalizations.of(context)?.noAnalyzedRecordingsFound ?? 'No analyzed recordings found.'),
                  style: TextStyle(
                    color: const Color(0xFF4B5563),
                    fontSize: 14,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            )
          else
            ...List.generate(
              filteredRecordData.length,
              (index) => GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => RecordingDetails(
                        recording: filteredRecordData[index].musicModel,
                        analysisResult: filteredRecordData[index].analysisResult,
                      ),
                    ),
                  );
                  // Navigator.push(
                  //   context,
                  //   MaterialPageRoute(
                  //     builder: (context) => CallSummaryScreen(
                  //       recording: filteredRecordData[index].musicModel,
                  //       analysisResult: filteredRecordData[index].analysisResult,
                  //     ),
                  //   ),
                  // );
                },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 16,
                ),
                margin: EdgeInsets.only(bottom: 14),
                decoration: ShapeDecoration(
                  color: const Color(0xFFF5F5F5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: ShapeDecoration(
                        color: const Color(0xFFC4D6FF),
                        shape: RoundedRectangleBorder(
                          side: BorderSide(color: const Color(0xFFE5E7EB)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Center(child: Image.asset("assets/wave.png")),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Text(
                            filteredRecordData[index].title,
                            style: TextStyle(
                              color: const Color(0xFF444444),
                              fontSize: 14,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                              height: 1.36,
                            ),
                          ),
                          SizedBox(height: 16),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Container(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  decoration: ShapeDecoration(
                                    color:
                                        _getEmotionBackgroundColor(filteredRecordData[index].buttonOne),
                                    shape: RoundedRectangleBorder(
                                      side: BorderSide(
                                        color: const Color(0xFFE5E7EB),
                                      ),
                                      borderRadius: BorderRadius.circular(9999),
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      filteredRecordData[index].buttonOne,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: _getEmotionTextColor(filteredRecordData[index].buttonOne),
                                        fontSize: 10,
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: filteredRecordData[index].buttonOne == "Rising Stress" || 
                                           filteredRecordData[index].buttonOne == "Sad" ||
                                           filteredRecordData[index].buttonOne == "Angry"
                                        ? Color(0xFFFFE2CF)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(9999),
                                    border: Border.all(
                                      width: 0.50,
                                      color: _getReliabilityBorderColor(filteredRecordData[index].buttonOne),
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      filteredRecordData[index].buttonTwo,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: const Color(0xFF4B5563),
                                        fontSize: 11,
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 9),
                          Text(
                            '${filteredRecordData[index].time}${filteredRecordData[index].date}',
                            style: TextStyle(
                              color: const Color(0xFF6B7280),
                              fontSize: 13,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: Color(0xffD1D5DB),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SizedBox(height: 38),
        ],
      ),
    );
  }

  Color _getEmotionBackgroundColor(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
      case 'excited':
        return Color(0xFFC6E7D2); // Light green
      case 'calm':
        return Color(0xFFC5DBFF); // Light blue
      case 'neutral':
        return Color(0xFFC5DBFF); // Light blue
      case 'sad':
        return Color(0xFFF7DEBE); // Light beige
      case 'angry':
      case 'rising stress':
      case 'stressed':
        return Color(0xFFFFD1D1); // Light red
      case 'surprised':
        return Color(0xFFE9D5FF); // Light purple
      default:
        return Color(0xFFC5DBFF); // Default to neutral blue
    }
  }

  Color _getEmotionTextColor(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
      case 'excited':
        return Color(0xFF15803D); // Green
      case 'calm':
        return Color(0xFF007AFF); // Blue
      case 'neutral':
        return Color(0xFF007AFF); // Blue
      case 'sad':
        return Color(0xFFB91C1C); // Red
      case 'angry':
      case 'rising stress':
      case 'stressed':
        return Color(0xFFDC2626); // Red
      case 'surprised':
        return Color(0xFF7C3AED); // Purple
      default:
        return Color(0xFF007AFF); // Default to blue
    }
  }

  Color _getReliabilityBorderColor(String emotion) {
    switch (emotion.toLowerCase()) {
      case 'happy':
      case 'excited':
        return Color(0xFF16A34A); // Green
      case 'calm':
        return Color(0xFF007AFF); // Blue
      case 'neutral':
        return Color(0xFF007AFF); // Blue
      case 'sad':
      case 'angry':
      case 'rising stress':
      case 'stressed':
        return Colors.transparent; // No border for stress
      case 'surprised':
        return Color(0xFF7C3AED); // Purple
      default:
        return Color(0xFF007AFF); // Default to blue
    }
  }
}

class RecordModel {
  final String title;
  final String buttonOne;
  final String buttonTwo;
  final String time;
  final String date;
  final MusicModel musicModel;
  final VoiceAnalysisResult analysisResult;

  RecordModel({
    required this.title,
    required this.buttonOne,
    required this.buttonTwo,
    required this.time,
    required this.date,
    required this.musicModel,
    required this.analysisResult,
  });
}
