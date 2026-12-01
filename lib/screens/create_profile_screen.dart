import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:country_picker/country_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/mochi_theme.dart';
import '../widgets/wavy_background.dart';
import 'main_home_screen.dart';

class CreateProfileScreen extends StatefulWidget {
  final String? initialName;
  final String? initialEmail;
  final String? initialPhotoUrl;

  const CreateProfileScreen({
    super.key,
    this.initialName,
    this.initialEmail,
    this.initialPhotoUrl,
  });

  @override
  State<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends State<CreateProfileScreen> {
  final TextEditingController _nameController = TextEditingController();

  String? _selectedImagePath;
  DateTime? _selectedDate;
  Country? _selectedCountry;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialName != null) {
      _nameController.text = widget.initialName!;
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImagePath = pickedFile.path;
      });
    }
  }

  Future<void> _pickDateOfBirth() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2002, 1, 1),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: MochiTheme.neonPurple,
              onPrimary: Colors.white,
              surface: Color(0xFF150D38),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _pickCountry() {
    showCountryPicker(
      context: context,
      showPhoneCode: false,
      countryListTheme: CountryListThemeData(
        backgroundColor: const Color(0xFF120B2E),
        textStyle: const TextStyle(color: Colors.white, fontSize: 16),
        searchTextStyle: const TextStyle(color: Colors.white),
        bottomSheetHeight: 550,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
        inputDecoration: InputDecoration(
          labelText: 'Search Country',
          hintText: 'Enter country name...',
          labelStyle: const TextStyle(color: MochiTheme.neonPurple),
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
          prefixIcon: const Icon(Icons.search, color: MochiTheme.neonPurple),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: MochiTheme.neonPurple),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: const BorderSide(color: MochiTheme.neonBlue, width: 2),
          ),
        ),
      ),
      onSelect: (Country country) {
        setState(() {
          _selectedCountry = country;
        });
      },
    );
  }

  Future<void> _submitAccount() async {
    if (_isSaving) return;

    if (_nameController.text.trim().isEmpty) {
      _showMessage("Please enter your full name.");
      return;
    }
    if (_selectedDate == null) {
      _showMessage("Please select your date of birth.");
      return;
    }
    if (_selectedCountry == null) {
      _showMessage("Please select your country.");
      return;
    }

    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      _showMessage("Session expired. Please sign in again.");
      return;
    }

    setState(() => _isSaving = true);

    final String fullName = _nameController.text.trim();
    final String formattedDob =
        "${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}";
    final String countryName = _selectedCountry!.name;

    try {
      await currentUser.updateDisplayName(fullName);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .set({
        'uid': currentUser.uid,
        'name': fullName,
        'email': currentUser.email ?? widget.initialEmail ?? '',
        'photoUrl': widget.initialPhotoUrl ?? currentUser.photoURL ?? '',
        'country': countryName,
        'dob': formattedDob,
        'coins': 0,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isGoogleSignedUp', true);
      await prefs.setString('saved_uid', currentUser.uid);
      await prefs.setString('saved_name', fullName);
      await prefs.setString('saved_country', countryName);
      await prefs.setString('saved_dob', formattedDob);
      if (_selectedImagePath != null) {
        await prefs.setString('saved_dp_path', _selectedImagePath!);
      }

      if (!mounted) return;
      setState(() => _isSaving = false);

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainHomeScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage("Profile save failed: $e");
    }
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: MochiTheme.neonPink,
      ),
    );
  }

  ImageProvider? _getProfileImageProvider() {
    if (_selectedImagePath != null) {
      return kIsWeb
          ? NetworkImage(_selectedImagePath!)
          : FileImage(File(_selectedImagePath!)) as ImageProvider;
    }
    if (widget.initialPhotoUrl != null) {
      return NetworkImage(widget.initialPhotoUrl!);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final profileImageProvider = _getProfileImageProvider();

    return Scaffold(
      body: WavyBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 15),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        "Complete Profile",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),

              const SizedBox(height: 25),

              // 1. Circle Profile Image
              GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF150D38),
                        border: Border.all(color: MochiTheme.goldTop, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: MochiTheme.neonPurple.withOpacity(0.6),
                            blurRadius: 20,
                            spreadRadius: 2,
                          ),
                        ],
                        image: profileImageProvider != null
                            ? DecorationImage(
                                image: profileImageProvider,
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: profileImageProvider == null
                          ? const Icon(
                              Icons.person_rounded,
                              size: 65,
                              color: Colors.white54,
                            )
                          : null,
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [MochiTheme.neonPurple, MochiTheme.neonBlue],
                        ),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),
              Text(
                "Tap to upload profile photo",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 13,
                ),
              ),

              const SizedBox(height: 30),

              // 2. Full Name
              _buildFieldLabel("Full Name"),
              const SizedBox(height: 8),
              Container(
                decoration: _neonBoxDecoration(),
                child: TextField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: "Enter your full name",
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.45)),
                    prefixIcon: const Icon(
                      Icons.person_outline_rounded,
                      color: MochiTheme.neonPurple,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 3. Date of Birth
              _buildFieldLabel("Date of Birth"),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickDateOfBirth,
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: _neonBoxDecoration(),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cake_rounded,
                        color: MochiTheme.neonPink,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          _selectedDate == null
                              ? "Select Date of Birth"
                              : "${_selectedDate!.day.toString().padLeft(2, '0')} / ${_selectedDate!.month.toString().padLeft(2, '0')} / ${_selectedDate!.year}",
                          style: TextStyle(
                            color: _selectedDate == null
                                ? Colors.white.withOpacity(0.45)
                                : Colors.white,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.calendar_month_rounded,
                        color: Colors.white70,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 4. Country
              _buildFieldLabel("Country"),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickCountry,
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: _neonBoxDecoration(),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.public_rounded,
                        color: MochiTheme.neonBlue,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          _selectedCountry == null
                              ? "Select Your Country"
                              : "${_selectedCountry!.flagEmoji}  ${_selectedCountry!.name}",
                          style: TextStyle(
                            color: _selectedCountry == null
                                ? Colors.white.withOpacity(0.45)
                                : Colors.white,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Colors.white70,
                        size: 28,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 40),

              // 5. Create Account Button
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _isSaving ? null : _submitAccount,
                child: Container(
                  height: 58,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: const LinearGradient(
                      colors: [MochiTheme.neonPurple, MochiTheme.neonBlue],
                    ),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.6),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: MochiTheme.neonPurple.withOpacity(0.6),
                        blurRadius: 18,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isSaving
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            "Create Account",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Text(
          text,
          style: const TextStyle(
            color: MochiTheme.goldTop,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  BoxDecoration _neonBoxDecoration() {
    return BoxDecoration(
      color: const Color(0xFF150D38).withOpacity(0.85),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: MochiTheme.neonPurple.withOpacity(0.8),
        width: 1.8,
      ),
      boxShadow: [
        BoxShadow(
          color: MochiTheme.neonPurple.withOpacity(0.25),
          blurRadius: 12,
        ),
      ],
    );
  }
}