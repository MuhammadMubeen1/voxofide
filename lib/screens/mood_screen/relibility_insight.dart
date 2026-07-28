import 'package:flutter/material.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/screens/voice_screen/playback_view.dart';
import 'package:voxofide/services/openai_voice_analysis_service.dart';
import '../../widgets/round_button.dart';

class RelibilityInsightScreen extends StatefulWidget {
  final VoiceAnalysisResult? analysisResult;
  final MusicModel recording;
  
  const RelibilityInsightScreen({
    super.key,
    this.analysisResult,
    required this.recording,
  });

  @override
  State<RelibilityInsightScreen> createState() =>
      _RelibilityInsightScreenState();
}

class _RelibilityInsightScreenState extends State<RelibilityInsightScreen> {
  List<MoodInsight> _insights = [];

  @override
  void initState() {
    super.initState();
    _generateInsights();
  }

  void _generateInsights() {
    if (widget.analysisResult == null) return;
    
    // Get key_insights from analysis result
    final keyInsightsData = widget.analysisResult!.analysis['key_insights'];
    if (keyInsightsData == null) return;
    
    // Handle both list and array formats
    List<dynamic> keyInsightsList;
    if (keyInsightsData is List) {
      keyInsightsList = keyInsightsData;
    } else {
      return;
    }
    
    if (keyInsightsList.isEmpty) return;
    
    // Get primary emotion (mood type) from analysis result
    final moodType = widget.analysisResult!.primaryEmotion.isNotEmpty
        ? widget.analysisResult!.primaryEmotion
        : (widget.analysisResult!.analysis['primary_emotion'] as String? ?? 'Calm');
    
    // Convert key insights to MoodInsight objects
    final insights = <MoodInsight>[];
    for (int i = 0; i < keyInsightsList.length; i++) {
      final insightText = keyInsightsList[i];
      if (insightText is String && insightText.isNotEmpty) {
        insights.add(MoodInsight(
          text: insightText,
          index: i + 1,
          moodType: moodType,
        ));
      }
    }
    
    _insights = insights;
  }

  String _getReliabilityDescription() {
    if (widget.analysisResult == null) {
      return 'Some hesitation appeared during key moments.';
    }
    
    final level = widget.analysisResult!.reliability.level.toLowerCase();
    final score = widget.analysisResult!.reliability.score;
    
    if (level == 'high' || score >= 0.8) {
      return 'Consistent and confident throughout the recording.';
    } else if (level == 'medium' || score >= 0.5) {
      return 'Some hesitation appeared during key moments.';
    } else {
      return 'Significant uncertainty detected in multiple segments.';
    }
  }

  Color _getReliabilityColor() {
    if (widget.analysisResult == null) {
      return const Color(0xF90FFF6C7);
    }
    
    final level = widget.analysisResult!.reliability.level.toLowerCase();
    final score = widget.analysisResult!.reliability.score;
    
    if (level == 'high' || score >= 0.8) {
      return const Color(0xF9E6FFE6); // Light green
    } else if (level == 'medium' || score >= 0.5) {
      return const Color(0xF90FFF6C7); // Light yellow/orange
    } else {
      return const Color(0xF9FFE6E6); // Light red
    }
  }



  @override
  Widget build(BuildContext context) {
    final reliabilityLevel = widget.analysisResult?.reliability.level ?? 'Medium';
    final reliabilityDescription = _getReliabilityDescription();
    final reliabilityColor = _getReliabilityColor();
    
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
          'Reliability Insights',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF444444),
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.only(left: 15, right: 15, bottom: 15),
        children: [
          SizedBox(height: 10),
          Container(
            padding: EdgeInsets.all(14),
            decoration: ShapeDecoration(
              color: reliabilityColor,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: const Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(20),
              ),
              shadows: [
                BoxShadow(
                  color: Color(0x0C000000),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$reliabilityLevel Reliability',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF171818),
                    fontSize: 22,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  reliabilityDescription,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF4B5563),
                    fontSize: 13,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 32),
          if (_insights.isEmpty)
            Container(
              padding: EdgeInsets.all(20),
              child: Text(
                'No significant stress spikes detected in this recording.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF4B5563),
                  fontSize: 14,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w400,
                ),
              ),
            )
          else
            ..._insights.map((insight) => Container(
              width: double.infinity,
              margin: EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
              decoration: ShapeDecoration(
                color: const Color(0xFFF5F5F5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF97316),
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Key Insight ${insight.index}',
                              style: TextStyle(
                                color: const Color(0xFF444444),
                                fontSize: 14,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(width: 8),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE5E7EB),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                insight.moodType,
                                style: TextStyle(
                                  color: const Color(0xFF444444),
                                  fontSize: 10,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Text(
                          insight.text,
                          style: TextStyle(
                            color: const Color(0xFF4B5563),
                            fontSize: 12,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PlaybackView(
                              analysisResult: widget.analysisResult,
                              recording: widget.recording,
                          ),
                        ),
                      );
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          color: Color(0xFF3291FA),
                          size: 15,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'View',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: const Color(0xFF3291FA),
                            fontSize: 12,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )),
          SizedBox(height: 38),
          RoundButton(
            title: "Back to Summary",
            onTap: () {
              Navigator.pop(context);
            },
          ),

          SizedBox(height: 32),
        ],
      ),
    );
  }
}

class MoodInsight {
  final String text;
  final int index;
  final String moodType;

  MoodInsight({
    required this.text,
    required this.index,
    required this.moodType,
  });
}

