import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:voxofide/screens/auth_screen/analyze_recording.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/localization/app_localizations.dart';

import '../../widgets/round_button.dart';

class RecordingDetailsScreen extends StatefulWidget {
  final MusicModel recording;

  const RecordingDetailsScreen({super.key, required this.recording});

  @override
  State<RecordingDetailsScreen> createState() => _RecordingDetailsScreenState();
}

class _RecordingDetailsScreenState extends State<RecordingDetailsScreen> {
  bool _toneCheck = false;
  bool _syntheticCheck = false;

  @override
  void initState() {
    super.initState();
  }

  String _formatDate(String dateString) {
    if (dateString.isEmpty) {
      return AppLocalizations.of(context)?.dateNotAvailable ?? '(Date not available)';
    }
    
    try {
      final dateTime = DateTime.parse(dateString);
      final formatter = DateFormat('MMM dd, yyyy', 'en_US');
      return formatter.format(dateTime);
    } catch (e) {
      return AppLocalizations.of(context)?.invalidDate ?? '(Invalid date)';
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
                AppLocalizations.of(context)?.recordingDetails ?? 'Recording Details',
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
                              AppLocalizations.of(context)?.voice ?? 'Voice:',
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
                              AppLocalizations.of(context)?.durationLabel ?? 'Duration:',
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
                              AppLocalizations.of(context)?.dateLabel ?? 'Date:',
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
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(height: 8),

                            Opacity(
                              opacity: 0.66,
                              child: Text(
                                widget.recording.duration,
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
                        AppLocalizations.of(context)?.compareSpeakerTone ?? 'Compare the other speaker\'s tone to your own',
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
                    value: _toneCheck,
                    onChanged: (val) {
                      setState(() {
                        _toneCheck = val;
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
                        AppLocalizations.of(context)?.checkSyntheticVoice ?? 'Check if the voice may be synthetic',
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
                    value: _syntheticCheck,
                    onChanged: (val) {
                      setState(() {
                        _syntheticCheck = val;
                      });
                    },
                  ),
                ],
              ),
            ),

            Spacer(),
            RoundButton(
              title: AppLocalizations.of(context)?.analyzeRecording ?? "Analyze Recording",
              onTap: widget.recording.filePath.isEmpty
                  ? () {}
                  : () async {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AnalyzeRecordingScreen(toneCheck: _toneCheck, syntheticCheck: _syntheticCheck, recording: widget.recording),
                          ),
                        );
                    },
            ),
            SizedBox(height: 32),
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
              },
              child: Center(
                child: Text(
                  AppLocalizations.of(context)?.chooseAnotherFile ?? 'Choose another file',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF666666),
                    fontSize: 12,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            SizedBox(height: 32),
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
    Key? key,
    required this.value,
    required this.onChanged,
  }) : super(key: key);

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
