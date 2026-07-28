import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/screens/voice_screen/playback_view.dart';
import 'package:voxofide/services/openai_voice_analysis_service.dart';
import 'package:voxofide/localization/app_localizations.dart';

import '../../widgets/round_button.dart';

class MoodTimelineScreen extends StatefulWidget {
  final VoiceAnalysisResult analysisResult;
  final MusicModel recording;
  const MoodTimelineScreen({super.key, required this.analysisResult, required this.recording});

  @override
  State<MoodTimelineScreen> createState() => _MoodTimelineScreenState();
}

class _MoodTimelineScreenState extends State<MoodTimelineScreen> {
  bool _isClicked = false;
  late List<ChartData> getChartData;

  @override
  void initState() {
    super.initState();
    getChartData = _generateChartData();
  }

  double _parseDurationString(String durationStr) {
    if (durationStr.isEmpty) return 0.0;
    
    try {
      // Try parsing as "MM:SS" or "HH:MM:SS" format
      final parts = durationStr.split(':');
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
      }
    } catch (e) {
      debugPrint('Error parsing duration: $e');
    }
    return 0.0;
  }

  List<ChartData> _generateChartData() {
    // Use real data if available, otherwise use defaults
    if (widget.analysisResult.moodTimeline.isNotEmpty) {
      final moodValues = widget.analysisResult.moodTimeline;
      // Use analysis result duration (in seconds), or parse from recording duration string
      final duration = widget.analysisResult.duration > 0 
          ? widget.analysisResult.duration 
          : _parseDurationString(widget.recording.duration);
      
      // Generate time labels based on duration
      final numPoints = moodValues.length;
      final interval = duration / numPoints;
      
      return List.generate(numPoints, (index) {
        final timeSeconds = index * interval;
        final minutes = (timeSeconds / 60).floor();
        final seconds = (timeSeconds % 60).floor();
        final timeLabel = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
        
        // Convert mood value (0-10) to chart level (0-2)
        // 0-3.33 = Stressed (0), 3.33-6.66 = Neutral (1), 6.66-10 = Calm (2)
        final moodValue = moodValues[index];
        double level;
        Color color;
        String emoji;
        
        if (moodValue <= 3.33) {
          level = 0.0; // Stressed
          color = const Color(0xFFEF4444); // Red
          emoji = '😡';
        } else if (moodValue <= 6.66) {
          level = 1.0; // Neutral
          color = const Color(0xFFF59E0B); // Orange
          emoji = '😐';
        } else {
          level = 2.0; // Calm
          color = const Color(0xFF10B981); // Green
          emoji = '😊';
        }
        
        // Adjust level based on exact mood value for smoother visualization
        if (moodValue > 3.33 && moodValue <= 6.66) {
          // Map 3.33-6.66 to 0.5-1.5 for smoother transition
          level = 0.5 + ((moodValue - 3.33) / 3.33) * 1.0;
        } else if (moodValue > 6.66) {
          // Map 6.66-10 to 1.5-2.0
          level = 1.5 + ((moodValue - 6.66) / 3.34) * 0.5;
        } else {
          // Map 0-3.33 to 0-0.5
          level = (moodValue / 3.33) * 0.5;
        }
        
        return ChartData(timeLabel, level, color, emoji);
      });
    } else {
      // Default data if no analysis result
      return [
        ChartData('00:00', 2, const Color(0xF6086ED9E), '😄'),
        ChartData('02:00', 1.5, const Color(0xF60F77719), '😡'),
        ChartData('04:30', 1, const Color(0xF608E8AFB), '😊'),
        ChartData('09:10', 1, const Color(0xF60FB9964), '😢'),
        ChartData('15:20', 1.5, const Color(0xF60F75A6B), '😡'),
      ];
    }
  }
  
  List<Widget> _buildTimelineSegments(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    if (widget.analysisResult.moodTimeline.isEmpty) {
      // Return default segments
      return [
        _buildTimelineSegment('00:00', '04:30', localizations?.mostlyCalm ?? 'Mostly calm', 'assets/happy.png'),
        _buildTimelineSegment('04:30', '09:10', localizations?.mostlyNeutral ?? 'Mostly neutral', 'assets/happy.png'),
        _buildTimelineSegment('09:10', '15:20', localizations?.mostlyCalm ?? 'Mostly calm', 'assets/happy.png'),
      ];
    }
    
    final moodValues = widget.analysisResult.moodTimeline;
    final duration = _parseDurationString(widget.recording.duration);
    final numSegments = (moodValues.length / 2).ceil().clamp(1, 3); // Max 3 segments
    final segmentDuration = duration / numSegments;
    
    return List.generate(numSegments, (index) {
      final startTime = index * segmentDuration;
      final endTime = (index + 1) * segmentDuration;
      
      final startMinutes = (startTime / 60).floor();
      final startSeconds = (startTime % 60).floor();
      final endMinutes = (endTime / 60).floor();
      final endSeconds = (endTime % 60).floor();
      
      final startLabel = '${startMinutes.toString().padLeft(2, '0')}:${startSeconds.toString().padLeft(2, '0')}';
      final endLabel = '${endMinutes.toString().padLeft(2, '0')}:${endSeconds.toString().padLeft(2, '0')}';
      
      // Get average mood for this segment
      final segmentStartIndex = (index * moodValues.length / numSegments).floor();
      final segmentEndIndex = ((index + 1) * moodValues.length / numSegments).floor();
      final segmentValues = moodValues.sublist(
        segmentStartIndex,
        segmentEndIndex.clamp(0, moodValues.length),
      );
      final avgMood = segmentValues.reduce((a, b) => a + b) / segmentValues.length;
      
      String description;
      String imageAsset;
      
      if (avgMood <= 3.33) {
        description = localizations?.mostlyStressed ?? 'Mostly stressed';
        imageAsset = 'assets/4.png'; // Angry
      } else if (avgMood <= 6.66) {
        description = localizations?.mostlyNeutral ?? 'Mostly neutral';
        imageAsset = 'assets/5.png'; // Calm
      } else {
        description = localizations?.mostlyCalm ?? 'Mostly calm';
        imageAsset = 'assets/1.png'; // Happy
      }
      
      return _buildTimelineSegment(startLabel, endLabel, description, imageAsset);
    });
  }
  
  Widget _buildTimelineSegment(String startTime, String endTime, String description, String imageAsset) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        decoration: ShapeDecoration(
          color: const Color(0xFFF6FAFF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(imageAsset),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Text(
                    '$startTime – $endTime',
                    style: TextStyle(
                      color: const Color(0xFF444444),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    description,
                    style: TextStyle(
                      color: const Color(0xFF4B5563),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 10),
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
              child: Icon(Icons.play_arrow_rounded, color: Color(0xff3392FA)),
            ),
          ],
        ),
      ),
    );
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
          AppLocalizations.of(context)?.moodTimeline ?? 'Mood Timeline',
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
          Center(
            child: Text(
              AppLocalizations.of(context)?.emotionalIntensityChanged ?? 'How emotional intensity changed during\nthe call',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF666666),
                fontSize: 12,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(height: 26),
          _isClicked
              ? GestureDetector(
                  onTap: () {
                    setState(() {
                      _isClicked = !_isClicked;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xF60F5F5F5),
                      // light card bg like screenshot
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: SfCartesianChart(
                      plotAreaBorderWidth: 0,
                      plotAreaBackgroundColor: Colors.transparent,
                      // light blue area
                      tooltipBehavior: TooltipBehavior(enable: false),

                      primaryXAxis: CategoryAxis(
                        axisLine: const AxisLine(width: 0),
                        majorGridLines: const MajorGridLines(
                          width: 0.3,
                          color: Color(0xFFCDD4E0),
                        ),
                        majorTickLines: const MajorTickLines(size: 0),
                        labelStyle: const TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 11,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                        ),
                        title: AxisTitle(
                          text: AppLocalizations.of(context)?.callDuration ?? 'Call Duration',
                          textStyle: const TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 12,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),

                      primaryYAxis: NumericAxis(
                        minimum: 0,
                        maximum: 2,
                        interval: 0.5,
                        axisLine: const AxisLine(width: 0),
                        majorGridLines: const MajorGridLines(
                          width: 0.3,
                          color: Color(0xFFCDD4E0),
                        ),
                        majorTickLines: const MajorTickLines(size: 0),
                        axisLabelFormatter: (AxisLabelRenderDetails args) {
                          final localizations = AppLocalizations.of(context);
                          String text = '';
                          final value = args.value;
                          if (value <= 0.5) {
                            text = localizations?.stressed ?? 'Stressed';
                          } else if (value <= 1.5) {
                            text = localizations?.neutral ?? 'Neutral';
                          } else {
                            text = localizations?.calm ?? 'Calm';
                          }
                          return ChartAxisLabel(
                            text,
                            args.textStyle.copyWith(
                              color: const Color(0xFF666666),
                              fontSize: 12,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                            ),
                          );
                        },
                        title: AxisTitle(
                          text: AppLocalizations.of(context)?.emotionalIntensity ?? 'Emotional Intensity',
                          textStyle: const TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 12,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),

                      series: <CartesianSeries<ChartData, String>>[
                        // Filled area under the curve
                        SplineAreaSeries<ChartData, String>(
                          dataSource: getChartData,
                          xValueMapper: (ChartData data, _) => data.time,
                          yValueMapper: (ChartData data, _) => data.level,
                          borderColor: const Color(0xFF3B82F6),
                          borderWidth: 2,
                          color: const Color(0xF60E3EAF6),
                        ),

                        // Line with points on top (for sharper markers/colors)
                        SplineSeries<ChartData, String>(
                          dataSource: getChartData,
                          xValueMapper: (ChartData data, _) => data.time,
                          yValueMapper: (ChartData data, _) => data.level,
                          pointColorMapper: (ChartData data, _) => data.color,
                          width: 2,
                          markerSettings: const MarkerSettings(
                            isVisible: true,
                            height: 8,
                            width: 8,
                            shape: DataMarkerType.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : GestureDetector(
                  onTap: () {
                    setState(() {
                      _isClicked = !_isClicked;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(
                        0xF80CEDBEB,
                      ), // light blue like the sample
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: SfCartesianChart(
                      plotAreaBorderWidth: 0,
                      plotAreaBackgroundColor: Colors.transparent,
                      tooltipBehavior: TooltipBehavior(enable: false),

                      // X-axis: call duration labels
                      primaryXAxis: CategoryAxis(
                        axisLine: const AxisLine(width: 0),
                        majorGridLines: const MajorGridLines(width: 0),
                        majorTickLines: const MajorTickLines(size: 0),
                        labelStyle: const TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 11,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                        ),
                        title: AxisTitle(
                          text: AppLocalizations.of(context)?.callDuration ?? 'Call Duration',
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF7C7C8A),
                          ),
                        ),
                      ),

                      // Y-axis: levels mapped to text
                      primaryYAxis: NumericAxis(
                        minimum: 0,
                        maximum: 2,
                        interval: 0.5,
                        labelRotation: 270,
                        // ← THIS makes labels vertical (top → bottom)
                        axisLine: const AxisLine(width: 0),
                        majorGridLines: const MajorGridLines(width: 0),
                        majorTickLines: const MajorTickLines(size: 0),

                        axisLabelFormatter: (AxisLabelRenderDetails args) {
                          final localizations = AppLocalizations.of(context);
                          String text = '';
                          final value = args.value;
                          if (value <= 0.5) {
                            text = localizations?.stressed ?? 'Stressed';
                          } else if (value <= 1.5) {
                            text = localizations?.neutral ?? 'Neutral';
                          } else {
                            text = localizations?.calm ?? 'Calm';
                          }

                          return ChartAxisLabel(
                            text,
                            args.textStyle.copyWith(
                              color: const Color(0xFF666666),
                              fontSize: 12,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                            ),
                          );
                        },
                      ),

                      series: <CartesianSeries<ChartData, String>>[
                        ColumnSeries<ChartData, String>(
                          dataSource: getChartData,
                          xValueMapper: (ChartData data, _) => data.time,
                          yValueMapper: (ChartData data, _) => data.level,
                          pointColorMapper: (ChartData data, _) => data.color,
                          width: 0.7,
                          borderRadius: BorderRadius.circular(40),

                          isTrackVisible: true,
                          trackColor: Color(0xffE5E7EB),
                          dataLabelSettings: DataLabelSettings(
                            isVisible: true,
                            labelAlignment: ChartDataLabelAlignment.top,
                            builder:
                                (
                                  dynamic data,
                                  dynamic point,
                                  dynamic series,
                                  int pointIndex,
                                  int seriesIndex,
                                ) {
                                  final ChartData d = data as ChartData;
                                  return Text(
                                    d.emoji,
                                    style: const TextStyle(fontSize: 26),
                                  );
                                },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          SizedBox(height: 16),
          ..._buildTimelineSegments(context),
          SizedBox(height: 16),
          RoundButton(
            title: AppLocalizations.of(context)?.backToSummary ?? "Back to Summary",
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

class ChartData {
  final String time; // x-axis label
  final double level; // 0 = Stressed, 1 = Neutral, 2 = Calm
  final Color color;
  final String emoji;

  ChartData(this.time, this.level, this.color, this.emoji);
}
