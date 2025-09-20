// lib/services/image_service.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ImageService with ChangeNotifier {
  final ImagePicker _picker = ImagePicker();
  XFile? _image;

  XFile? get image => _image;

  Future<void> pickImageFromGallery() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        _image = picked;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Image pick error: $e');
    }
  }

  Future<void> pickImageFromCamera() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.camera);
      if (picked != null) {
        _image = picked;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Camera pick error: $e');
    }
  }

  void clearImage() {
    _image = null;
    notifyListeners();
  }
}
