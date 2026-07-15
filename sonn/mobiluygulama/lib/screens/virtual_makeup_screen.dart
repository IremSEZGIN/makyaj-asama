import 'dart:io';
import 'package:flutter/material.dart';
import '../widgets/flutter_cube/flutter_cube.dart';

import '../widgets/aibot.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/logo.dart';
import '../utils/makeup_utils.dart';


class VirtualMakeupScreen extends StatefulWidget {
  final Function(String) onNavigate;
  final dynamic scannedModel;

  const VirtualMakeupScreen({
    super.key,
    required this.onNavigate,
    this.scannedModel,
  });

  @override
  State<VirtualMakeupScreen> createState() => _VirtualMakeupScreenState();
}

class _VirtualMakeupScreenState extends State<VirtualMakeupScreen> {
  String selectedCategory = 'ruj';
  final List<MakeupProduct> appliedMakeup = [];
  bool cartNotification = false;
  bool isLoadingMakeup = false;
  String? currentObjPath;
  String? originalImagePath; // This will hold the original captured JPG path

  // Selected colors for the API
  String? selectedLipHex;
  String? selectedBlushHex;
  String? selectedEyeshadowHex;
  double selectedFoundationIntensity = 0.0;
  
  // AI Analysis Results
  String aiAnalysisResult = "";
  bool isLoadingAnalysis = false;

  // 3D Model vars
  Scene? _modelScene;
  Object? _modelObject;
  double _cameraZoom = 10.0;

  @override
  void initState() {
    super.initState();
    // Resolve initial paths
    if (widget.scannedModel != null) {
      String dosyaYolu = "";
      if (widget.scannedModel is Map) {
        Map data = widget.scannedModel as Map;
        try {
          dosyaYolu = data.values.firstWhere(
              (deger) => deger is String && deger.toString().endsWith('.obj')) as String;
        } catch (_) {
          try {
            dosyaYolu = data.values.firstWhere((d) => d is String) as String;
          } catch (_) {}
        }
      } else {
        dosyaYolu = widget.scannedModel.toString();
      }
      currentObjPath = dosyaYolu.replaceAll('\\', '/');
      
      currentObjPath = dosyaYolu.replaceAll('\\', '/');

      // 1. Önce explicit olarak gelen jpgPath var mı kontrol et
      if (widget.scannedModel is Map && (widget.scannedModel as Map).containsKey('jpgPath') && (widget.scannedModel as Map)['jpgPath'] != null) {
        originalImagePath = (widget.scannedModel as Map)['jpgPath'];
      } else {
        // 2. Yoksa aynı klasördeki .jpg dosyasını orijinal resim olarak kabul etmeye çalış
        String possibleImagePath = currentObjPath!.replaceAll('.obj', '.jpg');
        if (File(possibleImagePath).existsSync()) {
          originalImagePath = possibleImagePath;
        } else {
          originalImagePath = null; // .jpg yoksa makyaj uygulanamaz
        }
      }
      print("Başlangıç obj: $currentObjPath, Orijinal resim (texture): $originalImagePath");
    }
  }

  final List<Map<String, dynamic>> categories = [
    {'id': 'ruj', 'name': 'Lipstick', 'label': 'Ruj', 'icon': Icons.emoji_emotions_outlined},
    {'id': 'fondöten', 'name': 'Foundation', 'label': 'Fondöten', 'icon': Icons.auto_awesome},
    {'id': 'kapatıcı', 'name': 'Concealer', 'label': 'Kapatıcı', 'icon': Icons.auto_awesome},
    {'id': 'allık', 'name': 'Blush', 'label': 'Allık', 'icon': Icons.palette_outlined},
    {'id': 'kontür', 'name': 'Contour', 'label': 'Kontür', 'icon': Icons.brush_outlined},
    {'id': 'aydınlatıcı', 'name': 'Highlighter', 'label': 'Aydınlatıcı', 'icon': Icons.wb_sunny_outlined},
    {'id': 'bronzer', 'name': 'Bronzer', 'label': 'Bronzer', 'icon': Icons.wb_sunny},
    {'id': 'far', 'name': 'Eyeshadow', 'label': 'Far', 'icon': Icons.remove_red_eye_outlined},
    {'id': 'eyeliner', 'name': 'Eyeliner', 'label': 'Eyeliner', 'icon': Icons.edit_outlined},
  ];

  final Map<String, List<ColorItem>> colorPalettes = {
    'fondöten': [
      ColorItem(color: '#FFF5E8', name: 'Porselen', code: 'FT-01', hexColor: '#FFF5E8', brand: 'MAC', price: '₺1.299'),
      ColorItem(color: '#FFE8D6', name: 'Fildişi', code: 'FT-02', hexColor: '#FFE8D6', brand: 'MAC', price: '₺1.299'),
      ColorItem(color: '#F5D6C6', name: 'Vanilya', code: 'FT-03', hexColor: '#F5D6C6', brand: 'Maybelline', price: '₺189'),
      ColorItem(color: '#F0D5B8', name: 'Kabuk', code: 'FT-04', hexColor: '#F0D5B8', brand: 'Maybelline', price: '₺189'),
      ColorItem(color: '#E8C4A8', name: 'Doğal Bej', code: 'FT-05', hexColor: '#E8C4A8', brand: 'MAC', price: '₺1.299'),
      ColorItem(color: '#E5C9A5', name: 'Kum', code: 'FT-06', hexColor: '#E5C9A5', brand: 'NYX', price: '₺299'),
      ColorItem(color: '#DDB896', name: 'Bal', code: 'FT-07', hexColor: '#DDB896', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#D4A574', name: 'Sıcak Bej', code: 'FT-08', hexColor: '#D4A574', brand: 'NYX', price: '₺299'),
      ColorItem(color: '#D2A679', name: 'Altın Bej', code: 'FT-09', hexColor: '#D2A679', brand: 'Maybelline', price: '₺189'),
      ColorItem(color: '#C9A07A', name: 'Bronz', code: 'FT-10', hexColor: '#C9A07A', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#C68E5A', name: 'Karamel', code: 'FT-11', hexColor: '#C68E5A', brand: 'MAC', price: '₺1.299'),
      ColorItem(color: '#BC8860', name: 'Şekerleme', code: 'FT-12', hexColor: '#BC8860', brand: 'NYX', price: '₺299'),
      ColorItem(color: '#B3875C', name: 'Kehribar', code: 'FT-13', hexColor: '#B3875C', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#A67C52', name: 'Kakao', code: 'FT-14', hexColor: '#A67C52', brand: 'Maybelline', price: '₺189'),
      ColorItem(color: '#9D7049', name: 'Moka', code: 'FT-15', hexColor: '#9D7049', brand: 'MAC', price: '₺1.299'),
      ColorItem(color: '#8B6F47', name: 'Espresso', code: 'FT-16', hexColor: '#8B6F47', brand: 'NYX', price: '₺299'),
      ColorItem(color: '#7D5E42', name: 'Maun', code: 'FT-17', hexColor: '#7D5E42', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#6B4F3C', name: 'Koyu Kahve', code: 'FT-18', hexColor: '#6B4F3C', brand: 'MAC', price: '₺1.299'),
      ColorItem(color: '#5C4033', name: 'Abanoz', code: 'FT-19', hexColor: '#5C4033', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#4E342E', name: 'Trüf', code: 'FT-20', hexColor: '#4E342E', brand: 'MAC', price: '₺1.299'),
      ColorItem(color: '#F5E1D3', name: 'Sıcak Fildişi', code: 'FT-21', hexColor: '#F5E1D3', brand: 'Maybelline', price: '₺189'),
      ColorItem(color: '#E8D4C4', name: 'Krem', code: 'FT-22', hexColor: '#E8D4C4', brand: 'NYX', price: '₺299'),
      ColorItem(color: '#DCC8B5', name: 'Keten', code: 'FT-23', hexColor: '#DCC8B5', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#D3BCA8', name: 'Deri', code: 'FT-24', hexColor: '#D3BCA8', brand: 'MAC', price: '₺1.299'),
    ],
    'kapatıcı': [
      ColorItem(color: '#FFFEF7', name: 'Açık', code: 'KP-01', hexColor: '#FFFEF7', brand: 'MAC', price: '₺699'),
      ColorItem(color: '#FFF8E7', name: 'Porselen', code: 'KP-02', hexColor: '#FFF8E7', brand: 'Maybelline', price: '₺129'),
      ColorItem(color: '#FFF5E8', name: 'Alabaster', code: 'KP-03', hexColor: '#FFF5E8', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#FFEFD5', name: 'Fildişi', code: 'KP-04', hexColor: '#FFEFD5', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#FFE8D6', name: 'Açık Bej', code: 'KP-05', hexColor: '#FFE8D6', brand: 'MAC', price: '₺699'),
      ColorItem(color: '#F4E4CD', name: 'Doğal', code: 'KP-06', hexColor: '#F4E4CD', brand: 'Maybelline', price: '₺129'),
      ColorItem(color: '#F0D9C0', name: 'Kum', code: 'KP-07', hexColor: '#F0D9C0', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#E5C9A5', name: 'Orta Bej', code: 'KP-08', hexColor: '#E5C9A5', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#DDB896', name: 'Bal', code: 'KP-09', hexColor: '#DDB896', brand: 'MAC', price: '₺699'),
      ColorItem(color: '#D4A574', name: 'Altın', code: 'KP-10', hexColor: '#D4A574', brand: 'Maybelline', price: '₺129'),
      ColorItem(color: '#C9A07A', name: 'Bronz', code: 'KP-11', hexColor: '#C9A07A', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#C68E5A', name: 'Karamel', code: 'KP-12', hexColor: '#C68E5A', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#FFE4E1', name: 'Şeftali', code: 'KP-13', hexColor: '#FFE4E1', brand: 'MAC', price: '₺699'),
      ColorItem(color: '#FFD7C4', name: 'Sıcak Şeftali', code: 'KP-14', hexColor: '#FFD7C4', brand: 'Maybelline', price: '₺129'),
      ColorItem(color: '#FFCBA4', name: 'Koyu Şeftali', code: 'KP-15', hexColor: '#FFCBA4', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#F5C6D5', name: 'Pembe', code: 'KP-16', hexColor: '#F5C6D5', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#FFB7CE', name: 'Gül', code: 'KP-17', hexColor: '#FFB7CE', brand: 'MAC', price: '₺699'),
      ColorItem(color: '#FFA6C9', name: 'Mercan Pembe', code: 'KP-18', hexColor: '#FFA6C9', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#E6C7B8', name: 'Bisküvi', code: 'KP-19', hexColor: '#E6C7B8', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#D9B99B', name: 'Açık Kahve', code: 'KP-20', hexColor: '#D9B99B', brand: 'Maybelline', price: '₺129'),
    ],
    'allık': [
      ColorItem(color: '#FFEEF0', name: 'Bebek Pembesi', code: 'AL-01', hexColor: '#FFEEF0', brand: 'MAC', price: '₺799'),
      ColorItem(color: '#FFD4E0', name: 'Yumuşak Pembe', code: 'AL-02', hexColor: '#FFD4E0', brand: 'Maybelline', price: '₺119'),
      ColorItem(color: '#FFC1D3', name: 'Açık Pembe', code: 'AL-03', hexColor: '#FFC1D3', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#FFB6C1', name: 'Pembe', code: 'AL-04', hexColor: '#FFB6C1', brand: 'Sephora', price: '₺549'),
      ColorItem(color: '#FFA6B6', name: 'Gül Pembesi', code: 'AL-05', hexColor: '#FFA6B6', brand: 'MAC', price: '₺799'),
      ColorItem(color: '#FF95AA', name: 'Koyu Pembe', code: 'AL-06', hexColor: '#FF95AA', brand: 'Maybelline', price: '₺119'),
      ColorItem(color: '#FF85A1', name: 'Mercan Pembe', code: 'AL-07', hexColor: '#FF85A1', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#FF69B4', name: 'Canlı Pembe', code: 'AL-08', hexColor: '#FF69B4', brand: 'Sephora', price: '₺549'),
      ColorItem(color: '#FF5C9E', name: 'Fuşya', code: 'AL-09', hexColor: '#FF5C9E', brand: 'MAC', price: '₺799'),
      ColorItem(color: '#FFE4D6', name: 'Şeftali Işıltısı', code: 'AL-10', hexColor: '#FFE4D6', brand: 'Maybelline', price: '₺119'),
      ColorItem(color: '#FFD7BE', name: 'Açık Şeftali', code: 'AL-11', hexColor: '#FFD7BE', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#FFCBA6', name: 'Şeftali', code: 'AL-12', hexColor: '#FFCBA6', brand: 'Sephora', price: '₺549'),
      ColorItem(color: '#FFB88C', name: 'Sıcak Şeftali', code: 'AL-13', hexColor: '#FFB88C', brand: 'MAC', price: '₺799'),
      ColorItem(color: '#FFA07A', name: 'Mercan', code: 'AL-14', hexColor: '#FFA07A', brand: 'Maybelline', price: '₺119'),
      ColorItem(color: '#F08080', name: 'Açık Mercan', code: 'AL-15', hexColor: '#F08080', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#FA8072', name: 'Somon', code: 'AL-16', hexColor: '#FA8072', brand: 'Sephora', price: '₺549'),
      ColorItem(color: '#E9967A', name: 'Koyu Somon', code: 'AL-17', hexColor: '#E9967A', brand: 'MAC', price: '₺799'),
      ColorItem(color: '#FFB3BA', name: 'Eflatun', code: 'AL-18', hexColor: '#FFB3BA', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#E6A8D7', name: 'Orkide', code: 'AL-19', hexColor: '#E6A8D7', brand: 'Sephora', price: '₺549'),
      ColorItem(color: '#DB7093', name: 'Soluk Menekşe', code: 'AL-20', hexColor: '#DB7093', brand: 'MAC', price: '₺799'),
      ColorItem(color: '#D87093', name: 'Böğürtlen', code: 'AL-21', hexColor: '#D87093', brand: 'Maybelline', price: '₺119'),
      ColorItem(color: '#C08081', name: 'Tozlu Gül', code: 'AL-22', hexColor: '#C08081', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#B85C7A', name: 'Erik', code: 'AL-23', hexColor: '#B85C7A', brand: 'Sephora', price: '₺549'),
      ColorItem(color: '#A94064', name: 'Şarap', code: 'AL-24', hexColor: '#A94064', brand: 'MAC', price: '₺799'),
    ],
    'kontür': [
      ColorItem(color: '#E8D4C4', name: 'Açık Boz', code: 'KN-01', hexColor: '#E8D4C4', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#DCC8B5', name: 'Yumuşak Boz', code: 'KN-02', hexColor: '#DCC8B5', brand: 'NYX', price: '₺159'),
      ColorItem(color: '#D4BCA8', name: 'Boz', code: 'KN-03', hexColor: '#D4BCA8', brand: 'Maybelline', price: '₺139'),
      ColorItem(color: '#C9AF98', name: 'Orta Boz', code: 'KN-04', hexColor: '#C9AF98', brand: 'Sephora', price: '₺699'),
      ColorItem(color: '#BCA085', name: 'Koyu Boz', code: 'KN-05', hexColor: '#BCA085', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#D4A574', name: 'Açık Bronz', code: 'KN-06', hexColor: '#D4A574', brand: 'NYX', price: '₺159'),
      ColorItem(color: '#C9A07A', name: 'Yumuşak Bronz', code: 'KN-07', hexColor: '#C9A07A', brand: 'Maybelline', price: '₺139'),
      ColorItem(color: '#C68E5A', name: 'Bronz', code: 'KN-08', hexColor: '#C68E5A', brand: 'Sephora', price: '₺699'),
      ColorItem(color: '#BC8860', name: 'Orta Bronz', code: 'KN-09', hexColor: '#BC8860', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#A67C52', name: 'Koyu Bronz', code: 'KN-10', hexColor: '#A67C52', brand: 'NYX', price: '₺159'),
      ColorItem(color: '#9D7049', name: 'Koyu Bronz', code: 'KN-11', hexColor: '#9D7049', brand: 'Maybelline', price: '₺139'),
      ColorItem(color: '#8B6F47', name: 'Espresso', code: 'KN-12', hexColor: '#8B6F47', brand: 'Sephora', price: '₺699'),
      ColorItem(color: '#B8956A', name: 'Soğuk Boz', code: 'KN-13', hexColor: '#B8956A', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#A88A68', name: 'Sıcak Kahve', code: 'KN-14', hexColor: '#A88A68', brand: 'NYX', price: '₺159'),
      ColorItem(color: '#9C8568', name: 'Soğuk Kahve', code: 'KN-15', hexColor: '#9C8568', brand: 'Maybelline', price: '₺139'),
      ColorItem(color: '#8A7355', name: 'Çikolata', code: 'KN-16', hexColor: '#8A7355', brand: 'Sephora', price: '₺699'),
      ColorItem(color: '#7D6647', name: 'Koyu Kahve', code: 'KN-17', hexColor: '#7D6647', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#6F5C42', name: 'Koyu Kahve', code: 'KN-18', hexColor: '#6F5C42', brand: 'NYX', price: '₺159'),
    ],
    'aydınlatıcı': [
      ColorItem(color: '#FFFEF7', name: 'İnci', code: 'AY-01', hexColor: '#FFFEF7', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#FFFCF0', name: 'Aytaşı', code: 'AY-02', hexColor: '#FFFCF0', brand: 'NYX', price: '₺179'),
      ColorItem(color: '#FFF9E6', name: 'Şampanya', code: 'AY-03', hexColor: '#FFF9E6', brand: 'Maybelline', price: '₺149'),
      ColorItem(color: '#FFF5D6', name: 'Elmas', code: 'AY-04', hexColor: '#FFF5D6', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#FFF0C8', name: 'Vanilya Işıltısı', code: 'AY-05', hexColor: '#FFF0C8', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#FFEDC4', name: 'Krem', code: 'AY-06', hexColor: '#FFEDC4', brand: 'NYX', price: '₺179'),
      ColorItem(color: '#FFE5B4', name: 'Altın', code: 'AY-07', hexColor: '#FFE5B4', brand: 'Maybelline', price: '₺149'),
      ColorItem(color: '#FFDDA0', name: 'Güneş Işığı', code: 'AY-08', hexColor: '#FFDDA0', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#F5DEB3', name: 'Gül Altın', code: 'AY-09', hexColor: '#F5DEB3', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#F0D890', name: 'Bal Işıltısı', code: 'AY-10', hexColor: '#F0D890', brand: 'NYX', price: '₺179'),
      ColorItem(color: '#E6CF8F', name: 'Bronz Işıltı', code: 'AY-11', hexColor: '#E6CF8F', brand: 'Maybelline', price: '₺149'),
      ColorItem(color: '#FFE4E1', name: 'Pembe İnci', code: 'AY-12', hexColor: '#FFE4E1', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#FFD7D4', name: 'Gül Kuvars', code: 'AY-13', hexColor: '#FFD7D4', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#FFC9C6', name: 'Pembe Işıltı', code: 'AY-14', hexColor: '#FFC9C6', brand: 'NYX', price: '₺179'),
      ColorItem(color: '#F5E6FF', name: 'Lavanta', code: 'AY-15', hexColor: '#F5E6FF', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#E6E6FA', name: 'Leylak Işıltısı', code: 'AY-16', hexColor: '#E6E6FA', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#D8D0FF', name: 'Mor İnci', code: 'AY-17', hexColor: '#D8D0FF', brand: 'NYX', price: '₺179'),
      ColorItem(color: '#F0E68C', name: 'Haki Işıltı', code: 'AY-18', hexColor: '#F0E68C', brand: 'Maybelline', price: '₺149'),
      ColorItem(color: '#FAFAD2', name: 'Açık Altınbaşak', code: 'AY-19', hexColor: '#FAFAD2', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#EEE8AA', name: 'Soluk Altınbaşak', code: 'AY-20', hexColor: '#EEE8AA', brand: 'MAC', price: '₺899'),
    ],
    'bronzer': [
      ColorItem(color: '#E5C9A5', name: 'Açık Bronz', code: 'BR-01', hexColor: '#E5C9A5', brand: 'MAC', price: '₺799'),
      ColorItem(color: '#DDB896', name: 'Yumuşak Bronz', code: 'BR-02', hexColor: '#DDB896', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#D2A679', name: 'Güneş Öpücüğü', code: 'BR-03', hexColor: '#D2A679', brand: 'Maybelline', price: '₺129'),
      ColorItem(color: '#D2B48C', name: 'Bronz', code: 'BR-04', hexColor: '#D2B48C', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#D2691E', name: 'Açık Bronz', code: 'BR-05', hexColor: '#D2691E', brand: 'MAC', price: '₺799'),
      ColorItem(color: '#CD853F', name: 'Peru', code: 'BR-06', hexColor: '#CD853F', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#C9A07A', name: 'Altın Bronz', code: 'BR-07', hexColor: '#C9A07A', brand: 'Maybelline', price: '₺129'),
      ColorItem(color: '#BC8F8F', name: 'Gül Kahve', code: 'BR-08', hexColor: '#BC8F8F', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#B8956A', name: 'Kumlu Bronz', code: 'BR-09', hexColor: '#B8956A', brand: 'MAC', price: '₺799'),
      ColorItem(color: '#B38B6D', name: 'Sıcak Bronz', code: 'BR-10', hexColor: '#B38B6D', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#A88A68', name: 'Koyu Bronz', code: 'BR-11', hexColor: '#A88A68', brand: 'Maybelline', price: '₺129'),
      ColorItem(color: '#A0522D', name: 'Sienna', code: 'BR-12', hexColor: '#A0522D', brand: 'Sephora', price: '₺899'),
      ColorItem(color: '#9C8568', name: 'Soğuk Bronz', code: 'BR-13', hexColor: '#9C8568', brand: 'MAC', price: '₺799'),
      ColorItem(color: '#8B7355', name: 'Çikolata Bronz', code: 'BR-14', hexColor: '#8B7355', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#8B4513', name: 'Eyer Kahvesi', code: 'BR-15', hexColor: '#8B4513', brand: 'Maybelline', price: '₺129'),
      ColorItem(color: '#7D5E42', name: 'Koyu Bronz', code: 'BR-16', hexColor: '#7D5E42', brand: 'Sephora', price: '₺899'),
    ],
    'far': [
      ColorItem(color: '#FFFFFF', name: 'Beyaz', code: 'FR-01', hexColor: '#FFFFFF', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#FFF8E7', name: 'Krem', code: 'FR-02', hexColor: '#FFF8E7', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#FFE4E1', name: 'Puslu Gül', code: 'FR-03', hexColor: '#FFE4E1', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#FFE4B5', name: 'Mokasen', code: 'FR-04', hexColor: '#FFE4B5', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#FFDAB9', name: 'Şeftali', code: 'FR-05', hexColor: '#FFDAB9', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#F5DEB3', name: 'Buğday', code: 'FR-06', hexColor: '#F5DEB3', brand: 'Sephora', price: '₺349'),
      ColorItem(color: '#DEB887', name: 'Sağlam Ahşap', code: 'FR-07', hexColor: '#DEB887', brand: 'MAC', price: '₺499'),
      ColorItem(color: '#D2B48C', name: 'Bronz', code: 'FR-08', hexColor: '#D2B48C', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#C19A6B', name: 'Deve', code: 'FR-09', hexColor: '#C19A6B', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#B8956A', name: 'Bronz', code: 'FR-10', hexColor: '#B8956A', brand: 'Sephora', price: '₺349'),
      ColorItem(color: '#A67C52', name: 'Esmer Şeker', code: 'FR-11', hexColor: '#A67C52', brand: 'MAC', price: '₺499'),
      ColorItem(color: '#8B6F47', name: 'Koyu Haki', code: 'FR-12', hexColor: '#8B6F47', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#FFB6C1', name: 'Açık Pembe', code: 'FR-13', hexColor: '#FFB6C1', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#FFA6C9', name: 'Pembe', code: 'FR-14', hexColor: '#FFA6C9', brand: 'Sephora', price: '₺349'),
      ColorItem(color: '#FF85A1', name: 'Gül', code: 'FR-15', hexColor: '#FF85A1', brand: 'MAC', price: '₺499'),
      ColorItem(color: '#FF69B4', name: 'Canlı Pembe', code: 'FR-16', hexColor: '#FF69B4', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#DB7093', name: 'Soluk Menekşe Kırmızısı', code: 'FR-17', hexColor: '#DB7093', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#C08081', name: 'Tozlu Gül', code: 'FR-18', hexColor: '#C08081', brand: 'Sephora', price: '₺349'),
      ColorItem(color: '#E6E6FA', name: 'Lavanta', code: 'FR-19', hexColor: '#E6E6FA', brand: 'MAC', price: '₺499'),
      ColorItem(color: '#DDA0DD', name: 'Erik', code: 'FR-20', hexColor: '#DDA0DD', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#DA70D6', name: 'Orkide', code: 'FR-21', hexColor: '#DA70D6', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#BA55D3', name: 'Orta Orkide', code: 'FR-22', hexColor: '#BA55D3', brand: 'Sephora', price: '₺349'),
      ColorItem(color: '#9370DB', name: 'Orta Mor', code: 'FR-23', hexColor: '#9370DB', brand: 'MAC', price: '₺499'),
      ColorItem(color: '#8B7AB8', name: 'Mor', code: 'FR-24', hexColor: '#8B7AB8', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#663399', name: 'Rebecca Moru', code: 'FR-25', hexColor: '#663399', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#4B0082', name: 'Çivit', code: 'FR-26', hexColor: '#4B0082', brand: 'Sephora', price: '₺349'),
      ColorItem(color: '#B0C4DE', name: 'Açık Çelik Mavisi', code: 'FR-27', hexColor: '#B0C4DE', brand: 'MAC', price: '₺499'),
      ColorItem(color: '#87CEEB', name: 'Gök Mavisi', code: 'FR-28', hexColor: '#87CEEB', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#6495ED', name: 'Peygamber Çiçeği', code: 'FR-29', hexColor: '#6495ED', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#4682B4', name: 'Çelik Mavisi', code: 'FR-30', hexColor: '#4682B4', brand: 'Sephora', price: '₺349'),
      ColorItem(color: '#4169E1', name: 'Kraliyet Mavisi', code: 'FR-31', hexColor: '#4169E1', brand: 'MAC', price: '₺499'),
      ColorItem(color: '#191970', name: 'Gece Mavisi', code: 'FR-32', hexColor: '#191970', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#8FBC8F', name: 'Koyu Deniz Yeşili', code: 'FR-33', hexColor: '#8FBC8F', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#90EE90', name: 'Açık Yeşil', code: 'FR-34', hexColor: '#90EE90', brand: 'Sephora', price: '₺349'),
      ColorItem(color: '#66CDAA', name: 'Orta Akuamarin', code: 'FR-35', hexColor: '#66CDAA', brand: 'MAC', price: '₺499'),
      ColorItem(color: '#3CB371', name: 'Orta Deniz Yeşili', code: 'FR-36', hexColor: '#3CB371', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#2E8B57', name: 'Deniz Yeşili', code: 'FR-37', hexColor: '#2E8B57', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#808080', name: 'Gri', code: 'FR-38', hexColor: '#808080', brand: 'Sephora', price: '₺349'),
      ColorItem(color: '#696969', name: 'Sönük Gri', code: 'FR-39', hexColor: '#696969', brand: 'MAC', price: '₺499'),
      ColorItem(color: '#556B2F', name: 'Koyu Zeytin', code: 'FR-40', hexColor: '#556B2F', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#F4A460', name: 'Kumlu Kahve', code: 'FR-41', hexColor: '#F4A460', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#CD853F', name: 'Peru', code: 'FR-42', hexColor: '#CD853F', brand: 'Sephora', price: '₺349'),
      ColorItem(color: '#D2691E', name: 'Çikolata', code: 'FR-43', hexColor: '#D2691E', brand: 'MAC', price: '₺499'),
      ColorItem(color: '#8B4513', name: 'Eyer Kahvesi', code: 'FR-44', hexColor: '#8B4513', brand: 'Maybelline', price: '₺99'),
      ColorItem(color: '#654321', name: 'Koyu Kahve', code: 'FR-45', hexColor: '#654321', brand: 'NYX', price: '₺89'),
      ColorItem(color: '#FFD700', name: 'Altın', code: 'FR-46', hexColor: '#FFD700', brand: 'Sephora', price: '₺349'),
      ColorItem(color: '#DAA520', name: 'Altınbaşak', code: 'FR-47', hexColor: '#DAA520', brand: 'MAC', price: '₺499'),
      ColorItem(color: '#B8860B', name: 'Koyu Altınbaşak', code: 'FR-48', hexColor: '#B8860B', brand: 'Maybelline', price: '₺99'),
    ],
    'eyeliner': [
      ColorItem(color: '#000000', name: 'Siyah', code: 'EL-01', hexColor: '#000000', brand: 'MAC', price: '₺599'),
      ColorItem(color: '#1C1C1C', name: 'Jet Siyah', code: 'EL-02', hexColor: '#1C1C1C', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#2F4F4F', name: 'Koyu Arduvaz', code: 'EL-03', hexColor: '#2F4F4F', brand: 'Maybelline', price: '₺149'),
      ColorItem(color: '#36454F', name: 'Kömür', code: 'EL-04', hexColor: '#36454F', brand: 'Sephora', price: '₺699'),
      ColorItem(color: '#3D3D3D', name: 'Oniks', code: 'EL-05', hexColor: '#3D3D3D', brand: 'MAC', price: '₺599'),
      ColorItem(color: '#454545', name: 'Koyu Gri', code: 'EL-06', hexColor: '#454545', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#696969', name: 'Sönük Gri', code: 'EL-07', hexColor: '#696969', brand: 'Maybelline', price: '₺149'),
      ColorItem(color: '#808080', name: 'Gri', code: 'EL-08', hexColor: '#808080', brand: 'Sephora', price: '₺699'),
      ColorItem(color: '#654321', name: 'Koyu Kahve', code: 'EL-09', hexColor: '#654321', brand: 'MAC', price: '₺599'),
      ColorItem(color: '#704214', name: 'Sepya', code: 'EL-10', hexColor: '#704214', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#8B4513', name: 'Eyer Kahvesi', code: 'EL-11', hexColor: '#8B4513', brand: 'Maybelline', price: '₺149'),
      ColorItem(color: '#A0522D', name: 'Sienna', code: 'EL-12', hexColor: '#A0522D', brand: 'Sephora', price: '₺699'),
      ColorItem(color: '#191970', name: 'Gece Mavisi', code: 'EL-13', hexColor: '#191970', brand: 'MAC', price: '₺599'),
      ColorItem(color: '#000080', name: 'Lacivert', code: 'EL-14', hexColor: '#000080', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#00008B', name: 'Koyu Mavi', code: 'EL-15', hexColor: '#00008B', brand: 'Maybelline', price: '₺149'),
      ColorItem(color: '#0047AB', name: 'Kobalt', code: 'EL-16', hexColor: '#0047AB', brand: 'Sephora', price: '₺699'),
      ColorItem(color: '#4169E1', name: 'Kraliyet Mavisi', code: 'EL-17', hexColor: '#4169E1', brand: 'MAC', price: '₺599'),
      ColorItem(color: '#4B0082', name: 'Çivit', code: 'EL-18', hexColor: '#4B0082', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#663399', name: 'Rebecca Moru', code: 'EL-19', hexColor: '#663399', brand: 'Maybelline', price: '₺149'),
      ColorItem(color: '#800080', name: 'Mor', code: 'EL-20', hexColor: '#800080', brand: 'Sephora', price: '₺699'),
      ColorItem(color: '#9370DB', name: 'Orta Mor', code: 'EL-21', hexColor: '#9370DB', brand: 'MAC', price: '₺599'),
      ColorItem(color: '#4B5320', name: 'Ordu Yeşili', code: 'EL-22', hexColor: '#4B5320', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#556B2F', name: 'Koyu Zeytin', code: 'EL-23', hexColor: '#556B2F', brand: 'Maybelline', price: '₺149'),
      ColorItem(color: '#2E8B57', name: 'Deniz Yeşili', code: 'EL-24', hexColor: '#2E8B57', brand: 'Sephora', price: '₺699'),
      ColorItem(color: '#8B0000', name: 'Koyu Kırmızı', code: 'EL-25', hexColor: '#8B0000', brand: 'MAC', price: '₺599'),
      ColorItem(color: '#A52A2A', name: 'Kahverengi', code: 'EL-26', hexColor: '#A52A2A', brand: 'NYX', price: '₺139'),
      ColorItem(color: '#B8860B', name: 'Koyu Altınbaşak', code: 'EL-27', hexColor: '#B8860B', brand: 'Maybelline', price: '₺149'),
      ColorItem(color: '#DAA520', name: 'Altınbaşak', code: 'EL-28', hexColor: '#DAA520', brand: 'Sephora', price: '₺699'),
    ],
    'ruj': [
      ColorItem(color: '#FFF0F5', name: 'Lavanta Pembesi', code: 'RJ-01', hexColor: '#FFF0F5', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#FFE4E1', name: 'Puslu Gül', code: 'RJ-02', hexColor: '#FFE4E1', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#FFD7D4', name: 'Soluk Pembe', code: 'RJ-03', hexColor: '#FFD7D4', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#FFC9C6', name: 'Açık Pembe', code: 'RJ-04', hexColor: '#FFC9C6', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#FFB6C1', name: 'Pembe', code: 'RJ-05', hexColor: '#FFB6C1', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#FFA6B6', name: 'Gül Pembesi', code: 'RJ-06', hexColor: '#FFA6B6', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#FF95AA', name: 'Yumuşak Gül', code: 'RJ-07', hexColor: '#FF95AA', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#FF85A1', name: 'Mercan Pembe', code: 'RJ-08', hexColor: '#FF85A1', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#FF69B4', name: 'Canlı Pembe', code: 'RJ-09', hexColor: '#FF69B4', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#FF5C9E', name: 'Fuşya Pembe', code: 'RJ-10', hexColor: '#FF5C9E', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#FF1493', name: 'Koyu Pembe', code: 'RJ-11', hexColor: '#FF1493', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#DB7093', name: 'Soluk Menekşe', code: 'RJ-12', hexColor: '#DB7093', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#C71585', name: 'Orta Menekşe', code: 'RJ-13', hexColor: '#C71585', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#FFE4D6', name: 'Şeftali Kremi', code: 'RJ-14', hexColor: '#FFE4D6', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#FFD7BE', name: 'Açık Şeftali', code: 'RJ-15', hexColor: '#FFD7BE', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#FFCBA6', name: 'Şeftali', code: 'RJ-16', hexColor: '#FFCBA6', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#FFB88C', name: 'Sıcak Şeftali', code: 'RJ-17', hexColor: '#FFB88C', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#FFA07A', name: 'Açık Somon', code: 'RJ-18', hexColor: '#FFA07A', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#FA8072', name: 'Somon', code: 'RJ-19', hexColor: '#FA8072', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#F08080', name: 'Açık Mercan', code: 'RJ-20', hexColor: '#F08080', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#E9967A', name: 'Koyu Somon', code: 'RJ-21', hexColor: '#E9967A', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#FF6347', name: 'Domates', code: 'RJ-22', hexColor: '#FF6347', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#FF4500', name: 'Turuncu Kırmızı', code: 'RJ-23', hexColor: '#FF4500', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#DC143C', name: 'Kızıl', code: 'RJ-24', hexColor: '#DC143C', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#B22222', name: 'Ateş Tuğlası', code: 'RJ-25', hexColor: '#B22222', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#8B0000', name: 'Koyu Kırmızı', code: 'RJ-26', hexColor: '#8B0000', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#800000', name: 'Bordo', code: 'RJ-27', hexColor: '#800000', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#CD5C5C', name: 'Hint Kırmızısı', code: 'RJ-28', hexColor: '#CD5C5C', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#BC8F8F', name: 'Gül Kahvesi', code: 'RJ-29', hexColor: '#BC8F8F', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#A0522D', name: 'Sienna', code: 'RJ-30', hexColor: '#A0522D', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#8B4513', name: 'Eyer Kahvesi', code: 'RJ-31', hexColor: '#8B4513', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#D87093', name: 'Soluk Kırmızı', code: 'RJ-32', hexColor: '#D87093', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#C08081', name: 'Tozlu Gül', code: 'RJ-33', hexColor: '#C08081', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#B85C7A', name: 'Eflatun', code: 'RJ-34', hexColor: '#B85C7A', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#A94064', name: 'Böğürtlen', code: 'RJ-35', hexColor: '#A94064', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#8B475D', name: 'Şarap', code: 'RJ-36', hexColor: '#8B475D', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#722F37', name: 'Burgundy', code: 'RJ-37', hexColor: '#722F37', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#E6A8D7', name: 'Açık Erik', code: 'RJ-38', hexColor: '#E6A8D7', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#DA70D6', name: 'Orkide', code: 'RJ-39', hexColor: '#DA70D6', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#BA55D3', name: 'Orta Orkide', code: 'RJ-40', hexColor: '#BA55D3', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#9370DB', name: 'Orta Mor', code: 'RJ-41', hexColor: '#9370DB', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#D2691E', name: 'Çikolata', code: 'RJ-42', hexColor: '#D2691E', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#CD853F', name: 'Peru', code: 'RJ-43', hexColor: '#CD853F', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#DEB887', name: 'Burlywood', code: 'RJ-44', hexColor: '#DEB887', brand: 'Sephora', price: '₺749'),
      ColorItem(color: '#F5DEB3', name: 'Buğday', code: 'RJ-45', hexColor: '#F5DEB3', brand: 'MAC', price: '₺899'),
      ColorItem(color: '#FFDAB9', name: 'Çıplak Şeftali', code: 'RJ-46', hexColor: '#FFDAB9', brand: 'Maybelline', price: '₺179'),
      ColorItem(color: '#FFE4B5', name: 'Çıplak Bej', code: 'RJ-47', hexColor: '#FFE4B5', brand: 'NYX', price: '₺149'),
      ColorItem(color: '#FFF8DC', name: 'Mısır İpeği', code: 'RJ-48', hexColor: '#FFF8DC', brand: 'Sephora', price: '₺749'),
    ],
  };

  Color hexToColor(String hex) {
    try {
      var h = hex.replaceFirst('#', '');
      if (h.length == 6) h = 'FF$h';
      return Color(int.parse(h, radix: 16));
    } catch (_) {
      return Colors.grey;
    }
  }



  void applyColor(ColorItem item) async {
    setState(() {
      isLoadingMakeup = true;
      appliedMakeup.removeWhere((m) => m.category == selectedCategory);
      appliedMakeup.add(MakeupProduct(
        category: selectedCategory,
        color: item.color,
        name: item.name,
        code: item.code,
        hexColor: item.hexColor,
      ));

      // Update the specific color variable based on the category
      if (selectedCategory == 'ruj') selectedLipHex = item.hexColor;
      else if (selectedCategory == 'allık') selectedBlushHex = item.hexColor;
      else if (selectedCategory == 'far') selectedEyeshadowHex = item.hexColor;
      else if (selectedCategory == 'fondöten') selectedFoundationIntensity = 0.4; // Fixed intensity for foundation for now
    });

    if (originalImagePath == null) {
      if (mounted) {
        setState(() => isLoadingMakeup = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Makyaj uygulanamıyor: 3D modelin orijinal .jpg kaplaması bulunamadı.')),
        );
      }
      return;
    }

    // We ONLY need to update the texture since we already have the 3D model!
    String? newTexPath = await applyMakeupToTexture(
      originalImagePath: originalImagePath!,
      lipColorHex: selectedLipHex,
      blushColorHex: selectedBlushHex,
      eyeshadowColorHex: selectedEyeshadowHex,
      foundationIntensity: selectedFoundationIntensity,
    );

    if (newTexPath != null && mounted) {
      try {
        // flutter_cube looks for the texture in the SAME directory as the .obj.
        // We copy the existing .obj and .mtl to the new session directory where newTexPath is.
        String sessionPath = Directory(newTexPath).parent.path;
        
        String objName = currentObjPath!.split('/').last;
        String mtlName = objName.replaceAll('.obj', '.mtl');
        
        String oldDir = Directory(currentObjPath!).parent.path;
        
        File('$oldDir/$objName').copySync('$sessionPath/$objName');
        File('$oldDir/$mtlName').copySync('$sessionPath/$mtlName');

        setState(() {
          currentObjPath = '$sessionPath/$objName';
          isLoadingMakeup = false;
          
          if (_modelScene != null) {
            _modelScene!.world.children.clear();
            _modelScene!.world.add(Object(
              fileName: currentObjPath!,
              isAsset: false,
              lighting: true,
              scale: Vector3(4.5, 4.5, 4.5),
              position: Vector3(1.5, -1.5, 0.0),
              rotation: Vector3(0.0, 180.0, 0.0),
            ));
            // updateTexture is not strictly necessary when recreating Object, but good practice
            _modelScene!.updateTexture();
          }
        });
      } catch (e) {
         debugPrint("Dosya kopyalama hatası: $e");
         if (mounted) {
           setState(() => isLoadingMakeup = false);
           ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Dosyalar kopyalanamadı: $e')));
         }
      }
    } else {
      if (mounted) setState(() => isLoadingMakeup = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Makyaj uygulanamadı.')));
    }
  }

  void _runAiColorAnalysis() async {

    if (originalImagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lütfen önce yüz taramasını tamamlayın.')));
      return;
    }

    setState(() {
      isLoadingAnalysis = true;
      aiAnalysisResult = "";
    });

    // Option to pass a gemini api key here if we had one in settings, leaving empty to use demo/debug code if any.
    var analysisData = await fetchAiColorAnalysis(imagePath: originalImagePath!, apiKey: ""); 

    if (mounted) {
      setState(() {
        isLoadingAnalysis = false;
        if (analysisData != null && analysisData.containsKey("ai_analysis")) {
            aiAnalysisResult = analysisData["ai_analysis"];
        } else {
            aiAnalysisResult = "Yapay zeka analizi başarısız oldu veya yüz hatları tam algılanamadı.";
        }
      });
      // Gösterilen Dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.grey.shade900,
          title: const Text('AI Renk Analizi', style: TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Text(aiAnalysisResult, style: const TextStyle(color: Colors.white70)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kapat', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }
  }

  MakeupProduct? getCurrentColor() {
    try {
      return appliedMakeup.firstWhere((m) => m.category == selectedCategory);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;
    final currentCat = categories.firstWhere((c) => c['id'] == selectedCategory);
    final currentList = colorPalettes[selectedCategory] ?? [];
    final currentColor = getCurrentColor();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Column(
            children: [
              // Header
              Container(
                color: Colors.black,
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: isMobile ? 8 : 16),
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Logo(variant: 'light', size: 'md', onClick: () => widget.onNavigate('home')),
                      if (!isMobile)
                        Row(
                          children: [
                            IconButton(icon: const Icon(Icons.share, color: Colors.white, size: 20), onPressed: () {}),
                            IconButton(icon: const Icon(Icons.download, color: Colors.white, size: 20), onPressed: () {}),
                            IconButton(icon: const Icon(Icons.refresh, color: Colors.white, size: 20), onPressed: () => setState(() => appliedMakeup.clear())),
                            IconButton(icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white, size: 20), onPressed: () => widget.onNavigate('cart')),
                            const SizedBox(width: 12),
                            ElevatedButton(
                              onPressed: () => widget.onNavigate('products'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              ),
                              child: const Text('Mağaza'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: isLoadingAnalysis ? null : _runAiColorAnalysis,
                              icon: isLoadingAnalysis ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue)) : const Icon(Icons.psychology, size: 18),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade900,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              ),
                              label: const Text('AI Renk Analizi'),
                            ),
                          ],
                        )
                      else
                        Row(
                          children: [
                            IconButton(icon: const Icon(Icons.refresh, color: Colors.white, size: 20), onPressed: () => setState(() => appliedMakeup.clear())),
                            IconButton(icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white, size: 20), onPressed: () => widget.onNavigate('cart')),
                          ],
                        ),
                    ],
                  ),
                ),
              ),

              // Main Area
              Expanded(
                child: Flex(
                  direction: isMobile ? Axis.vertical : Axis.horizontal,
                  children: [
                    // Left: 3D Model
                    Expanded(
                      flex: isMobile ? 3 : 1,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFF111827), Colors.black],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 500, maxHeight: 650),
                            margin: EdgeInsets.all(isMobile ? 12 : 32),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(color: Colors.white.withOpacity(0.1)),
                              gradient: LinearGradient(
                                colors: [Colors.grey.shade900, Colors.black],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 30),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(32),
                              child: Stack(
                                children: [
                                 if (currentObjPath != null)
                                    Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Cube(
                                          interactive: true,
                                          onSceneCreated: (Scene scene) {
                                            _modelScene = scene;
                                            scene.camera.zoom = 5.0;
                                            scene.world.add(Object(
                                              fileName: currentObjPath!,
                                              isAsset: false,
                                              lighting: true,
                                              scale: Vector3(4.5, 4.5, 4.5),
                                              position: Vector3(1.5, -1.5, 0.0),
                                              rotation: Vector3(0.0, 180.0, 0.0),
                                            ));
                                          },
                                        ),
                                        if (isLoadingMakeup)
                                          Container(
                                            color: Colors.black.withOpacity(0.5),
                                            child: const Center(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  CircularProgressIndicator(color: Colors.white),
                                                  SizedBox(height: 16),
                                                  Text("Makyaj Uygulanıyor...", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  
                                  Positioned(
                                    top: 20, right: 20,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(0.6),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: Colors.white12),
                                      ),
                                      child: const Text('3D Görünüm', style: TextStyle(color: Colors.white54, fontSize: 10)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Right: Sidebar
                    Container(
                      width: isMobile ? double.infinity : 400,
                      height: isMobile ? MediaQuery.of(context).size.height * 0.45 : null,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F1115),
                        border: Border(
                          left: BorderSide(color: isMobile ? Colors.transparent : const Color(0xFF1F2937)),
                          top: BorderSide(color: isMobile ? const Color(0xFF1F2937) : Colors.transparent),
                        ),
                      ),
                      child: Column(
                        children: [
                          // Category Selector
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: Color(0xFF1F2937))),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('KATEGORİ', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                                    Icon(currentCat['icon'], color: Colors.grey, size: 20),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                GridView.builder(
                                  shrinkWrap: true,
                                  itemCount: categories.length,
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,
                                    childAspectRatio: 1.4,
                                    crossAxisSpacing: 8,
                                    mainAxisSpacing: 8,
                                  ),
                                  itemBuilder: (context, index) {
                                    final cat = categories[index];
                                    final isSelected = selectedCategory == cat['id'];
                                    return GestureDetector(
                                      onTap: () => setState(() => selectedCategory = cat['id']),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: isSelected ? Colors.white : Colors.transparent,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: isSelected ? Colors.transparent : Colors.grey.shade800),
                                        ),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(cat['icon'], color: isSelected ? Colors.black : Colors.grey, size: 20),
                                            const SizedBox(height: 4),
                                            Text(
                                              cat['label'],
                                              style: TextStyle(
                                                color: isSelected ? Colors.black : Colors.grey,
                                                fontSize: 11,
                                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),

                          // Color Palette
                          Expanded(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(currentCat['name'], style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'Serif')),
                                      Text('${currentList.length} ton', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  GridView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: currentList.length,
                                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: isMobile ? 5 : 6,
                                      crossAxisSpacing: 8,
                                      mainAxisSpacing: 8,
                                    ),
                                    itemBuilder: (context, index) {
                                      final item = currentList[index];
                                      final isSelected = currentColor?.code == item.code;
                                      return GestureDetector(
                                        onTap: () => applyColor(item),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: hexToColor(item.color),
                                            borderRadius: BorderRadius.circular(8),
                                            border: isSelected ? Border.all(color: Colors.white, width: 2) : Border.all(color: Colors.white12),
                                            boxShadow: isSelected ? [const BoxShadow(color: Colors.white24, blurRadius: 8)] : null,
                                          ),
                                          child: isSelected 
                                            ? Center(
                                                child: Container(
                                                  width: 20, 
                                                  height: 20, 
                                                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                                  child: Center(
                                                    child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.black, shape: BoxShape.circle)),
                                                  ),
                                                ),
                                              ) 
                                            : null,
                                        ),
                                      );
                                    },
                                  ),

                                  // Selected Details
                                  if (currentColor != null) ...[
                                    const SizedBox(height: 32),
                                    Container(
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.05),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('SEÇİLEN TON', style: TextStyle(color: Colors.grey, fontSize: 10, letterSpacing: 1.2)),
                                          const SizedBox(height: 16),
                                          Row(
                                            children: [
                                              Container(
                                                width: 48, height: 48,
                                                decoration: BoxDecoration(
                                                  color: hexToColor(currentColor.color),
                                                  borderRadius: BorderRadius.circular(12),
                                                  border: Border.all(color: Colors.white24),
                                                ),
                                              ),
                                              const SizedBox(width: 16),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(currentColor.name, style: const TextStyle(color: Colors.white, fontSize: 16)),
                                                    Text(currentColor.code, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 20),
                                          SizedBox(
                                            width: double.infinity,
                                            child: ElevatedButton.icon(
                                              onPressed: () {
                                                setState(() => cartNotification = true);
                                                Future.delayed(const Duration(seconds: 2), () {
                                                  if(mounted) setState(() => cartNotification = false);
                                                });
                                              },
                                              icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                                              label: const Text('Sepete Ekle'),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.white,
                                                foregroundColor: Colors.black,
                                                padding: const EdgeInsets.symmetric(vertical: 16),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          if (cartNotification)
            Positioned(
              top: 100,
              right: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 20)],
                ),
                child: Row(
                  children: const [
                    Icon(Icons.check_circle, color: Colors.green),
                    SizedBox(width: 12),
                    Text('Sepete eklendi', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomNav(currentScreen: 'virtualmakeup', onNavigate: widget.onNavigate),
      floatingActionButton: const AIBotAction(),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}

class ColorItem {
  final String color;
  final String name;
  final String code;
  final String hexColor;
  final String brand;
  final String price;

  ColorItem({
    required this.color,
    required this.name,
    required this.code,
    required this.hexColor,
    required this.brand,
    required this.price,
  });
}

class MakeupProduct {
  final String category;
  final String color;
  final String name;
  final String code;
  final String hexColor;

  MakeupProduct({
    required this.category,
    required this.color,
    required this.name,
    required this.code,
    required this.hexColor,
  });
}
