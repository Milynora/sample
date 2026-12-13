import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter/foundation.dart';

import '../core/app_config.dart';
import 'base_service.dart';

// All image uploads (receipts, payment QR codes) go through here.
class CloudinaryService extends BaseService {
  final CloudinaryPublic _cloud = CloudinaryPublic(
    AppConfig.cloudinaryCloudName,
    AppConfig.cloudinaryUploadPreset,
    cache: false,
  );

  // Returns the image link, or null if it failed (see errorMessage)
  Future<String?> uploadImage(String path, {String folder = 'h2go'}) async {
    clearError();
    try {
      final response = await _cloud.uploadFile(
        CloudinaryFile.fromFile(
          path,
          folder: folder,
          resourceType: CloudinaryResourceType.Image,
        ),
      );
      return response.secureUrl;
    } catch (e) {
      debugPrint('Cloudinary upload error: $e');
      setError('upload-failed',
          'Could not upload the image. Check your connection and try again.');
      return null;
    }
  }
}
