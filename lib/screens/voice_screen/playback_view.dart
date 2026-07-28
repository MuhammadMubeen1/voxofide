import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/screens/voice_screen/saved_notes.dart';
import 'package:voxofide/services/openai_voice_analysis_service.dart';

class PlaybackView extends StatefulWidget {
  final VoiceAnalysisResult? analysisResult;
  final MusicModel recording;
  const PlaybackView({super.key, this.analysisResult, required this.recording});

  @override
  State<PlaybackView> createState() => _PlaybackViewState();
}

class _PlaybackViewState extends State<PlaybackView> {
  List<Mode> modeData = [];
  List<double> _moodTimeline = [];
  double _currentPosition = 0.0;
  double _totalDuration = 0.0;
  
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  String? _audioFilePath;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration>? _durationSubscription;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  
  @override
  void initState() {
    super.initState();
    _loadData();
    _initAudioPlayer();
  }
  
  Future<void> _initAudioPlayer() async {
    // Listen to position changes
    _positionSubscription = _audioPlayer.onPositionChanged.listen((position) {
      if (mounted) {
        setState(() {
          _currentPosition = position.inSeconds.toDouble();
        });
      }
    });
    
    // Listen to player state changes
    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
        });
      }
    });
    
    // Listen to duration changes
    _durationSubscription = _audioPlayer.onDurationChanged.listen((duration) {
      if (mounted) {
        setState(() {
          _totalDuration = duration.inSeconds.toDouble();
        });
      }
    });
  }
  
  Future<void> _loadAudioFile() async {
    String? filePath;
    filePath = widget.recording.filePath;
    
    
    if (filePath.isNotEmpty) {
      _audioFilePath = filePath;
      try {
        // Check if filePath is a URL (Firebase Storage)
        if (filePath.startsWith('http://') || filePath.startsWith('https://')) {
          // Use URL source for Firebase Storage URLs
          await _audioPlayer.setSource(UrlSource(filePath));
        } else {
          // Check if it's a local file
          final file = File(filePath);
          if (await file.exists()) {
            await _audioPlayer.setSource(DeviceFileSource(filePath));
          } else {
            debugPrint('Local file does not exist: $filePath');
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Audio file not found'),
                  duration: Duration(seconds: 3),
                ),
              );
            }
            return;
          }
        }
        setState(() {});
      } catch (e) {
        debugPrint('Error loading audio file: $e');
        final errorMessage = e.toString();
        if (mounted) {
          String userMessage;
          if (errorMessage.contains('MissingPluginException')) {
            userMessage = 'Audio player plugin not available. Please rebuild the app:\n\n1. Stop the app\n2. Run: flutter clean\n3. Run: flutter pub get\n4. Run: flutter run';
          } else {
            userMessage = 'Error loading audio: $e';
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(userMessage),
              duration: const Duration(seconds: 6),
            ),
          );
        }
      }
    }
  }
  
  Future<void> _loadData() async {
    
    
    // Load duration and mood data from analysis
    if (widget.analysisResult != null) {
      final result = widget.analysisResult!;
      _moodTimeline = result.moodTimeline;
      
      // Generate mode data from emotions
      final emotions = result.emotions;
      modeData = [
        if (emotions['Happy'] != null && emotions['Happy']! > 0.1)
          Mode(image: "assets/1.png", color: Color(0xff60A5FA), emotion: 'Happy', score: emotions['Happy']!),
        if (emotions['Excited'] != null && emotions['Excited']! > 0.1)
          Mode(image: "assets/2.png", color: Color(0xff2DD4BF), emotion: 'Excited', score: emotions['Excited']!),
        if (emotions['Calm'] != null && emotions['Calm']! > 0.1)
          Mode(image: "assets/5.png", color: Color(0xff10B981), emotion: 'Calm', score: emotions['Calm']!),
        if (emotions['Angry'] != null && emotions['Angry']! > 0.1)
          Mode(image: "assets/4.png", color: Color(0xffEF4444), emotion: 'Angry', score: emotions['Angry']!),
        if (emotions['Sad'] != null && emotions['Sad']! > 0.1)
          Mode(image: "assets/3.png", color: Color(0xffFB923C), emotion: 'Sad', score: emotions['Sad']!),
        if (emotions['Surprised'] != null && emotions['Surprised']! > 0.1)
          Mode(image: "assets/6.png", color: Color(0xffA855F7), emotion: 'Surprised', score: emotions['Surprised']!),
      ];
      
      // Sort by score descending
      modeData.sort((a, b) => b.score.compareTo(a.score));
      // Take top 4
      if (modeData.length > 4) {
        modeData = modeData.sublist(0, 4);
      }
    } else {
      // Default mode data if no analysis
      modeData = [
        Mode(image: "assets/1.png", color: Color(0xff60A5FA), emotion: 'Happy', score: 0.7),
        Mode(image: "assets/2.png", color: Color(0xff2DD4BF), emotion: 'Excited', score: 0.5),
        Mode(image: "assets/3.png", color: Color(0xffFB923C), emotion: 'Sad', score: 0.3),
        Mode(image: "assets/4.png", color: Color(0xffEF4444), emotion: 'Angry', score: 0.2),
      ];
    }
    
    // Load audio file
    await _loadAudioFile();
    
    setState(() {});
  }
  
  Future<void> _togglePlayPause() async {
    
    try {
      if (_audioFilePath == null || _audioFilePath!.isEmpty) {
        await _loadAudioFile();
        if (_audioFilePath == null || _audioFilePath!.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No audio file found')),
            );
          }
          return;
        }
      }
      
      if (_isPlaying) {
        await _audioPlayer.pause();
      } else {
        // Use resume if already started, otherwise play
        final state = _audioPlayer.state;
        if (state == PlayerState.paused) {
          await _audioPlayer.resume();
        } else {
          // Use URL or Device file source based on filePath
          if (_audioFilePath!.startsWith('http://') || _audioFilePath!.startsWith('https://')) {
            await _audioPlayer.play(UrlSource(_audioFilePath!));
          } else {
            await _audioPlayer.play(DeviceFileSource(_audioFilePath!));
          }
        }
      }
    } catch (e) {
      debugPrint('Error toggling play/pause: $e');
      if (mounted) {
        final errorMessage = e.toString();
        String userMessage;
        if (errorMessage.contains('MissingPluginException')) {
          userMessage = 'Audio player not initialized. Please restart the app after installing dependencies.\n\nRun: flutter clean && flutter pub get && flutter run';
        } else {
          userMessage = 'Error playing audio: $e';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(userMessage),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }
  
  Future<void> _seekBackward() async {
    try {
      final newPosition = (_currentPosition - 10).clamp(0.0, _totalDuration);
      await _audioPlayer.seek(Duration(seconds: newPosition.toInt()));
    } catch (e) {
      debugPrint('Error seeking backward: $e');
    }
  }
  
  Future<void> _seekForward() async {
    try {
      final newPosition = (_currentPosition + 10).clamp(0.0, _totalDuration);
      await _audioPlayer.seek(Duration(seconds: newPosition.toInt()));
    } catch (e) {
      debugPrint('Error seeking forward: $e');
    }
  }
  
  Future<void> _seekToPosition(double position) async {
    try {
      await _audioPlayer.seek(Duration(seconds: position.toInt()));
    } catch (e) {
      debugPrint('Error seeking to position: $e');
    }
  }
  
  @override
  void dispose() {
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
  
  List<Color> _getProgressBarColors() {
    if (_moodTimeline.isEmpty || widget.analysisResult == null) {
      return [
        const Color(0xFF3B82F6),
        const Color(0xFF06B6D4),
        const Color(0xFFF59E0B),
        const Color(0xFFEF4444),
      ];
    }
    
    // Generate colors based on mood timeline
    final colors = <Color>[];
    for (var mood in _moodTimeline) {
      if (mood <= 3.33) {
        colors.add(const Color(0xFFEF4444)); // Red for stressed
      } else if (mood <= 6.66) {
        colors.add(const Color(0xFFF59E0B)); // Orange for neutral
      } else {
        colors.add(const Color(0xFF10B981)); // Green for calm
      }
    }
    return colors;
  }
  
  String _formatTime(double seconds) {
    final minutes = (seconds / 60).floor();
    final secs = (seconds % 60).floor();
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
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
          'Playback view',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF444444),
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.only(left: 15, right: 15, bottom: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Image.asset("assets/Group 1.png", color: Color(0xff6B7280)),
                SizedBox(width: 10),
                Expanded(
                  child: Opacity(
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
                ),

                Opacity(
                  opacity: 0.66,
                  child: Text(
                    widget.recording.duration,
                    style: TextStyle(
                      color: const Color(0xFF666666),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 160),
            Center(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 25,
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: _seekBackward,
                    child: Image.asset("assets/Frame.png"),
                  ),
                  GestureDetector(
                    onTap: _togglePlayPause,
                    child: CircleAvatar(
                      radius: 25,
                      backgroundColor: Color(0xFF3B82F6),
                      child: Icon(
                              _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              color: Colors.white,
                            ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _seekForward,
                    child: Image.asset("assets/Frame (1).png"),
                  ),
                ],
              ),
            ),

            SizedBox(height: 48),
            LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  onTapDown: (details) {
                    if (_totalDuration > 0) {
                      final tapPosition = (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0);
                      final seekPosition = tapPosition * _totalDuration;
                      _seekToPosition(seekPosition);
                    }
                  },
                  child: Container(
                    height: 15,
                    decoration: ShapeDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(0.00, 0.50),
                        end: Alignment(1.00, 0.50),
                        colors: _getProgressBarColors(),
                        stops: _moodTimeline.isNotEmpty && widget.analysisResult != null
                            ? List.generate(
                                _moodTimeline.length,
                                (i) => i / (_moodTimeline.length - 1),
                              )
                            : [0.0, 0.33, 0.66, 1.0],
                      ),
                      shape: RoundedRectangleBorder(
                        side: BorderSide(color: const Color(0xFFE5E7EB)),
                        borderRadius: BorderRadius.circular(9999),
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Progress indicator
                        if (_totalDuration > 0)
                          FractionallySizedBox(
                            widthFactor: (_currentPosition / _totalDuration).clamp(0.0, 1.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.3),
                                borderRadius: BorderRadius.circular(9999),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatTime(_currentPosition),
                  style: TextStyle(
                    color: const Color(0xFF6B7280),
                    fontSize: 12,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                    height: 1.33,
                  ),
                ),
                Text(
                  _totalDuration > 0
                      ? _formatTime(_totalDuration)
                      : (widget.analysisResult != null
                          ? _formatTime(widget.analysisResult!.duration)
                          : '12:43'),
                  style: TextStyle(
                    color: const Color(0xFF6B7280),
                    fontSize: 12,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w400,
                    height: 1.33,
                  ),
                ),
              ],
            ),
            SizedBox(height: 56),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 15,
              children:List.generate(modeData.length, (index)=> Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 10,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: ShapeDecoration(
                      color: modeData[index].color,
                      shape: RoundedRectangleBorder(
                        side: BorderSide(color: const Color(0xFFE5E7EB)),
                        borderRadius: BorderRadius.circular(9999),
                      ),
                    ),
                  ),
                  Image.asset(modeData[index].image)


                ],
              ),)
            ),
            Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
               children: [
                 GestureDetector(
                   onTap: () {
                     Navigator.push(
                       context,
                       MaterialPageRoute(
                         builder: (context) => SavedNotes(
                           recording: widget.recording,
                         ),
                       ),
                     );
                   },
                   child: Column(
                     crossAxisAlignment: CrossAxisAlignment.center,
                     mainAxisAlignment: MainAxisAlignment.start,
                     children: [
                       Image.asset("assets/11.png"),
                       SizedBox(height: 8),
                       Text(
                         'Add Note',
                         textAlign: TextAlign.center,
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
                   onTap: (){
                   },
                   child: Column(
                     crossAxisAlignment: CrossAxisAlignment.center,
                     mainAxisAlignment: MainAxisAlignment.start,
                     children: [
                       Image.asset("assets/12.png"),
                       SizedBox(height: 8,),
                       Text(
                         'View Insights',
                         textAlign: TextAlign.center,
                         style: TextStyle(
                           color: const Color(0xFF4B5563),
                           fontSize: 12,
                           fontFamily: 'Inter',
                           fontWeight: FontWeight.w400,
                         ),
                       )


                     ],
                   ),
                 ),
                 Column(
                   crossAxisAlignment: CrossAxisAlignment.center,
                   mainAxisAlignment: MainAxisAlignment.start,
                   children: [
                     Image.asset("assets/13.png"),
                     SizedBox(height: 8,),
                     Text(
                       'Export Audio',
                       textAlign: TextAlign.center,
                       style: TextStyle(
                         color: const Color(0xFF4B5563),
                         fontSize: 12,
                         fontFamily: 'Inter',
                         fontWeight: FontWeight.w400,
                       ),
                     )


                   ],
                 ),
               ],
            ),
            SizedBox(height: 16),

          ],
        ),
      ),
    );
  }
}


class Mode{
  final String image;
  final Color color;
  final String emotion;
  final double score;
  Mode({required this.image, required this.color, required this.emotion, required this.score});
}