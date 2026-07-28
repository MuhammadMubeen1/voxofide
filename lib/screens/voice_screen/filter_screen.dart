import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/screens/mood_screen/recording_details.dart';
import 'package:voxofide/services/analysis_storage_service.dart';
import 'package:voxofide/services/auth_service.dart';
import 'package:voxofide/services/openai_voice_analysis_service.dart';
import 'package:voxofide/widgets/reusable_textformfield.dart';
import 'package:intl/intl.dart';

import '../../widgets/round_button.dart';

class FilterScreen extends StatefulWidget {
  const FilterScreen({super.key});

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();
  StreamSubscription<DocumentSnapshot>? _filesStreamSubscription;
  
  List<RecordedAnalysis> _allAnalyses = [];
  List<RecordedAnalysis> _filteredAnalyses = [];
  bool _isLoading = true;
  
  final List tabData = [
    'Calm',
    'Neutral',
    'Stressed',
    'Mixed',
  ];

  final List<ModeSpecific> modeData = [
    ModeSpecific(color: Color(0xff22C55E), title: "High"),
    ModeSpecific(color: Color(0xffEAB308), title: "Medium"),
    ModeSpecific(color: Color(0xffF97316), title: "Low"),
  ];

  int _currentMoodIndex = 0; // -1 means no filter
  Set<int> _selectedReliabilityIndices = {}; // Multiple selection
  int _currentDurationIndex = -1; // -1 means no filter
  DateTime? _startDate;
  DateTime? _endDate;
  
  final List timeData = [
    'Short (0-5 min)',
    'Medium (5-20 min)',
    'Long (20+ min)',
  ];
  
  @override
  void initState() {
    super.initState();
    _setupAnalysesStream();
    _searchController.addListener(_applyFilters);
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    _filesStreamSubscription?.cancel();
    super.dispose();
  }
  
  void _setupAnalysesStream() {
    final user = _authService.currentUser;
    if (user == null) {
      setState(() {
        _allAnalyses = [];
        _filteredAnalyses = [];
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
        await _processAnalysesFromSnapshot(snapshot);
      },
      onError: (error) {
        debugPrint('Error listening to analyses stream: $error');
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      },
    );
  }

  Future<void> _processAnalysesFromSnapshot(DocumentSnapshot snapshot) async {
    if (!mounted) return;

    try {
      List<RecordedAnalysis> loadedAnalyses = [];

      if (snapshot.exists && snapshot.data() != null) {
        final data = snapshot.data() as Map<String, dynamic>;
        final files = data['files'] as List<dynamic>? ?? [];

        for (var fileData in files) {
          // Only include files that have analysis
          final hasAnalysis = fileData['hasAnalysis'] as bool? ?? false;
          if (!hasAnalysis) continue;

          final analysis = fileData['analysis'] as Map<String, dynamic>?;
          if (analysis == null) continue;

          final fileName = fileData['fileName'] as String? ?? '';
          final downloadUrl = fileData['downloadUrl'] as String? ?? fileData['filePath'] as String? ?? '';
          final importedAt = fileData['importedAt'] as String? ?? '';

          // Parse date
          DateTime dateRecorded;
          try {
            dateRecorded = DateTime.parse(importedAt);
          } catch (e) {
            dateRecorded = DateTime.now();
          }

          // Create VoiceAnalysisResult from analysis data
          final analysisResult = VoiceAnalysisResult.fromJson(analysis);

          // Create RecordedAnalysis
          loadedAnalyses.add(RecordedAnalysis(
            id: downloadUrl, // Use downloadUrl as unique ID
            filePath: downloadUrl,
            fileName: fileName,
            dateRecorded: dateRecorded,
            analysisResult: analysisResult,
          ));
        }
      }

      // Sort by date (newest first)
      loadedAnalyses.sort((a, b) => b.dateRecorded.compareTo(a.dateRecorded));

      if (mounted) {
        setState(() {
          _allAnalyses = loadedAnalyses;
          _filteredAnalyses = loadedAnalyses;
          _isLoading = false;
        });
        _applyFilters();
      }
    } catch (e) {
      debugPrint('Error processing analyses from snapshot: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  
  void _applyFilters() {
    List<RecordedAnalysis> filtered = List.from(_allAnalyses);
    
    // Apply search filter
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filtered = filtered.where((analysis) {
        return analysis.fileName.toLowerCase().contains(query) ||
               analysis.analysisResult.primaryEmotion.toLowerCase().contains(query) ||
               analysis.analysisResult.reliability.level.toLowerCase().contains(query);
      }).toList();
    }
    
    // Apply mood filter
    if (_currentMoodIndex >= 0 && _currentMoodIndex < tabData.length) {
      final selectedMood = tabData[_currentMoodIndex];
      if (selectedMood != 'Mixed') {
        filtered = filtered.where((analysis) {
          final mood = _getMoodLabel(analysis);
          return mood == selectedMood;
        }).toList();
      }
    }
    
    // Apply reliability filter
    if (_selectedReliabilityIndices.isNotEmpty) {
      filtered = filtered.where((analysis) {
        final reliability = analysis.analysisResult.reliability.level;
        return _selectedReliabilityIndices.any((index) {
          return modeData[index].title == reliability;
        });
      }).toList();
    }
    
    // Apply duration filter
    if (_currentDurationIndex >= 0) {
      filtered = filtered.where((analysis) {
        final duration = analysis.analysisResult.duration;
        switch (_currentDurationIndex) {
          case 0: // Short (0-5 min)
            return duration >= 0 && duration <= 300;
          case 1: // Medium (5-20 min)
            return duration > 300 && duration <= 1200;
          case 2: // Long (20+ min)
            return duration > 1200;
          default:
            return true;
        }
      }).toList();
    }
    
    // Apply date range filter
    if (_startDate != null || _endDate != null) {
      filtered = filtered.where((analysis) {
        final date = analysis.dateRecorded;
        if (_startDate != null && date.isBefore(_startDate!)) {
          return false;
        }
        if (_endDate != null && date.isAfter(_endDate!.add(Duration(days: 1)))) {
          return false;
        }
        return true;
      }).toList();
    }
    
    setState(() {
      _filteredAnalyses = filtered;
    });
  }
  
  void _resetFilters() {
    setState(() {
      _currentMoodIndex = 0; // Reset to "Mixed" (show all)
      _selectedReliabilityIndices.clear();
      _currentDurationIndex = -1;
      _startDate = null;
      _endDate = null;
      _searchController.clear();
    });
    _applyFilters();
  }
  
  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
    );
    
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _applyFilters();
    }
  }
  
  String _getMoodLabel(RecordedAnalysis analysis) {
    final avgMood = analysis.analysisResult.moodTimeline.isNotEmpty
        ? analysis.analysisResult.moodTimeline.reduce((a, b) => a + b) / 
          analysis.analysisResult.moodTimeline.length
        : 7.0;
    
    if (avgMood > 6.66) return 'Calm';
    if (avgMood >= 3.33) return 'Neutral';
    return 'Stressed';
  }
  
  Color _getMoodColor(String mood) {
    switch (mood) {
      case 'Calm':
        return Color(0xFF10B981);
      case 'Neutral':
        return Color(0xFF007AFF);
      case 'Stressed':
        return Color(0xFFEF4444);
      default:
        return Color(0xFF6B7280);
    }
  }
  
  Color _getReliabilityColor(String level) {
    switch (level) {
      case 'High':
        return Color(0xff22C55E);
      case 'Medium':
        return Color(0xffEAB308);
      case 'Low':
        return Color(0xffF97316);
      default:
        return Color(0xFF6B7280);
    }
  }
  
  String _formatDuration(double seconds) {
    final minutes = (seconds / 60).floor();
    final secs = (seconds % 60).floor();
    if (minutes > 0) {
      return '$minutes:${secs.toString().padLeft(2, '0')} min';
    }
    return '$secs sec';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () {
            Navigator.pop(context);
          },
          child: Icon(Icons.arrow_back, color: Colors.black),
        ),
        title: Text(
          'Recordings',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF444444),
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.only(left: 15, right: 15, bottom: 15),
              children: [
                SizedBox(height: 10),
                ReusableTextForm(
                  controller: _searchController,
                  prefixIcon: Icon(Icons.search, color: Color(0xff9CA3AF)),
                  hintText: "Search recordings...",
                ),



          SizedBox(height: 16),
          Text(
            'Mood',
            style: TextStyle(
              color: const Color(0xFF374151),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment:
              CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.start,
              spacing: 10,
              children: List.generate(tabData.length , (index)=> GestureDetector(
                onTap: (){
                  setState(() {
                    _currentMoodIndex = index;
                  });
                  _applyFilters();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: ShapeDecoration(
                    color:_currentMoodIndex==index? Color(0xFFEFF6FF):Color(0xFFF3F4F6),
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        width: 1,
                        color: _currentMoodIndex==index?Color(0xFFBFDBFE):Color(0xFFE5E7EB),
                      ),
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    spacing: 10,
                    children: [
                      Text(
                       tabData[index],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color:_currentMoodIndex==index? Color(0xFF3B82F6):Color(0xFF374151),
                          fontSize: 14,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),)
            ),
          ),
          SizedBox(height: 21),
          Text(
            'Reliability Level',
            style: TextStyle(
              color: const Color(0xFF374151),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.start,
            spacing: 10,
            children: List.generate(modeData.length, (index)=> GestureDetector(
              onTap: () {
                setState(() {
                  if (_selectedReliabilityIndices.contains(index)) {
                    _selectedReliabilityIndices.remove(index);
                  } else {
                    _selectedReliabilityIndices.add(index);
                  }
                });
                _applyFilters();
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 15,vertical: 8),
                decoration: ShapeDecoration(
                  color: _selectedReliabilityIndices.contains(index)
                      ? Color(0xFFEFF6FF)
                      : const Color(0xFFF3F4F6),
                  shape: RoundedRectangleBorder(
                    side: BorderSide(
                      width: 1,
                      color: _selectedReliabilityIndices.contains(index)
                          ? Color(0xFFBFDBFE)
                          : const Color(0xFFE5E7EB),
                    ),
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 10,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: ShapeDecoration(
                        color: modeData[index].color,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(color: const Color(0xFFE5E7EB)),
                          borderRadius: BorderRadius.circular(9999),
                        ),
                      ),
                    ),
                    Text(
                      modeData[index].title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _selectedReliabilityIndices.contains(index)
                            ? Color(0xFF3B82F6)
                            : const Color(0xFF374151),
                        fontSize: 14,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ))
          ),
          SizedBox(height: 16),
          Text(
            'Duration',
            style: TextStyle(
              color: const Color(0xFF374151),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 16),
        ...List.generate(timeData.length, (index)=>   GestureDetector(
          onTap: (){
            setState(() {
              _currentDurationIndex = _currentDurationIndex == index ? -1 : index;
            });
            _applyFilters();
          },
          child: Container(
            margin: EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
            decoration: ShapeDecoration(
              color: const Color(0xFFF9FAFB),
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  width: 1,
                  color: _currentDurationIndex==index?Color(0xffBFDBFE):Color(0xFFE5E7EB),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    timeData[index],
                    style: TextStyle(
                      color: _currentDurationIndex==index?Color(0xFF007AFF): Color(0xFF374151),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                Container(
                  width: 16,
                  height: 16,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: _currentDurationIndex==index?Color(0xff007AFF):Colors.black.withValues(alpha: 0),
                    shape:BoxShape.circle,
                    border: Border.all(color:  _currentDurationIndex==index?Colors.transparent:Color(0xFF9CA3AF)),
                  ),
                ),
              ],
            ),
          ),
        ),),
          SizedBox(height: 20),
          Text(
            'Date Range',
            style: TextStyle(
              color: const Color(0xFF374151),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 16),
          GestureDetector(
            onTap: _selectDateRange,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
              decoration: ShapeDecoration(
                color: const Color(0xFFF9FAFB),
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    width: 1,
                    color: _startDate != null || _endDate != null
                        ? Color(0xffBFDBFE)
                        : const Color(0xFFE5E7EB),
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Icon(Icons.calendar_today,color: Color(0xff6B7280),),
                  SizedBox(width: 10,),
                  Expanded(child: Text(
                    _startDate != null && _endDate != null
                        ? '${DateFormat('MMM d, yyyy').format(_startDate!)} - ${DateFormat('MMM d, yyyy').format(_endDate!)}'
                        : 'Select date range',
                    style: TextStyle(
                      color: const Color(0xFF374151),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                    ),
                  )),
                  Icon(Icons.arrow_forward_ios_rounded,color: Color(0xff9ca3af),)
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
          Text(
            'Results (${_filteredAnalyses.length})',
            style: TextStyle(
              color: const Color(0xFF374151),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 16),
          if (_filteredAnalyses.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Center(
                child: Text(
                  'No recordings found matching your filters',
                  style: TextStyle(
                    color: const Color(0xFF6B7280),
                    fontSize: 14,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            )
          else
            ..._filteredAnalyses.map((analysis) {
                  final mood = _getMoodLabel(analysis);
                  final reliability = analysis.analysisResult.reliability.level;
                  
                  return GestureDetector(
                    onTap: () {
                      // Create MusicModel from RecordedAnalysis
                      final durationInSeconds = analysis.analysisResult.duration;
                      final minutes = (durationInSeconds / 60).floor();
                      final secs = (durationInSeconds % 60).floor();
                      final durationString = minutes > 0 
                          ? '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}'
                          : '00:${secs.toString().padLeft(2, '0')}';
                      
                      final musicModel = MusicModel(
                        title: analysis.fileName,
                        time: '0 MB', // Size not available in RecordedAnalysis
                        filePath: analysis.filePath,
                        duration: durationString,
                        date: analysis.dateRecorded.toIso8601String(),
                      );
                      
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RecordingDetails(
                            recording: musicModel,
                            analysisResult: analysis.analysisResult,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      margin: EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 17),
                      decoration: ShapeDecoration(
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(
                            width: 1,
                            color: const Color(0xFFF3F4F6),
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        shadows: [
                          BoxShadow(
                            color: Color(0x0C000000),
                            blurRadius: 2,
                            offset: Offset(0, 1),
                            spreadRadius: 0,
                          )
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.start,
                        spacing: 10,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: ShapeDecoration(
                              color: const Color(0xFFD9EBFF),
                              shape: RoundedRectangleBorder(
                                side: BorderSide(color: const Color(0xFFE5E7EB)),
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Center(
                              child: Image.asset("assets/Group 1.png"),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Text(
                                  analysis.fileName,
                                  style: TextStyle(
                                    color: const Color(0xFF111827),
                                    fontSize: 14,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: 4,),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  spacing: 10,
                                  children: [
                                    Text(
                                      mood,
                                      style: TextStyle(
                                        color: _getMoodColor(mood),
                                        fontSize: 12,
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                    Container(
                                      width: 4,
                                      height: 4,
                                      decoration: ShapeDecoration(
                                        color: const Color(0xFFD1D5DB),
                                        shape: RoundedRectangleBorder(
                                          side: BorderSide(color: const Color(0xFFE5E7EB)),
                                          borderRadius: BorderRadius.circular(9999),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '$reliability Reliability',
                                      style: TextStyle(
                                        color: _getReliabilityColor(reliability),
                                        fontSize: 12,
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w400,
                                      ),
                                    )
                                  ],
                                ),
                                SizedBox(height: 4,),
                                Text(
                                  '${_formatDuration(analysis.analysisResult.duration)} • ${DateFormat('MMM d, yyyy').format(analysis.dateRecorded)}',
                                  style: TextStyle(
                                    color: const Color(0xFF6B7280),
                                    fontSize: 12,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w400,
                                  ),
                                )
                              ],
                            ),
                          ),
                          Icon(Icons.arrow_forward_ios_rounded,color: Color(0xff9CA3AF),)
                        ],
                      ),
                    ),
                  );
                }),
          SizedBox(height: 16),
          RoundButton(
            title: "Reset Filter",
            onTap: _resetFilters,
          ),

          SizedBox(height: 32),
        ],
      ),
    );
  }
}


class ModeSpecific{
  final String title;
  final Color color;
  ModeSpecific({required this.color,required this.title});
}