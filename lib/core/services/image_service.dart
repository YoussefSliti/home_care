// core/services/image_service.dart
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ImageService {
  static final ImagePicker _picker = ImagePicker();

  // Choisir une image depuis la galerie
  static Future<File?> pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );

      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      print('Erreur sélection image galerie: $e');
      return null;
    }
  }

  // Prendre une photo avec la caméra
  static Future<File?> pickImageFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );

      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      print('Erreur prise photo caméra: $e');
      return null;
    }
  }

  // Uploader l'image de profil
  static Future<String?> uploadProfileImage(File imageFile, String userId) async {
    try {
      final String fileName = 'avatar_$userId.jpg';

      // Upload vers Supabase Storage
      final response = await Supabase.instance.client.storage
          .from('avatars')
          .upload(fileName, imageFile, fileOptions: FileOptions(
        upsert: true,
      ));

      // Récupérer l'URL publique
      final String publicUrl = Supabase.instance.client.storage
          .from('avatars')
          .getPublicUrl(fileName);

      print('Image uploadée avec succès: $publicUrl');
      return publicUrl;
    } catch (e) {
      print('Erreur upload image: $e');
      return null;
    }
  }
}