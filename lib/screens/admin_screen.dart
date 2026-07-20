import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../utils/app_theme.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedFilter = 'all';
  List<dynamic> _complaints = [];
  bool _isLoading = true;

  List<dynamic> get _filteredComplaints {
    if (_selectedFilter == 'all') return _complaints;
    return _complaints.where((c) => c['status'] == _selectedFilter).toList();
  }

  int get _totalComplaints => _complaints.length;
  int get _pendingComplaints =>
      _complaints.where((c) => c['status'] == 'pending').length;
  int get _inProgressComplaints =>
      _complaints.where((c) => c['status'] == 'inProgress').length;
  int get _resolvedComplaints =>
      _complaints.where((c) => c['status'] == 'resolved').length;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    _loadComplaints();
  }

  Future<void> _loadComplaints() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getAllComplaints();
    if (result['success']) {
      setState(() {
        _complaints = result['data'];
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending': return AppTheme.pending;
      case 'inProgress': return AppTheme.inProgress;
      case 'resolved': return AppTheme.resolved;
      case 'rejected': return AppTheme.rejected;
      default: return AppTheme.textGrey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending': return 'Pending';
      case 'inProgress': return 'In Progress';
      case 'resolved': return 'Resolved';
      case 'rejected': return 'Rejected';
      default: return 'Unknown';
    }
  }

  Future<void> _updateStatus(String complaintId, String newStatus) async {
    final result = await ApiService.updateComplaintStatus(
      complaintId: complaintId,
      status: newStatus,
    );

    if (result['success']) {
      setState(() {
        final index = _complaints
            .indexWhere((c) => c['complaint_id'] == complaintId);
        if (index != -1) {
          _complaints[index]['status'] = newStatus;
        }
      });

      await NotificationService.complaintStatusNotification(
        newStatus,
        complaintId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status updated to ${_getStatusText(newStatus)}'),
            backgroundColor: _getStatusColor(newStatus),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  Future<void> _uploadAfterImage(String complaintId) async {
    final ImagePicker picker = ImagePicker();
    final XFile? photo = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (photo != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('After image upload ho rahi hai...'),
            backgroundColor: AppTheme.inProgress,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      final result = await ApiService.uploadAfterImage(
        complaintId: complaintId,
        image: File(photo.path),
      );

      if (result['success']) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ After image upload ho gayi — Complaint resolved!'),
              backgroundColor: AppTheme.resolved,
              behavior: SnackBarBehavior.floating,
            ),
          );
          _loadComplaints();
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Upload failed'),
              backgroundColor: AppTheme.rejected,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 50, 20, 0),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.darkGreen, AppTheme.primaryGreen],
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios,
                          color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text('Admin Panel',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      onPressed: _loadComplaints,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.admin_panel_settings,
                              color: Colors.white, size: 16),
                          SizedBox(width: 6),
                          Text('Admin',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatItem('Total', _totalComplaints.toString(),
                        Icons.list_alt_rounded),
                    _buildStatItem('Pending', _pendingComplaints.toString(),
                        Icons.hourglass_empty_rounded),
                    _buildStatItem('In Progress',
                        _inProgressComplaints.toString(),
                        Icons.autorenew_rounded),
                    _buildStatItem('Resolved', _resolvedComplaints.toString(),
                        Icons.check_circle_outline_rounded),
                  ],
                ),
                const SizedBox(height: 16),
                TabBar(
                  controller: _tabController,
                  indicatorColor: Colors.white,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white60,
                  tabs: const [
                    Tab(text: 'Complaints'),
                    Tab(text: 'Analytics'),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                child: CircularProgressIndicator(
                    color: AppTheme.primaryGreen))
                : TabBarView(
              controller: _tabController,
              children: [
                _buildComplaintsTab(),
                _buildAnalyticsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.white70)),
      ],
    );
  }

  Widget _buildComplaintsTab() {
    return Column(
      children: [
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _buildFilterChip('all', 'All'),
              _buildFilterChip('pending', 'Pending'),
              _buildFilterChip('inProgress', 'In Progress'),
              _buildFilterChip('resolved', 'Resolved'),
              _buildFilterChip('rejected', 'Rejected'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _filteredComplaints.isEmpty
              ? const Center(
              child: Text('Koi complaint nahi',
                  style: TextStyle(color: AppTheme.textGrey)))
              : RefreshIndicator(
            onRefresh: _loadComplaints,
            color: AppTheme.primaryGreen,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _filteredComplaints.length,
              itemBuilder: (context, index) {
                return _buildAdminComplaintCard(
                    _filteredComplaints[index]);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyticsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          _buildAnalyticsCard(
            'Resolution Rate',
            _totalComplaints > 0
                ? '${((_resolvedComplaints / _totalComplaints) * 100).toStringAsFixed(0)}%'
                : '0%',
            'Complaints resolved so far',
            Icons.check_circle_outline,
            AppTheme.resolved,
          ),
          const SizedBox(height: 12),
          _buildAnalyticsCard(
            'Pending Rate',
            _totalComplaints > 0
                ? '${((_pendingComplaints / _totalComplaints) * 100).toStringAsFixed(0)}%'
                : '0%',
            'Complaints awaiting action',
            Icons.hourglass_empty_rounded,
            AppTheme.pending,
          ),
          const SizedBox(height: 20),
          const Text('Complaint Stats',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark)),
          const SizedBox(height: 12),
          _buildWasteTypeCard('Total', _totalComplaints, AppTheme.primaryGreen),
          _buildWasteTypeCard('Pending', _pendingComplaints, AppTheme.pending),
          _buildWasteTypeCard('In Progress', _inProgressComplaints, AppTheme.inProgress),
          _buildWasteTypeCard('Resolved', _resolvedComplaints, AppTheme.resolved),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.psychology_outlined,
                          color: AppTheme.primaryGreen, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Text('AI Detection Stats',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark)),
                  ],
                ),
                const SizedBox(height: 16),
                _buildAiStat('Total Images Processed', _totalComplaints.toString()),
                _buildAiStat('Detection Status', 'Active'),
                _buildAiStat('Model', 'YOLOv8 + OpenCV'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminComplaintCard(dynamic complaint) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(complaint['complaint_id'] ?? 'N/A',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppTheme.textDark)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(complaint['status'] ?? 'pending')
                            .withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _getStatusText(complaint['status'] ?? 'pending'),
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _getStatusColor(
                                complaint['status'] ?? 'pending')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.person_outline,
                        size: 14, color: AppTheme.textGrey),
                    const SizedBox(width: 6),
                    Text(complaint['user_name'] ?? 'N/A',
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textGrey)),
                    const SizedBox(width: 16),
                    const Icon(Icons.access_time,
                        size: 14, color: AppTheme.textGrey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        complaint['created_at'] ?? '',
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textGrey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 14, color: AppTheme.primaryGreen),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        complaint['address'] ?? 'N/A',
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.textDark),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  complaint['description'] ?? '',
                  style: const TextStyle(fontSize: 13, color: AppTheme.textGrey),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (complaint['ai_label'] != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.psychology_outlined,
                            size: 14, color: AppTheme.primaryGreen),
                        const SizedBox(width: 6),
                        Text(
                          'AI: ${complaint['ai_label']} — ${complaint['ai_confidence']} confidence',
                          style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.primaryGreen,
                              fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],

                // Before/After images
                if (complaint['image_path'] != null ||
                    complaint['after_image_path'] != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (complaint['image_path'] != null)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Before',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textGrey)),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: complaint['image_path'],
                                  height: 100,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    height: 100,
                                    color: AppTheme.background,
                                    child: const Center(
                                      child: CircularProgressIndicator(
                                          color: AppTheme.primaryGreen,
                                          strokeWidth: 2),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      Container(
                                        height: 100,
                                        color: AppTheme.background,
                                        child: const Center(
                                          child: Icon(Icons.image_outlined,
                                              color: AppTheme.textGrey),
                                        ),
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (complaint['image_path'] != null &&
                          complaint['after_image_path'] != null)
                        const SizedBox(width: 8),
                      if (complaint['after_image_path'] != null)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('After',
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.resolved)),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: complaint['after_image_path'],
                                  height: 100,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    height: 100,
                                    color: AppTheme.resolved.withOpacity(0.1),
                                    child: const Center(
                                      child: CircularProgressIndicator(
                                          color: AppTheme.resolved,
                                          strokeWidth: 2),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      Container(
                                        height: 100,
                                        color: AppTheme.resolved.withOpacity(0.1),
                                        child: const Center(
                                          child: Icon(Icons.check_circle_outline,
                                              color: AppTheme.resolved),
                                        ),
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Action buttons
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                if (complaint['status'] == 'pending') ...[
                  Expanded(
                    child: _buildActionButton(
                      'In Progress',
                      Icons.autorenew_rounded,
                      AppTheme.inProgress,
                          () => _updateStatus(
                          complaint['complaint_id'], 'inProgress'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildActionButton(
                      'Reject',
                      Icons.cancel_outlined,
                      AppTheme.rejected,
                          () => _updateStatus(
                          complaint['complaint_id'], 'rejected'),
                    ),
                  ),
                ] else if (complaint['status'] == 'inProgress') ...[
                  Expanded(
                    child: _buildActionButton(
                      'Resolved',
                      Icons.check_circle_outline,
                      AppTheme.resolved,
                          () => _updateStatus(
                          complaint['complaint_id'], 'resolved'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildActionButton(
                      'After Image',
                      Icons.add_a_photo_outlined,
                      AppTheme.primaryGreen,
                          () => _uploadAfterImage(complaint['complaint_id']),
                    ),
                  ),
                ] else ...[
                  Expanded(
                    child: Center(
                      child: Text(
                        complaint['status'] == 'resolved'
                            ? '✅ Complaint Resolved'
                            : '❌ Complaint Rejected',
                        style: TextStyle(
                            fontSize: 13,
                            color: _getStatusColor(
                                complaint['status'] ?? 'pending'),
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = value),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryGreen : AppTheme.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isSelected ? AppTheme.primaryGreen : AppTheme.divider),
        ),
        child: Text(
          label,
          style: TextStyle(
              color: isSelected ? Colors.white : AppTheme.textGrey,
              fontWeight:
              isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 13),
        ),
      ),
    );
  }

  Widget _buildAnalyticsCard(String title, String value, String subtitle,
      IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14, color: AppTheme.textGrey)),
                Text(value,
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: color)),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textGrey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWasteTypeCard(String type, int count, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
              width: 12,
              height: 12,
              decoration:
              BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 12),
          Expanded(
              child: Text(type,
                  style: const TextStyle(
                      fontSize: 14, color: AppTheme.textDark))),
          Text('$count',
              style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textGrey,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildAiStat(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 14, color: AppTheme.textGrey)),
          Text(value,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark)),
        ],
      ),
    );
  }
}