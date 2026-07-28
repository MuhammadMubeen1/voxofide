import 'package:flutter/material.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/screens/voice_screen/saved_notes.dart';
import 'package:voxofide/services/notes_storage_service.dart';

import '../../widgets/round_button.dart';

class AddNotes extends StatefulWidget {
  final MusicModel recording;
  final double? timestamp; // Current playback position when note is added
  
  const AddNotes({
    super.key,
    required this.recording,
    this.timestamp,
  });

  @override
  State<AddNotes> createState() => _AddNotesState();
}

class _AddNotesState extends State<AddNotes> {
  final TextEditingController _textController = TextEditingController();
  String? _selectedTag;
  final NotesStorageService _notesService = NotesStorageService();
  bool _isSaving = false;
  
  final List<TagData> _tags = [
    TagData(
      label: 'Stress spike',
      color: const Color(0xFFDC2626),
      bgColor: const Color(0xFFFEF2F2),
    ),
    TagData(
      label: 'Calm tone',
      color: const Color(0xFF16A34A),
      bgColor: const Color(0xFFF0FDF4),
    ),
    TagData(
      label: 'Needs follow-up',
      color: const Color(0xFFEA580C),
      bgColor: const Color(0xFFFFF7ED),
    ),
    TagData(
      label: 'Hesitation point',
      color: const Color(0xFFCA8A04),
      bgColor: const Color(0xFFFEFCE8),
    ),
    TagData(
      label: 'Confident tone',
      color: const Color(0xFF2563EB),
      bgColor: const Color(0xFFEFF6FF),
    ),
  ];
  
  @override
  void initState() {
    super.initState();
  }
  
  Future<void> _saveNote() async {
    if (_textController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter some text for your note')),
      );
      return;
    }
    
    setState(() {
      _isSaving = true;
    });
    
    try {
      final title = NotesStorageService.generateTitle(
        _textController.text,
        _selectedTag,
        widget.timestamp,
      );
      
      await _notesService.saveNote(
        filePath: widget.recording.filePath,
        fileName: widget.recording.title,
        title: title,
        content: _textController.text.trim(),
        tag: _selectedTag,
        timestamp: widget.timestamp,
      );
      
      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate note was saved
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving note: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }
  
  Widget _buildTagWrap() {
    return Wrap(
      spacing: 10,
      runSpacing: 16,
      children: _tags.map((tag) => _TagButton(
        tag: tag,
        isSelected: _selectedTag == tag.label,
        onTap: () {
          setState(() {
            _selectedTag = _selectedTag == tag.label ? null : tag.label;
          });
        },
      )).toList(),
    );
  }
  
  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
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
          'Add Notes',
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
            child: Container(
              height: 59,
              margin: EdgeInsets.only(bottom: 15),
              padding: EdgeInsets.symmetric(horizontal: 15),
              decoration: ShapeDecoration(
                color: Color(0xFFDFE9FF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Image.asset("assets/Group 1.png"),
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
            ),
          ),
          SizedBox(height: 16),
          Container(
            padding: EdgeInsets.all(12),
            decoration: ShapeDecoration(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: const Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: TextField(
              controller: _textController,
              maxLines: 7,
              decoration: InputDecoration(
                hintText: "Write your thoughts here...",
                border: InputBorder.none,
                hintStyle: TextStyle(
                  color: const Color(0xFF9CA3AF),
                  fontSize: 14,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w400,
                ),
              ),
              style: TextStyle(
                color: const Color(0xFF1F1F1F),
                fontSize: 14,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          SizedBox(height: 22),
          _buildTagWrap(),
          SizedBox(height: 30),
          RoundButton(
            title: _isSaving ? "Saving..." : "Save Notes",
            onTap: _isSaving ? () {} : () => _saveNote(),
          ),
          SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
            },
            child: Text(
              'Cancel',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF6B7280),
                fontSize: 14,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(height: 16),
        ],
      ),
    );
  }
}

class TagData {
  final String label;
  final Color color;
  final Color bgColor;
  
  TagData({
    required this.label,
    required this.color,
    required this.bgColor,
  });
}

class _TagButton extends StatelessWidget {
  final TagData tag;
  final bool isSelected;
  final VoidCallback onTap;
  
  const _TagButton({
    required this.tag,
    required this.isSelected,
    required this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: ShapeDecoration(
          color: isSelected ? tag.bgColor.withOpacity(0.8) : tag.bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9999),
            side: BorderSide(
              color: isSelected ? tag.color : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          tag.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: tag.color,
            fontSize: 12,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
