import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../utils/app_theme.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  File? _selectedImage;
  Position? _currentPosition;
  String _currentAddress = 'Location fetch ho rahi hai...';
  bool _isLoadingLocation = false;
  bool _isSubmitting = false;
  bool _isDetecting = false;
  Map<String, dynamic>? _detectionResult;
  final _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _currentAddress = 'Location permission denied';
            _isLoadingLocation = false;
          });
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _currentAddress = 'Location permission permanently denied';
          _isLoadingLocation = false;
        });
        return;
      }
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        setState(() {
          _currentPosition = position;
          _currentAddress =
          '${place.street}, ${place.subLocality}, ${place.locality}';
          _isLoadingLocation = false;
        });
      }
    } catch (e) {
      setState(() {
        _currentAddress = 'Location fetch nahi hui';
        _isLoadingLocation = false;
      });
    }
  }

  Future<void> _detectGarbage(File image) async {
    setState(() {
      _isDetecting = true;
      _detectionResult = null;
    });
    try {
      final result = await ApiService.detectGarbage(image);
      setState(() {
        _detectionResult = result;
        _isDetecting = false;
      });
    } catch (e) {
      setState(() => _isDetecting = false);
    }
  }

  Future<void> _pickFromCamera() async {
    var status = await Permission.camera.status;
    if (status.isDenied) status = await Permission.camera.request();
    if (status.isPermanentlyDenied) {
      _showSnackBar('Camera permission permanently denied.', isError: true);
      openAppSettings();
      return;
    }
    if (status.isGranted) {
      try {
        final ImagePicker picker = ImagePicker();
        final XFile? photo = await picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
        );
        if (photo != null) {
          setState(() {
            _selectedImage = File(photo.path);
            _detectionResult = null;
          });
          await _detectGarbage(File(photo.path));
        }
      } catch (e) {
        _showSnackBar('Camera open nahi hua.', isError: true);
      }
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (photo != null) {
        setState(() {
          _selectedImage = File(photo.path);
          _detectionResult = null;
        });
        await _detectGarbage(File(photo.path));
      }
    } catch (e) {
      _showSnackBar('Gallery open nahi hui', isError: true);
    }
  }

  Future<void> _submitComplaint() async {
    if (_selectedImage == null) {
      _showSnackBar('Pehle image select karein', isError: true);
      return;
    }
    if (_descriptionController.text.isEmpty) {
      _showSnackBar('Description likhein', isError: true);
      return;
    }
    if (_currentPosition == null) {
      _showSnackBar('Location fetch ho rahi hai — wait karein',
          isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    final userData = await ApiService.getUserData();
    final result = await ApiService.submitComplaint(
      userId: userData['user_id'],
      userName: userData['name'],
      description: _descriptionController.text.trim(),
      latitude: _currentPosition!.latitude,
      longitude: _currentPosition!.longitude,
      address: _currentAddress,
      image: _selectedImage!,
      aiLabel: _detectionResult?['label'] ?? 'Unknown',
      aiConfidence: _detectionResult?['confidence'] ?? '0%',
    );

    setState(() => _isSubmitting = false);

    if (result['success']) {
      // Notification bhejo
      await NotificationService.complaintSubmittedNotification(
        result['data']['complaint_id'],
      );
      _showSnackBar('Complaint successfully submit ho gayi!');
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) Navigator.pushReplacementNamed(context, '/home');
    } else {
      _showSnackBar(result['message'], isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.rejected : AppTheme.resolved,
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          'Report Garbage',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image picker area
            GestureDetector(
              onTap: _showImagePickerDialog,
              child: Container(
                width: double.infinity,
                height: 220,
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _selectedImage != null
                        ? AppTheme.primaryGreen
                        : AppTheme.divider,
                    width: _selectedImage != null ? 2 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: _selectedImage != null
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(_selectedImage!, fit: BoxFit.cover),
                      Positioned(
                        bottom: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.edit,
                                  color: Colors.white, size: 14),
                              SizedBox(width: 4),
                              Text('Change',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                )
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color:
                        AppTheme.primaryGreen.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add_a_photo_outlined,
                        color: AppTheme.primaryGreen,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Garbage ki photo lo',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textDark)),
                    const SizedBox(height: 6),
                    const Text('Camera ya Gallery se select karein',
                        style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textGrey)),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // AI Detection result
            if (_isDetecting)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text('AI garbage detect kar raha hai...',
                        style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),

            if (_detectionResult != null && !_isDetecting)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: (_detectionResult!['detected'] == true
                      ? AppTheme.resolved
                      : AppTheme.pending)
                      .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (_detectionResult!['detected'] == true
                        ? AppTheme.resolved
                        : AppTheme.pending)
                        .withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _detectionResult!['detected'] == true
                          ? Icons.check_circle_outline
                          : Icons.info_outline,
                      color: _detectionResult!['detected'] == true
                          ? AppTheme.resolved
                          : AppTheme.pending,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Detection: ${_detectionResult!['label']}',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppTheme.textDark),
                          ),
                          Text(
                            'Confidence: ${_detectionResult!['confidence']}',
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textGrey),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // Location card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.inProgress.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.location_on_outlined,
                        color: AppTheme.inProgress, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Current Location',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textGrey)),
                        const SizedBox(height: 4),
                        _isLoadingLocation
                            ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.primaryGreen))
                            : Text(_currentAddress,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textDark)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _getCurrentLocation,
                    icon: const Icon(Icons.refresh,
                        color: AppTheme.primaryGreen),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            const Text('Description',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark)),
            const SizedBox(height: 10),
            TextFormField(
              controller: _descriptionController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText:
                'Garbage ke baare mein batayein — kitna zyada hai, kya type hai...',
                alignLabelWithHint: true,
              ),
            ),

            const SizedBox(height: 30),

            ElevatedButton(
              onPressed: _isSubmitting ? null : _submitComplaint,
              child: _isSubmitting
                  ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
                  : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.send_rounded, size: 20),
                  SizedBox(width: 10),
                  Text('Submit Complaint',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showImagePickerDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Image Select Karein',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      _pickFromCamera();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color:
                            AppTheme.primaryGreen.withOpacity(0.3)),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.camera_alt_outlined,
                              color: AppTheme.primaryGreen, size: 36),
                          SizedBox(height: 10),
                          Text('Camera',
                              style: TextStyle(
                                  color: AppTheme.primaryGreen,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      _pickFromGallery();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        color: AppTheme.inProgress.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color:
                            AppTheme.inProgress.withOpacity(0.3)),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.photo_library_outlined,
                              color: AppTheme.inProgress, size: 36),
                          SizedBox(height: 10),
                          Text('Gallery',
                              style: TextStyle(
                                  color: AppTheme.inProgress,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}