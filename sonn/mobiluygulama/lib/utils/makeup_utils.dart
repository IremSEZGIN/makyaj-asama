import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:archive/archive_io.dart';
import 'dart:convert';

/// Python sunucusuna orijinal fotoğrafı ve seçilen renkleri gönderir,
/// dönen ZIP dosyasını indirip, içindeki .obj dosyasının yolunu döndürür.
Future<String?> generateRemote3DModel({
  required String originalImagePath,
  String? lipColorHex,
  String? blushColorHex,
  String? eyeshadowColorHex,
  double foundationIntensity = 0.0,
}) async {
  try {
    // Android emulator -> 10.0.2.2, Windows -> 127.0.0.1
    String serverUrl = 'http://127.0.0.1:8080/api/generate-3d'; 

    var request = http.MultipartRequest('POST', Uri.parse(serverUrl));
    request.files.add(await http.MultipartFile.fromPath('file', originalImagePath));

    // Makyaj parametrelerini ekle
    if (lipColorHex != null) request.fields['lip_color'] = lipColorHex;
    if (blushColorHex != null) request.fields['blush_color'] = blushColorHex;
    if (eyeshadowColorHex != null) request.fields['eyeshadow_color'] = eyeshadowColorHex;
    if (foundationIntensity > 0) request.fields['foundation_intensity'] = foundationIntensity.toString();

    debugPrint("Sunucuya makyajlı 3D model isteği gönderiliyor...");

    var response = await request.send().timeout(const Duration(minutes: 3));

    if (response.statusCode == 200) {
      var bytes = await response.stream.toBytes();

      Directory tempDir = await getTemporaryDirectory();
      String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      String zipPath = '${tempDir.path}/makeup_model_$timestamp.zip';
      String extractDirName = 'makeup_extracted_$timestamp';
      String extractPath = '${tempDir.path}/$extractDirName';

      File zipFile = File(zipPath);
      await zipFile.writeAsBytes(bytes);

      await extractFileToDisk(zipPath, extractPath);

      // Çıkarılan klasörde .obj uzantılı dosyayı bul
      final dir = Directory(extractPath);
      final files = dir.listSync(recursive: true);
      
      for (var file in files) {
        if (file.path.endsWith('.obj')) {
          return file.path;
        }
      }
      debugPrint("Hata: ZIP içinden .obj dosyası çıkmadı");
      return null;

    } else {
      debugPrint("Sunucu Hatası: ${response.statusCode}");
      return null;
    }
  } catch (e) {
    debugPrint("Bağlantı hatası: $e");
    return null;
  }
}

Future<String?> applyMakeupToTexture({
  required String originalImagePath,
  String? lipColorHex,
  String? blushColorHex,
  String? eyeshadowColorHex,
  double foundationIntensity = 0.0,
}) async {
  try {
    String serverUrl = 'http://127.0.0.1:8080/api/apply-makeup-texture'; 

    var request = http.MultipartRequest('POST', Uri.parse(serverUrl));
    request.files.add(await http.MultipartFile.fromPath('file', originalImagePath));

    if (lipColorHex != null) request.fields['lip_color'] = lipColorHex;
    if (blushColorHex != null) request.fields['blush_color'] = blushColorHex;
    if (eyeshadowColorHex != null) request.fields['eyeshadow_color'] = eyeshadowColorHex;
    if (foundationIntensity > 0) request.fields['foundation_intensity'] = foundationIntensity.toString();

    var response = await request.send().timeout(const Duration(minutes: 1));

    if (response.statusCode == 200) {
      var bytes = await response.stream.toBytes();

      Directory tempDir = await getTemporaryDirectory();
      String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      String extractDirName = 'texture_session_$timestamp';
      String sessionPath = '${tempDir.path}/$extractDirName';
      
      // Create session directory
      await Directory(sessionPath).create(recursive: true);
      
      // We will save it exactly as the original filename so mtl works!
      String filename = originalImagePath.split(Platform.pathSeparator).last;
      String newImagePath = '$sessionPath/$filename';

      File imageFile = File(newImagePath);
      await imageFile.writeAsBytes(bytes);

      return newImagePath;
    } else {
      debugPrint("Sunucu Hatası (Texture): ${response.statusCode}");
      return null;
    }
  } catch (e) {
    debugPrint("Bağlantı hatası (Texture): $e");
    return null;
  }
}

/// Python sunucusundan yapay zeka renk analizi sonucunu getirir.
Future<Map<String, dynamic>?> fetchAiColorAnalysis({
  required String imagePath,
  String apiKey = "", // İsteğe bağlı Gemini API Key
}) async {
  try {
    String serverUrl = 'http://127.0.0.1:8080/api/analyze-colors'; 

    var request = http.MultipartRequest('POST', Uri.parse(serverUrl));
    request.files.add(await http.MultipartFile.fromPath('file', imagePath));
    if (apiKey.isNotEmpty) {
      request.fields['api_key'] = apiKey;
    }

    var response = await request.send().timeout(const Duration(minutes: 1));

    if (response.statusCode == 200) {
      final respStr = await response.stream.bytesToString();
      return json.decode(respStr);
    } else {
      debugPrint("Renk analiz hatası: ${response.statusCode}");
      return null;
    }
  } catch (e) {
    debugPrint("Renk analiz bağlantı hatası: $e");
    return null;
  }
}
