import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:voxofide/services/auth_service.dart';

class RecordingNote {
  final String id;
  final String filePath;
  final String fileName;
  final String title;
  final String content;
  final String? tag;
  final double? timestamp; // Time in seconds where note was added
  final DateTime dateCreated;
  
  RecordingNote({
    required this.id,
    required this.filePath,
    required this.fileName,
    required this.title,
    required this.content,
    this.tag,
    this.timestamp,
    required this.dateCreated,
  });
  
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'filePath': filePath,
      'fileName': fileName,
      'title': title,
      'content': content,
      'tag': tag,
      'timestamp': timestamp,
      'dateCreated': dateCreated.toIso8601String(),
    };
  }
  
  factory RecordingNote.fromJson(Map<String, dynamic> json) {
    return RecordingNote(
      id: json['id'] as String,
      filePath: json['filePath'] as String,
      fileName: json['fileName'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      tag: json['tag'] as String?,
      timestamp: json['timestamp'] != null ? (json['timestamp'] as num).toDouble() : null,
      dateCreated: DateTime.parse(json['dateCreated'] as String),
    );
  }
}

class NotesStorageService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  
  /// Save a note for a recording
  Future<void> saveNote({
    required String filePath,
    required String fileName,
    required String title,
    required String content,
    String? tag,
    double? timestamp,
  }) async {
    try {
      final user = _authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final userDocRef = _firestore.collection('notes').doc(user.uid);
      final userDoc = await userDocRef.get();
      List<Map<String, dynamic>> notes = [];

      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data()!;
        notes = List<Map<String, dynamic>>.from(data['notes'] ?? []);
      }

      final note = RecordingNote(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        filePath: filePath,
        fileName: fileName,
        title: title,
        content: content,
        tag: tag,
        timestamp: timestamp,
        dateCreated: DateTime.now(),
      );

      notes.add(note.toJson());

      await userDocRef.set({
        'notes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving note: $e');
      throw Exception('Error saving note: $e');
    }
  }
  
  /// Get all notes for a specific file
  Future<List<RecordingNote>> getNotesForFile(String filePath) async {
    try {
      final allNotes = await getAllNotes();
      return allNotes.where((note) => note.filePath == filePath).toList()
        ..sort((a, b) => b.dateCreated.compareTo(a.dateCreated)); // Most recent first
    } catch (e) {
      debugPrint('Error loading notes: $e');
      return [];
    }
  }
  
  /// Get all notes
  Future<List<RecordingNote>> getAllNotes() async {
    try {
      final user = _authService.currentUser;
      if (user == null) {
        return [];
      }

      final userDocRef = _firestore.collection('notes').doc(user.uid);
      final userDoc = await userDocRef.get();

      if (!userDoc.exists || userDoc.data() == null) {
        return [];
      }

      final data = userDoc.data()!;
      final notesList = data['notes'] as List<dynamic>? ?? [];

      return notesList.map((json) => RecordingNote.fromJson(json as Map<String, dynamic>)).toList();
    } catch (e) {
      debugPrint('Error loading notes: $e');
      return [];
    }
  }

  /// Stream of all notes for a specific file (real-time updates)
  Stream<List<RecordingNote>> getNotesForFileStream(String filePath) {
    try {
      final user = _authService.currentUser;
      if (user == null) {
        return Stream.value([]);
      }

      return _firestore.collection('notes').doc(user.uid).snapshots().map((snapshot) {
        if (!snapshot.exists || snapshot.data() == null) {
          return <RecordingNote>[];
        }

        final data = snapshot.data()!;
        final notesList = data['notes'] as List<dynamic>? ?? [];

        final allNotes = notesList
            .map((json) => RecordingNote.fromJson(json as Map<String, dynamic>))
            .toList();

        final fileNotes = allNotes.where((note) => note.filePath == filePath).toList()
          ..sort((a, b) => b.dateCreated.compareTo(a.dateCreated)); // Most recent first

        return fileNotes;
      });
    } catch (e) {
      debugPrint('Error loading notes stream: $e');
      return Stream.value([]);
    }
  }
  
  /// Delete a note by ID
  Future<void> deleteNote(String noteId) async {
    try {
      final user = _authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final userDocRef = _firestore.collection('notes').doc(user.uid);
      final userDoc = await userDocRef.get();
      List<Map<String, dynamic>> notes = [];

      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data()!;
        notes = List<Map<String, dynamic>>.from(data['notes'] ?? []);
      }

      notes.removeWhere((note) => note['id'] == noteId);

      await userDocRef.set({
        'notes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error deleting note: $e');
      throw Exception('Error deleting note: $e');
    }
  }
  
  /// Delete all notes for a specific file
  Future<void> deleteNotesForFile(String filePath) async {
    try {
      final user = _authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final userDocRef = _firestore.collection('notes').doc(user.uid);
      final userDoc = await userDocRef.get();
      List<Map<String, dynamic>> notes = [];

      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data()!;
        notes = List<Map<String, dynamic>>.from(data['notes'] ?? []);
      }

      notes.removeWhere((note) => note['filePath'] == filePath);

      await userDocRef.set({
        'notes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error deleting notes: $e');
      throw Exception('Error deleting notes: $e');
    }
  }
  
  /// Generate a title from content and tag
  static String generateTitle(String content, String? tag, double? timestamp) {
    if (tag != null && timestamp != null) {
      final minutes = (timestamp / 60).floor();
      final seconds = (timestamp % 60).floor();
      final timeStr = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
      
      // Map tag to title format
      switch (tag) {
        case 'Stress spike':
          return 'Stress spike noted at $timeStr';
        case 'Calm tone':
          return 'Calm tone at $timeStr';
        case 'Needs follow-up':
          return 'Needs follow-up at $timeStr';
        case 'Hesitation point':
          return 'Hesitation point at $timeStr';
        case 'Confident tone':
          return 'Confident tone at $timeStr';
        default:
          return 'Note at $timeStr';
      }
    } else if (tag != null) {
      return '$tag noted';
    } else if (timestamp != null) {
      final minutes = (timestamp / 60).floor();
      final seconds = (timestamp % 60).floor();
      final timeStr = '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
      return 'Note at $timeStr';
    } else {
      // Use first few words of content
      final words = content.trim().split(' ');
      if (words.length > 5) {
        return '${words.take(5).join(' ')}...';
      }
      return content.isNotEmpty ? content : 'New Note';
    }
  }
}

