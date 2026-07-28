import 'dart:async';
import 'package:flutter/material.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/services/notes_storage_service.dart';
import 'package:voxofide/screens/voice_screen/add_notes.dart';
import 'package:intl/intl.dart';

class SavedNotes extends StatefulWidget {
  final MusicModel recording;
  
  const SavedNotes({
    super.key,
    required this.recording,
  });

  @override
  State<SavedNotes> createState() => _SavedNotesState();
}

class _SavedNotesState extends State<SavedNotes> {
  final NotesStorageService _notesService = NotesStorageService();
  StreamSubscription<List<RecordingNote>>? _notesSubscription;
  List<RecordingNote> _notes = [];
  
  @override
  void initState() {
    super.initState();
    _setupNotesStream();
  }

  void _setupNotesStream() {
    _notesSubscription = _notesService
        .getNotesForFileStream(widget.recording.filePath)
        .listen((notes) {
      if (mounted) {
        setState(() {
          _notes = notes;
        });
      }
    }, onError: (error) {
      debugPrint('Error loading notes stream: $error');
    });
  }

  @override
  void dispose() {
    _notesSubscription?.cancel();
    super.dispose();
  }
  
  String _formatDate(DateTime date) {
    return DateFormat('MMM d, yyyy').format(date);
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddNotes(
                recording: widget.recording,
              ),
            ),
          );
          // Notes will automatically update via stream
        },
        elevation: 0,
        splashColor: Colors.transparent,
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        shape: CircleBorder(),
        backgroundColor: Color(0xff007AFF),
        child: Icon(Icons.add, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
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
          'Notes',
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
              padding: EdgeInsets.only(left: 15, right: 15, bottom: 100),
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
                SizedBox(height: 16),
                if (_notes.isEmpty)
                  Container(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.note_outlined,
                            size: 64,
                            color: Color(0xFF9CA3AF),
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No notes yet',
                            style: TextStyle(
                              color: const Color(0xFF9CA3AF),
                              fontSize: 16,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Tap the + button to add your first note',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: const Color(0xFF9CA3AF),
                              fontSize: 14,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ..._notes.map((note) => Container(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                    margin: EdgeInsets.only(bottom: 16),
                    decoration: ShapeDecoration(
                      color: const Color(0xFFF5F5F5),
                      shape: RoundedRectangleBorder(
                        side: BorderSide(color: const Color(0xFFE5E7EB)),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                note.title,
                                style: TextStyle(
                                  color: const Color(0xFF444444),
                                  fontSize: 14,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              _formatDate(note.dateCreated),
                              style: TextStyle(
                                color: const Color(0xFF9CA3AF),
                                fontSize: 14,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 15),
                        ...note.content.split('\n').map((line) => Padding(
                          padding: EdgeInsets.only(bottom: 7),
                          child: Text(
                            line.isEmpty ? ' ' : line,
                            style: TextStyle(
                              color: const Color(0xFF374151),
                              fontSize: 12,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        )),
                      ],
                    ),
                  )),
                SizedBox(height: 16),
              ],
            ),
    );
  }
}


