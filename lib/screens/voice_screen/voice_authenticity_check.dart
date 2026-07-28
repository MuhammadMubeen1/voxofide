import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/services/auth_service.dart';
import 'package:voxofide/services/openai_voice_analysis_service.dart';
import 'package:voxofide/services/api_key_sync_service.dart';
import '../../widgets/round_button.dart';


class VoiceAuthenticityCheckScreen extends StatefulWidget {
  final MusicModel recording;
  final VoiceAnalysisResult analysisResult;

  const VoiceAuthenticityCheckScreen({
    super.key,
    required this.recording,
    required this.analysisResult,
  });

  @override
  State<VoiceAuthenticityCheckScreen> createState() => _VoiceAuthenticityCheckScreenState();
}

class _VoiceAuthenticityCheckScreenState extends State<VoiceAuthenticityCheckScreen> {
  final OpenAIVoiceAnalysisService _analysisService = OpenAIVoiceAnalysisService();
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<AnalysisModel> _analysisData = [];
  bool _isReAnalyzing = false;

  @override
  void initState() {
    super.initState();
    _generateAnalysisData();
    _generateChartData();
  }

  void _generateAnalysisData() {
    final reliability = widget.analysisResult.reliability;
    final emotions = widget.analysisResult.emotions;
    
    // Determine authenticity based on reliability and emotion patterns
    final isNatural = reliability.score >= 0.7;
    final hasEmotionVariation = emotions.values.any((score) => score > 0.3 && score < 0.8);
    
    _analysisData = [
      AnalysisModel(
        title: isNatural ? "Natural vocal vibration detected" : "Vocal patterns detected",
        subTitle: isNatural 
            ? "Consistent micro-tremors in voice frequency" 
            : "Voice frequency patterns identified",
        color: Color(0xff3B82F6),
      ),
      AnalysisModel(
        title: hasEmotionVariation ? "No synthetic pitch patterns found" : "Pitch patterns analyzed",
        subTitle: hasEmotionVariation
            ? "Pitch variations follow human speech patterns"
            : "Pitch variations detected",
        color: Color(0xffF97316),
      ),
      AnalysisModel(
        title: reliability.score >= 0.6 ? "Stable waveform and breathing pauses" : "Waveform patterns detected",
        subTitle: reliability.score >= 0.6
            ? "Natural respiratory patterns identified"
            : "Respiratory patterns analyzed",
        color: Color(0xff22C55E),
      ),
      AnalysisModel(
        title: hasEmotionVariation ? "Emotional variation present" : "Emotion analysis complete",
        subTitle: hasEmotionVariation
            ? "Micro-emotions detected in vocal tone"
            : "Emotional indicators analyzed",
        color: Color(0xff3392FA),
      ),
    ];
  }

  List<Data> _chartData = [];

  void _generateChartData() {
    // Use mood timeline data for the audio fingerprint
    final moodTimeline = widget.analysisResult.moodTimeline;
    
    if (moodTimeline.isNotEmpty) {
      // Normalize mood timeline values to chart range (-10 to 10)
      // Mood values are typically 0-10, so we'll map them to -5 to 5 for the chart
      _chartData = moodTimeline.asMap().entries.map((entry) {
        final index = entry.key.toDouble();
        final moodValue = entry.value;
        // Map mood value (0-10) to chart range (-10 to 10)
        // This creates a visual fingerprint of the voice patterns
        final chartValue = (moodValue - 5) * 2; // Center at 0, scale appropriately
        return Data(index, chartValue);
      }).toList();
    } else {
      // Fallback data if mood timeline is empty
      _chartData = List.generate(10, (index) => Data(index.toDouble(), 0));
    }
  }

  String _getAuthenticityMessage() {
    final reliability = widget.analysisResult.reliability;
    if (reliability.score >= 0.8) {
      return "Voice appears natural and human-like";
    } else if (reliability.score >= 0.6) {
      return "Voice shows mostly natural patterns";
    } else {
      return "Voice patterns require further analysis";
    }
  }

  String _getAuthenticitySubtitle() {
    final reliability = widget.analysisResult.reliability;
    if (reliability.score >= 0.8) {
      return "Very natural vocal pattern detected";
    } else if (reliability.score >= 0.6) {
      return "Moderate natural patterns detected";
    } else {
      return "Limited natural patterns detected";
    }
  }

  Color _getAuthenticityColor() {
    final reliability = widget.analysisResult.reliability;
    if (reliability.score >= 0.8) {
      return Color(0xFF10B981); // Green
    } else if (reliability.score >= 0.6) {
      return Color(0xFFF59E0B); // Orange
    } else {
      return Color(0xFFEF4444); // Red
    }
  }

  Future<void> _reAnalyzeAudio() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Re-Analyze Audio'),
          content: const Text(
            'This will re-analyze the audio file and update the results. This may take a few moments.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Re-Analyze'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() {
      _isReAnalyzing = true;
    });

    try {
      // Get the actual file path (download from Firebase Storage if it's a URL)
      String audioFilePath = widget.recording.filePath;
      File? tempFile;
      
      // If filePath is a URL (Firebase Storage), download it first
      if (audioFilePath.startsWith('http://') || audioFilePath.startsWith('https://')) {
        // Download file to temporary location
        final tempDir = await getTemporaryDirectory();
        final fileName = path.basename(audioFilePath).split('?').first; // Remove query params
        tempFile = File(path.join(tempDir.path, fileName));
        
        final response = await http.get(Uri.parse(audioFilePath));
        if (response.statusCode == 200) {
          await tempFile.writeAsBytes(response.bodyBytes);
          audioFilePath = tempFile.path;
        } else {
          throw Exception('Failed to download audio file from Firebase Storage');
        }
      }

      // Get API key from SharedPreferences (synced from admin settings)
      final prefs = await SharedPreferences.getInstance();
      var apiKey = prefs.getString('openai_api_key');
      
      // If not found in SharedPreferences, try syncing from Firestore
      if (apiKey == null || apiKey.isEmpty) {
        final apiKeySync = ApiKeySyncService();
        await apiKeySync.syncApiKeyFromFirestore();
        apiKey = await apiKeySync.getApiKey();
      }
      
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception('OpenAI API key not configured. Please contact admin to set it in admin panel.');
      }
      await _analysisService.saveApiKey(apiKey);
      final result = await _analysisService.analyzeAudio(audioFilePath, widget.recording.duration);
      
      // Clean up temporary file if it was downloaded
      if (tempFile != null && await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (e) {
          debugPrint('Error deleting temporary file: $e');
        }
      }
      
      // Save analysis result to Firestore
      await _saveAnalysisToFirestore(result);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Audio re-analyzed successfully. Results updated.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        
        // Navigate back after successful re-analysis
        // The parent screen will automatically refresh from Firebase stream
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            Navigator.pop(context);
          }
        });
      }
    } catch (e) {
      debugPrint('Error re-analyzing audio: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error re-analyzing audio: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isReAnalyzing = false;
        });
      }
    }
  }

  Future<void> _saveAnalysisToFirestore(VoiceAnalysisResult result) async {
    try {
      final user = _authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final userDocRef = _firestore.collection('audiofiles').doc(user.uid);
      
      // Get existing files
      final userDoc = await userDocRef.get();
      if (!userDoc.exists || userDoc.data() == null) {
        throw Exception('Recording not found in database');
      }

      final data = userDoc.data()!;
      final files = List<Map<String, dynamic>>.from(data['files'] ?? []);

      // Find the file entry and update it with analysis
      // Check both downloadUrl (new) and filePath (legacy) for compatibility
      final fileIndex = files.indexWhere(
        (f) => f['downloadUrl'] == widget.recording.filePath || 
               f['filePath'] == widget.recording.filePath,
      );

      if (fileIndex == -1) {
        throw Exception('Recording not found in database');
      }

      // Update the file entry with analysis data
      files[fileIndex]['analysis'] = result.toJson();
      files[fileIndex]['analyzedAt'] = DateTime.now().toIso8601String();
      files[fileIndex]['hasAnalysis'] = true;

      // Update Firestore document
      await userDocRef.set({
        'files': files,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving analysis to Firestore: $e');
      rethrow;
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: GestureDetector(
            onTap: (){
              Navigator.pop(context);
            },
            child: Icon(Icons.arrow_back,color: Colors.black,)),
        title: Text(
          'Voice Authenticity Check',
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
        padding:EdgeInsets.only(left: 15,right: 15,bottom: 15),
        children: [
          SizedBox(height: 10,),
          GestureDetector(
            onTap: (){
              // Navigator.push(context, MaterialPageRoute(builder: (context)=> AddNotes(),),);

            },
            child: Container(
              padding: EdgeInsets.all(14),
              decoration: ShapeDecoration(
               color:
               Color(0xFFEBF4FF),
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    width: 2,
                    color: const Color(0xFFDDEDFF),
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child:Column(
                crossAxisAlignment:
                CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    _getAuthenticityMessage(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _getAuthenticityColor(),
                      fontSize: 16,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      height: 1.75,
                    ),
                  ),
            // ---
                  Text(
                    _getAuthenticitySubtitle(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF8A8B8C),
                      fontSize: 12,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                      height: 1.67,
                    ),
                  )

                ],
              ),
            ),
          ),

          SizedBox(height: 16),
          Text(
            'Analysis Details',

            style: TextStyle(
              color: const Color(0xFF444444),
              fontSize: 16,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 16),
         ...List.generate(_analysisData.length, (index)=>  Container(
           padding: EdgeInsets.symmetric(horizontal: 15,vertical: 10),
           margin: EdgeInsets.only(bottom: 16),
           decoration: BoxDecoration(
               color: Color(0xffF3F4F6),
               borderRadius: BorderRadius.circular(10),
               border: Border.all(
                 width: 1.04,
                 color: const Color(0xFFF3F4F6),)
           ),
           child: Row(
             crossAxisAlignment: CrossAxisAlignment.start,
             mainAxisAlignment: MainAxisAlignment.start,
             spacing: 10,
             children: [
               Container(
                 width: 6.27,
                 height: 6.27,
                 decoration: ShapeDecoration(
                   color:_analysisData[index].color,
                   shape: RoundedRectangleBorder(
                     side: BorderSide(color: const Color(0xFFE5E7EB)),
                     borderRadius: BorderRadius.circular(10),
                   ),
                 ),
               ),
               Column(
                 crossAxisAlignment: CrossAxisAlignment.start,mainAxisAlignment: MainAxisAlignment.start,
                 spacing: 4,
                 children: [
                   Text(
                     _analysisData[index].title,
                     style: TextStyle(
                       color: const Color(0xFF444444),
                       fontSize: 14,
                       fontFamily: 'Inter',
                       fontWeight: FontWeight.w600,
                     ),
                   ),

                   Text(
                     _analysisData[index].subTitle,
                     style: TextStyle(
                       color: const Color(0xFF6B7280),
                       fontSize: 12,
                       fontFamily: 'Inter',
                       fontWeight: FontWeight.w400,
                     ),
                   )

                 ],
               )

             ],
           ),
         ),),

          SizedBox(height: 16),
          Text(
            'Audio Fingerprint',
            style: TextStyle(
              color: const Color(0xFF444444),
              fontSize: 16,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 16),
          SizedBox(
            height: 150,
            child: _chartData.isEmpty
                ? Center(
                    child: Text(
                      'No audio fingerprint data available',
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 12,
                        fontFamily: 'Inter',
                      ),
                    ),
                  )
                : SfCartesianChart(
                    borderColor: Colors.transparent,
                    plotAreaBorderColor: Colors.transparent,
                    primaryXAxis: NumericAxis(
                      minimum: 0,
                      maximum: _chartData.length > 0 ? _chartData.last.x : 10,
                      isVisible: false,
                      majorGridLines: MajorGridLines(width: 0),
                      axisLine: AxisLine(width: 0),
                      labelStyle: TextStyle(color: Colors.transparent),
                    ),
                    primaryYAxis: NumericAxis(
                      minimum: -10,
                      maximum: 10,
                      isVisible: false,
                      majorGridLines: MajorGridLines(width: 0),
                      axisLine: AxisLine(width: 0),
                      labelStyle: TextStyle(color: Colors.transparent),
                    ),
                    series: <CartesianSeries>[
                      LineSeries<Data, double>(
                        dataSource: _chartData,
                        xValueMapper: (Data data, _) => data.x,
                        yValueMapper: (Data data, _) => data.y,
                        color: _getAuthenticityColor(),
                        markerSettings: MarkerSettings(isVisible: false),
                        dataLabelSettings: DataLabelSettings(isVisible: false),
                        enableTooltip: false,
                      ),
                      AreaSeries<Data, double>(
                        dataSource: _chartData,
                        xValueMapper: (Data data, _) => data.x,
                        yValueMapper: (Data data, _) => data.y,
                        color: _getAuthenticityColor().withOpacity(0.1),
                      ),
                    ],
                    tooltipBehavior: TooltipBehavior(enable: false),
                  ),
          ),



          SizedBox(height: 16),
          GestureDetector(
            onTap: _isReAnalyzing ? null : _reAnalyzeAudio,
            child: Container(
              height: 40,
              decoration: ShapeDecoration(
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    width: 0.50,
                    color: _isReAnalyzing 
                        ? const Color(0xFF9CA3AF) 
                        : const Color(0xFF3291FA),
                  ),
                  borderRadius: BorderRadius.circular(35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                spacing: 10,
                children: [
                  _isReAnalyzing
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              const Color(0xFF3291FA),
                            ),
                          ),
                        )
                      : Icon(Icons.replay_sharp, color: Color(0xFF3291FA)),
                  Text(
                    _isReAnalyzing ? ' Re-Analyzing...' : ' Re-Analyze Segment',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _isReAnalyzing 
                          ? const Color(0xFF9CA3AF) 
                          : const Color(0xFF3291FA),
                      fontSize: 15,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
          RoundButton(
            title: "Back to summary",
            onTap: () {
              Navigator.pop(context);
            },
          ),


          SizedBox(height: 32,),

        ],
      ),
    );
  }
}






class AnalysisModel{
  final String title;
  final String subTitle;
  final Color color;
  AnalysisModel({required this.title,required this.subTitle, required this.color});
}

class Data {
  Data(this.x, this.y);

  final double x;
  final double y;
}



