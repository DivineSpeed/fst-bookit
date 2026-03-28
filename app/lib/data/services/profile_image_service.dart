import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../config/app_config.dart';

/// Service for handling profile image uploads to Cloudinary.
class ProfileImageService {
  /// Uploads a profile image to Cloudinary and returns the secure URL.
  Future<String> uploadProfileImage({
    required String filePath,
    required String folder,
  }) async {
    // Prepare multipart request for unsigned upload
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${AppConfig.cloudName}/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConfig.uploadPreset
      ..fields['folder'] = folder
      ..files.add(await http.MultipartFile.fromPath('file', filePath));

    final response = await request.send();
    final responseData = await response.stream.toBytes();
    final responseString = String.fromCharCodes(responseData);

    if (response.statusCode == 200) {
      final json = jsonDecode(responseString);
      return json['secure_url'] as String;
    } else {
      throw Exception('Cloudinary upload failed: $responseString');
    }
  }
}
