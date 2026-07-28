import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:horizontal_stepper_flutter/horizontal_stepper_flutter.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/screens/auth_screen/call_summary.dart';
import 'package:voxofide/services/openai_voice_analysis_service.dart';
import 'package:voxofide/services/auth_service.dart';
import 'package:voxofide/services/api_key_sync_service.dart';

class AnalyzeRecordingScreen extends StatefulWidget {
  final bool toneCheck;
  final bool syntheticCheck;
  final MusicModel recording;
  const AnalyzeRecordingScreen({super.key, required this.toneCheck, required this.syntheticCheck, required this.recording });

  @override
  State<AnalyzeRecordingScreen> createState() => _AnalyzeRecordingScreenState();
}

class _AnalyzeRecordingScreenState extends State<AnalyzeRecordingScreen> {
  double _progress = 0.0;
  int _currentStep = 1; // Must be > 0 for FlutterHorizontalStepper
  String _currentStepText = 'Transcribing audio';
  bool _isComplete = false;
  Timer? _progressTimer;
  final OpenAIVoiceAnalysisService _analysisService = OpenAIVoiceAnalysisService();
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startAnalysis();
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  Future<void> _startAnalysis() async {
    if (widget.recording.filePath.isEmpty) {
      setState(() {
        _errorMessage = 'No audio file found for analysis';
      });
      return;
    }

    setState(() {
      _progress = 0.0;
      _currentStep = 1;
      _currentStepText = 'Transcribing audio';
      _isComplete = false;
      _errorMessage = null;
    });

    // Start progress simulation
    _progressTimer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      if (mounted && !_isComplete) {
        setState(() {
          // Simulate progress (will be updated by actual analysis)
          if (_progress < 0.90) {
            _progress += 0.01;
          }
          
          // Update step based on progress
          if (_progress < 0.33) {
            _currentStep = 1;
            _currentStepText = 'Transcribing audio';
          } else if (_progress < 0.66) {
            _currentStep = 2;
            _currentStepText = 'Analyzing emotions';
          } else {
            _currentStep = 3;
            _currentStepText = 'Generating mood';
          }
        });
      }
    });

    try {
      // Get the actual file path (download from Firebase Storage if it's a URL)
      String audioFilePath = widget.recording.filePath;
      File? tempFile;
      
      // If filePath is a URL (Firebase Storage), download it first
      if (audioFilePath.startsWith('http://') || audioFilePath.startsWith('https://')) {
        setState(() {
          _currentStepText = 'Downloading audio file';
        });
        
        // Download file to temporary location
        final tempDir = await getTemporaryDirectory();
        final fileName = path.basename(audioFilePath).split('?').first; // Remove query params
        tempFile = File(path.join(tempDir.path, fileName));
        
        final response = await http.get(Uri.parse(audioFilePath));
        if (response.statusCode == 200) {
          await tempFile.writeAsBytes(response.bodyBytes);
          audioFilePath = tempFile.path;
        } else {
          throw Exception(
              'Failed to download audio file from Firebase Storage');
        } }


      // Get API key from SharedPreferences (set by admin)
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('openai_api_key');
      if (apiKey == null || apiKey.isEmpty) {
        throw Exception('OpenAI API key not configured. Please contact admin.');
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
      try {
        await _saveAnalysisToFirestore(result);
      } catch (e) {
        debugPrint('Error saving analysis to Firestore: $e');
        // Continue even if Firestore save fails
      }
      
      _progressTimer?.cancel();
      
      setState(() {
        _progress = 1.0;
        _isComplete = true;
        _currentStep = 3;
        _currentStepText = 'Analysis complete';
      });

      // Navigate to results screen with analysis data
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => CallSummaryScreen(
                recording: widget.recording,
                analysisResult: result,
              ),
            ),
          );
        }
      });
    } catch (e) {
      _progressTimer?.cancel();
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isComplete = false;
      });
      
      // Show error dialog
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text('Analysis Error'),
            content: Text(_errorMessage ?? 'Unknown error occurred'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                child: const Text('OK'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _startAnalysis();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _saveAnalysisToFirestore(VoiceAnalysisResult result) async {
    try {
      final user = _authService.currentUser;
      if (user == null) return;

      final userDocRef = _firestore.collection('audiofiles').doc(user.uid);
      
      // Get existing files
      final userDoc = await userDocRef.get();
      if (!userDoc.exists) return;

      final data = userDoc.data()!;
      final files = List<Map<String, dynamic>>.from(data['files'] ?? []);

      // Find the file entry and update it with analysis
      // Check both downloadUrl (new) and filePath (legacy) for compatibility
      final fileIndex = files.indexWhere(
        (f) => f['downloadUrl'] == widget.recording.filePath || 
               f['filePath'] == widget.recording.filePath,
      );

      if (fileIndex != -1) {
        // Update the file entry with analysis data
        files[fileIndex]['analysis'] = result.toJson();
        files[fileIndex]['analyzedAt'] = DateTime.now().toIso8601String();
        files[fileIndex]['hasAnalysis'] = true;

        // Update Firestore document
        await userDocRef.update({
          'files': files,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error saving analysis to Firestore: $e');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top,
          left: 15,
          right: 15,
          bottom: 15,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            SizedBox(height: 10),
            Center(
              child: Text(
                'Recording Details',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF444444),
                  fontSize: 16,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 30),
            Center(
              child: CircularPercentIndicator(
                radius: 80.0,
                lineWidth: 13.0,
                animation: false,
                percent: _progress,
                backgroundColor: Color(0xffE9E9E9),
                center: Text(
                  "${(_progress * 100).toStringAsFixed(1)}%",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20.0,
                  ),
                ),
                circularStrokeCap: CircularStrokeCap.round,
                progressColor: Color(0xff007AFF),
              ),
            ),
            SizedBox(height: 60),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: ShapeDecoration(
                color: const Color(0xFFF5F5F5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: FlutterHorizontalStepper(
                steps: const [
                  "Transcribing audio",
                  "Analyzing emotions",
                  "Generating mood",
                ],
                radius: 45,
                inActiveStepColor: Color(0xffC6C6C6),
                currentStepColor: Color(0xff007AFF),
                completeStepColor: Color(0xff007AFF),
                titleStyle: TextStyle(
                  color: const Color(0xFF6F6F6F),
                  fontSize: 10,
                  fontFamily: 'Lato',
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.50,
                ),
                currentStep: _currentStep,
                child: [
                  Text("1"),
                  Container(
                    height: 4,
                    width: 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xff007AFF),
                    ),
                  ),
                  Text(""),
                ],
              ),
            ),
            SizedBox(height: 28),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 15,
              children: [
                Text(
                  '${(_progress * 100).toStringAsFixed(0)}%',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF262626),
                    fontSize: 16,
                    fontFamily: 'Lato',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _isComplete ? 'Analysis complete' : 'Analysis in progress',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF6F6F6F),
                    fontSize: 12,
                    fontFamily: 'Lato',
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.73,
                  ),
                ),
              ],
            ),
            SizedBox(height: 10),
            LinearPercentIndicator(
              width: MediaQuery.sizeOf(context).width * 0.9,
              animation: false,
              lineHeight: 12.0,
              animationDuration: 0,
              percent: _progress,
              backgroundColor: Color(0xffE0E0E0),
              barRadius: Radius.circular(33),
              linearStrokeCap: LinearStrokeCap.roundAll,
              progressColor: Color(0xff007AFF),
            ),
            SizedBox(height: 10),
            Center(
              child: Text(
                _errorMessage != null
                    ? 'Error: $_errorMessage'
                    : _isComplete 
                        ? 'Analysis complete! Loading results...'
                        : '$_currentStepText\nUsing OpenAI AI analysis',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _errorMessage != null 
                      ? Colors.red 
                      : const Color(0xFF6F6F6F),
                  fontSize: 12,
                  fontFamily: 'Lato',
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.73,
                ),
              ),
            ),
            Spacer(),
            GestureDetector(
              onTap: _isComplete
                  ? () {
                      Navigator.pop(context);
                    }
                  : () {
                      // Cancel analysis if in progress
                      _progressTimer?.cancel();
                      Navigator.pop(context);
                    },
              child: Center(
                child: CircleAvatar(
                  backgroundColor: Color(0xff007AFF),
                  radius: 25,
                  child: Icon(
                    _isComplete ? Icons.check : Icons.close,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            SizedBox(height: 34),
          ],
        ),
      ),
    );
  }
}
