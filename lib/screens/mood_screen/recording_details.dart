import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/screens/mood_screen/relibility_insight.dart';
import 'package:voxofide/screens/voice_screen/export_audio.dart';
import 'package:voxofide/screens/voice_screen/voice_authenticity_check.dart';
import 'package:voxofide/services/auth_service.dart';
import 'package:voxofide/services/openai_voice_analysis_service.dart';
import '../../widgets/round_button.dart';

class RecordingDetails extends StatefulWidget {
  final MusicModel recording;
  final VoiceAnalysisResult analysisResult;

  const RecordingDetails({
    super.key,
    required this.recording,
    required this.analysisResult,
  });

  @override
  State<RecordingDetails> createState() => _RecordingDetailsState();
}

class _RecordingDetailsState extends State<RecordingDetails> {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  bool _isDeleting = false;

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

  String _formatDuration(String duration) {
    // Duration is already in MM:SS format from Firebase
    return duration.isEmpty ? '0:00 min' : '$duration min';
  }

  Future<void> _deleteRecording() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Recording'),
          content: const Text(
            'Are you sure you want to delete this recording? This action cannot be undone and the file will be permanently deleted.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      final user = _authService.currentUser;
      if (user == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('User not authenticated'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final userDocRef = _firestore.collection('audiofiles').doc(user.uid);
      final userDoc = await userDocRef.get();

      if (!userDoc.exists || userDoc.data() == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Recording not found'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final data = userDoc.data()!;
      final files = List<Map<String, dynamic>>.from(data['files'] ?? []);

      // Find the file to delete
      final fileIndex = files.indexWhere(
        (f) => f['downloadUrl'] == widget.recording.filePath || 
               f['filePath'] == widget.recording.filePath,
      );

      if (fileIndex == -1) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Recording not found in database'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Delete from Firebase Storage if storagePath exists
      final fileData = files[fileIndex];
      final storagePath = fileData['storagePath'] as String?;
      if (storagePath != null && storagePath.isNotEmpty) {
        try {
          final storageRef = _storage.ref(storagePath);
          await storageRef.delete();
        } catch (e) {
          debugPrint('Error deleting file from Storage: $e');
          // Continue with Firestore deletion even if Storage deletion fails
        }
      }

      // Remove from Firestore
      files.removeAt(fileIndex);

      await userDocRef.set({
        'files': files,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Delete associated notes if they exist
      try {
        final notesDocRef = _firestore.collection('notes').doc(user.uid);
        final notesDoc = await notesDocRef.get();
        
        if (notesDoc.exists && notesDoc.data() != null) {
          final notesData = notesDoc.data()!;
          final notes = List<Map<String, dynamic>>.from(notesData['notes'] ?? []);
          notes.removeWhere((note) => note['filePath'] == widget.recording.filePath);
          
          await notesDocRef.set({
            'notes': notes,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      } catch (e) {
        debugPrint('Error deleting associated notes: $e');
        // Continue even if notes deletion fails
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Recording deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); // Navigate back after deletion
      }
    } catch (e) {
      debugPrint('Error deleting recording: $e');
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting recording: $e'),
            backgroundColor: Colors.red,
          ),
        );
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
        leading: GestureDetector(
          onTap: () {
            Navigator.pop(context);
          },
          child: Icon(Icons.arrow_back, color: Colors.black),
        ),
        title: Text(
          'Recordings Details',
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
              color: const Color(0xFFF6FAFF),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: const Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.start,
              spacing: 10,
              children: [
                CircleAvatar(
                  backgroundColor: Color(0xff3392FA),
                  child: Image.asset("assets/Group 1.png", color: Colors.white),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Text(
                      widget.recording.title,
                      style: TextStyle(
                        color: const Color(0xFF444444),
                        fontSize: 14,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        height: 1.64,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Duration: ',
                            style: TextStyle(
                              color: const Color(0xFF4B5563),
                              fontSize: 13,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          TextSpan(
                            text: ' ${_formatDuration(widget.recording.duration)}',
                            style: TextStyle(
                              color: const Color(0xFF374151),
                              fontSize: 13,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Analyzed: ${_formatDate(widget.recording.date)}',
                      style: TextStyle(
                        color: const Color(0xFF6B7280),
                        fontSize: 13,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.start,
            spacing: 10,
            children: [
              Expanded(
                child: Container(
                  padding: EdgeInsets.all(10),
                  decoration: ShapeDecoration(
                    color: const Color(0xFFEFF6FF),
                    shape: RoundedRectangleBorder(
                      side: BorderSide(color: const Color(0xFFE5E7EB)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Mood',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFF6B7280),
                          fontSize: 12,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.30,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        widget.analysisResult.primaryEmotion,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFF444444),
                          fontSize: 16,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Container(
                  padding: EdgeInsets.all(10),
                  decoration: ShapeDecoration(
                    color: const Color(0xFFFEFCE8),
                    shape: RoundedRectangleBorder(
                      side: BorderSide(color: const Color(0xFFE5E7EB)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Reliability',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFF6B7280),
                          fontSize: 12,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.30,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        widget.analysisResult.reliability.level,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFF444444),
                          fontSize: 16,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          // Display key insights from analysis
          if (widget.analysisResult.analysis['key_insights'] != null)
            ...((widget.analysisResult.analysis['key_insights'] as List<dynamic>? ?? [])
                .take(3)
                .map((insight) {
                  final insightText = insight is String ? insight : insight.toString();
                  // Extract title from insight (first part before period or comma)
                  final titleMatch = RegExp(r'^[^.,]+').firstMatch(insightText);
                  final title = titleMatch?.group(0)?.trim() ?? 'Key Insight';
                  
                  return Container(
                    margin: EdgeInsets.only(bottom: 16),
                    padding: EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                    decoration: BoxDecoration(
                      color: Color(0xffF3F4F6),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(width: 1.04, color: const Color(0xFFF3F4F6)),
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
                            color: const Color(0xFF3B82F6),
                            shape: RoundedRectangleBorder(
                              side: BorderSide(color: const Color(0xFFE5E7EB)),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.start,
                            spacing: 4,
                            children: [
                              Text(
                                title.length > 30 ? '${title.substring(0, 30)}...' : title,
                                style: TextStyle(
                                  color: const Color(0xFF444444),
                                  fontSize: 14,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                insightText,
                                style: TextStyle(
                                  color: const Color(0xFF4B5563),
                                  fontSize: 13.58,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                })
                .toList()),
          SizedBox(height: 70),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => VoiceAuthenticityCheckScreen(
                    recording: widget.recording,
                    analysisResult: widget.analysisResult,
                  ),
                ),
              );
            },
            child: Container(
              width: double.infinity,
              height: 40,
              decoration: ShapeDecoration(
                shape: RoundedRectangleBorder(
                  side: BorderSide(width: 0.50, color: const Color(0xFF3291FA)),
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
                    'Analyzed Summary',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF3291FA),
                      fontSize: 16,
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
            title: "View Reliability Insights",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => RelibilityInsightScreen(
                    analysisResult: widget.analysisResult,
                    recording: widget.recording,
                  ),
                ),
              );
            },
          ),

          SizedBox(height: 32),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ExportAudio(
                    recording: widget.recording,
                    analysisResult: widget.analysisResult,
                  ),
                ),
              );
            },
            child: Text(
              'Export Summary PDF',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF3291FA),
                fontSize: 14,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(height: 32),
          GestureDetector(
            onTap: _isDeleting ? null : _deleteRecording,
            child: _isDeleting
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            const Color(0xFFEF4444),
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Deleting...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: const Color(0xFFEF4444),
                          fontSize: 14,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  )
                : Text(
                    'Delete Recording',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFFEF4444),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
          ),
          SizedBox(height: 32),
          
        ],
      ),
    );
  }
}
