import 'package:flutter/material.dart';
import 'package:horizontal_stepper_flutter/horizontal_stepper_flutter.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/screens/mood_screen/mood_timeline.dart';
import 'package:voxofide/screens/mood_screen/relibility_insight.dart';
import 'package:voxofide/services/openai_voice_analysis_service.dart';
import 'package:intl/intl.dart';
import '../../widgets/round_button.dart';

class CallSummaryScreen extends StatefulWidget {
  final MusicModel recording;
  final VoiceAnalysisResult analysisResult;
  
  const CallSummaryScreen({super.key, required this.recording, required this.analysisResult});

  @override
  State<CallSummaryScreen> createState() => _CallSummaryScreenState();
}

class _CallSummaryScreenState extends State<CallSummaryScreen> {
  bool _isOn = false;
  bool _isOnOne = false;
  VoiceAnalysisResult? _analysisResult;
  // ignore: unused_field
  List<double> _moodTimeline = [10.0, 7.0, 6.0, 6.0, 7.0, 9.0];
  int _reliabilityLevel = 2;
  
  final List<ModeModel> modeData = [
    ModeModel(
      title: "Happy",
      image: "assets/1.png",
      containerColor: Color(0xffFFEBB9),
    ),
    ModeModel(
      title: "Excited",
      image: "assets/2.png",
      containerColor: Color(0xffEBDBF8),
    ),
    ModeModel(
      title: "Sad",
      image: "assets/3.png",
      containerColor: Color(0xffE9EAFF),
    ),
    ModeModel(
      title: "Angry",
      image: "assets/4.png",
      containerColor: Color(0xffFFE7E3),
    ),
    ModeModel(
      title: "Calm",
      image: "assets/5.png",
      containerColor: Color(0xffC8FDF7),
    ),
    ModeModel(
      title: "Surprised",
      image: "assets/6.png",
      containerColor: Color(0xffF1E9FF),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadAnalysisData();
  }

  Future<void> _loadAnalysisData() async {
    _analysisResult = widget.analysisResult;
    
    if (_analysisResult != null) {
      setState(() {
          // Format duration
        // Set mood timeline
        if (_analysisResult!.moodTimeline.isNotEmpty) {
          _moodTimeline = _analysisResult!.moodTimeline;
        }
        
        // Set reliability level
        _reliabilityLevel = _analysisResult!.reliability.levelIndex;
      });
    }
  }

  double _getEmotionScore(String emotion) {
    if (_analysisResult == null) return 0.1;
    return _analysisResult!.emotions[emotion] ?? 0.1;
  }

  String _formatDate(String dateString) {
    if (dateString.isEmpty) {
      return '(Date not available)';
    }
    
    try {
      final dateTime = DateTime.parse(dateString);
      final formatter = DateFormat('MMM dd, yyyy', 'en_US');
      return formatter.format(dateTime);
    } catch (e) {
      return '(Invalid date)';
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
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            SizedBox(height: 10),
            Center(
              child: Text(
                'Call Summary',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF444444),
                  fontSize: 16,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 48),
            Container(
              padding: EdgeInsets.all(15),
              decoration: ShapeDecoration(
                color: const Color(0xFFF5F5F5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Center(child: Image.asset("assets/Group 1.png")),
                  SizedBox(height: 15),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    spacing: 15,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Opacity(
                            opacity: 0.66,
                            child: Text(
                              'Voice:',
                              style: TextStyle(
                                color: const Color(0xFF1F1F1F),
                                fontSize: 14,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          SizedBox(height: 8),

                          Opacity(
                            opacity: 0.66,
                            child: Text(
                              'Duration:',
                              style: TextStyle(
                                color: const Color(0xFF1F1F1F),
                                fontSize: 14,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          SizedBox(height: 8),

                          Opacity(
                            opacity: 0.66,
                            child: Text(
                              'Date:',
                              style: TextStyle(
                                color: const Color(0xFF1F1F1F),
                                fontSize: 14,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          SizedBox(height: 8),
                        ],
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Opacity(
                              opacity: 0.66,
                              child: Text(
                                widget.recording.title,
                                style: TextStyle(
                                  color: const Color(0xFF1F1F1F),
                                  fontSize: 14,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            SizedBox(height: 8),

                            Opacity(
                              opacity: 0.66,
                              child: Text(
                                widget.recording.duration.toString(),
                                style: TextStyle(
                                  color: const Color(0xFF1F1F1F),
                                  fontSize: 14,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            SizedBox(height: 8),

                            Opacity(
                              opacity: 0.66,
                              child: Text(
                                _formatDate(widget.recording.date),
                                style: TextStyle(
                                  color: const Color(0xFF1F1F1F),
                                  fontSize: 14,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: ShapeDecoration(
                color: const Color(0xFFF5F5F5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Expanded(
                    child: Opacity(
                      opacity: 0.66,
                      child: Text(
                        'Include my voice in analysis',
                        style: TextStyle(
                          color: const Color(0xFF1F1F1F),
                          fontSize: 14,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  CustomOnOffSwitch(
                    value: _isOn,
                    onChanged: (val) {
                      setState(() {
                        _isOn = val;
                      });
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: ShapeDecoration(
                color: const Color(0xFFF5F5F5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Expanded(
                    child: Opacity(
                      opacity: 0.66,
                      child: Text(
                        'Check for deepfake',
                        style: TextStyle(
                          color: const Color(0xFF1F1F1F),
                          fontSize: 14,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  CustomOnOffSwitch(
                    value: _isOnOne,
                    onChanged: (val) {
                      setState(() {
                        _isOnOne = val;
                      });
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            Center(
              child: Text(
                'Mood Detected',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF444444),
                  fontSize: 14,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 22),
              decoration: ShapeDecoration(
                color: const Color(0xFFF6F6F6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: GridView.builder(
                padding: EdgeInsets.zero,
                physics: NeverScrollableScrollPhysics(),
                itemCount: modeData.length,
                shrinkWrap: true,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemBuilder: (BuildContext context, int index) {
                  final emotionScore = _getEmotionScore(modeData[index].title);
                  final opacity = emotionScore > 0.3 ? 1.0 : 0.3;
                  
                  return Opacity(
                    opacity: opacity,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 20,
                      ),
                      decoration: ShapeDecoration(
                        color: modeData[index].containerColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        spacing: 2,
                        children: [
                          Image(image: AssetImage(modeData[index].image)),
                          Text(
                            modeData[index].title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 12,
                              fontFamily: 'Manrope',
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.24,
                            ),
                          ),
                          if (_analysisResult != null && emotionScore > 0.1)
                            Text(
                              '${(emotionScore * 100).toStringAsFixed(0)}%',
                              style: TextStyle(
                                color: Colors.black54,
                                fontSize: 10,
                                fontFamily: 'Manrope',
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            SizedBox(height: 16),
            Center(
              child: Text(
                'Reliability Score',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF444444),
                  fontSize: 14,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: ShapeDecoration(
                color: const Color(0xFFF5F5F5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: FlutterHorizontalStepper(
                steps: const ["Low", "Medium", "High"],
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
                currentStep: _reliabilityLevel,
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
            SizedBox(height: 30),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.start,
              spacing: 10,
              children: [
                Expanded(
                  child: RoundButton(
                    title: "View Mood Timeline",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MoodTimelineScreen(
                            analysisResult: _analysisResult!,
                            recording: widget.recording,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: (){
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RelibilityInsightScreen(
                            analysisResult: _analysisResult,
                            recording: widget.recording,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      height: 40,
                      decoration: ShapeDecoration(
                        shape: RoundedRectangleBorder(
                          side: BorderSide(
                            width: 0.50,
                            color: const Color(0xFF007AFF),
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
                          Text(
                            'View Reliability Insights',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: const Color(0xFF444444),
                              fontSize: 12,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

class CustomOnOffSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const CustomOnOffSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 60,
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: value ? const Color(0xffA8CBBC) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            width: value ? 0.78 : 0,

            color: value ? const Color(0xFFA5CDBC) : Color(0xFFA4ABB3),
          ),
        ),
        child: Stack(
          children: [
            // ON / OFF text
            Center(
              child: Text(
                value ? 'ON' : 'OFF',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: value
                      ? const Color(0xFF343434) // ON text color
                      : const Color(0xffA5ABB3), // OFF text color
                ),
              ),
            ),
            // Knob
            AnimatedAlign(
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: value
                      ? Colors.white
                      : const Color(0xFFA5ABB3), // grey knob when OFF
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: value ? 1 : 0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ModeModel {
  final String title;
  final String image;
  final Color containerColor;

  ModeModel({
    required this.title,
    required this.image,
    required this.containerColor,
  });
}
