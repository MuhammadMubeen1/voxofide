import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:voxofide/services/auth_service.dart';
import 'package:voxofide/widgets/reusable_textformfield.dart';
import '../../widgets/round_button.dart';

class EditSetting extends StatefulWidget {
  const EditSetting({super.key});

  @override
  State<EditSetting> createState() => _EditSettingState();
}

class _EditSettingState extends State<EditSetting> {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _usernameController = TextEditingController();
  
  String? _profileImageUrl;
  File? _selectedImageFile;
  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final user = _authService.currentUser;
      if (user == null) {
        if (mounted) {
          Navigator.pop(context);
        }
        return;
      }

      // Load data from Firestore
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      
      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data()!;
        _nameController.text = data['name'] as String? ?? user.displayName ?? '';
        _phoneController.text = data['phoneNumber'] as String? ?? '';
        _usernameController.text = data['username'] as String? ?? '';
        _profileImageUrl = data['photoURL'] as String? ?? user.photoURL;
      } else {
        // Fallback to Firebase Auth data
        _nameController.text = user.displayName ?? '';
        _profileImageUrl = user.photoURL;
      }

      _emailController.text = user.email ?? '';

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading user data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _pickProfileImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedImageFile = File(result.files.single.path!);
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final user = _authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      String? photoURL = _profileImageUrl;

      // Upload new profile image if selected
      if (_selectedImageFile != null) {
        try {
          // Delete old profile image if it exists
          if (_profileImageUrl != null && _profileImageUrl!.contains('firebasestorage')) {
            try {
              final oldRef = _storage.refFromURL(_profileImageUrl!);
              await oldRef.delete();
            } catch (e) {
              debugPrint('Error deleting old profile image: $e');
              // Continue even if deletion fails
            }
          }

          // Upload new image
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final storageRef = _storage.ref().child('profile_images/${user.uid}/profile_$timestamp.jpg');
          final uploadTask = storageRef.putFile(_selectedImageFile!);
          final snapshot = await uploadTask;
          photoURL = await snapshot.ref.getDownloadURL();
        } catch (e) {
          debugPrint('Error uploading profile image: $e');
          throw Exception('Failed to upload profile image: $e');
        }
      }

      // Update Firebase Auth profile
      await user.updateDisplayName(_nameController.text.trim());
      if (photoURL != null) {
        await user.updatePhotoURL(photoURL);
      }
      await user.reload();

      // Update Firestore
      await _firestore.collection('users').doc(user.uid).set({
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phoneNumber': _phoneController.text.trim(),
        'username': _usernameController.text.trim(),
        'photoURL': photoURL,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('Error saving profile: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving profile: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: Colors.red,
          ),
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

  Widget _buildProfileAvatar() {
    if (_selectedImageFile != null) {
      return CircleAvatar(
        radius: 50,
        backgroundColor: Colors.transparent,
        backgroundImage: FileImage(_selectedImageFile!),
      );
    } else if (_profileImageUrl != null && _profileImageUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 50,
        backgroundColor: Colors.transparent,
        backgroundImage: NetworkImage(_profileImageUrl!),
      );
    } else {
      return CircleAvatar(
        radius: 50,
        backgroundColor: const Color(0xffDBEAFE),
        child: const Icon(
          Icons.person,
          size: 50,
          color: Color(0xFF3B82F6),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: Colors.white,
          elevation: 0,
          leading: GestureDetector(
            onTap: () {
              Navigator.pop(context);
            },
            child: const Icon(Icons.arrow_back, color: Colors.black),
          ),
          title: const Text(
            'Edit Profile',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF444444),
              fontSize: 16,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: GestureDetector(
          onTap: () {
            Navigator.pop(context);
          },
          child: const Icon(Icons.arrow_back, color: Colors.black),
        ),
        actions: [
          GestureDetector(
            onTap: _isSaving ? null : _saveChanges,
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF3B82F6)),
                      ),
                    )
                  : const Text(
                      'Save',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF3B82F6),
                        fontSize: 16,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
            ),
          ),
        ],
        title: const Text(
          'Edit Profile',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF444444),
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(left: 15, right: 15, bottom: 15),
        children: [
          const SizedBox(height: 10),
          GestureDetector(
            onTap: _pickProfileImage,
            child: Stack(
              children: [
                Center(
                  child: _buildProfileAvatar(),
                ),
                Positioned(
                  bottom: 0,
                  right: MediaQuery.of(context).size.width / 2 - 70,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Color(0xFF3B82F6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Full Name',
            style: TextStyle(
              color: Color(0xFF4B5563),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          ReusableTextForm(
            controller: _nameController,
            filledColor: Colors.transparent,
            borderColor: const Color(0xffD1D5DB),
            hintText: "Enter Full Name",
          ),
          const SizedBox(height: 23),
          const Text(
            'Email Address',
            style: TextStyle(
              color: Color(0xFF4B5563),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          ReusableTextForm(
            controller: _emailController,
            filledColor: Colors.transparent,
            borderColor: const Color(0xffD1D5DB),
            hintText: "Enter Email",
            enabled: false, // Email is read-only for security
          ),
          const SizedBox(height: 23),
          const Text(
            'Phone Number (Optional)',
            style: TextStyle(
              color: Color(0xFF4B5563),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          ReusableTextForm(
            controller: _phoneController,
            filledColor: Colors.transparent,
            borderColor: const Color(0xffD1D5DB),
            hintText: "Enter Phone Number",
          ),
          const SizedBox(height: 23),
          const Text(
            'Username (Optional)',
            style: TextStyle(
              color: Color(0xFF4B5563),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          ReusableTextForm(
            controller: _usernameController,
            filledColor: Colors.transparent,
            borderColor: const Color(0xffD1D5DB),
            hintText: "Enter Username",
          ),
          const SizedBox(height: 30),
          RoundButton(
            title: _isSaving ? "Saving..." : "Save Changes",
            onTap: _isSaving ? () {} : _saveChanges,
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              Navigator.pop(context);
            },
            child: const Text(
              'Cancel',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF4B5563),
                fontSize: 16,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
