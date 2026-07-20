import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  bool _isLoading = true;
  String _userName = 'User';
  String _userRole = 'user';

  Map<String, dynamic> _stats = {
    'total': 0,
    'pending': 0,
    'inProgress': 0,
    'resolved': 0,
  };

  List<dynamic> _recentComplaints = [];

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final userData = await ApiService.getUserData();
    setState(() {
      _userName = userData['name'] ?? 'User';
      _userRole = userData['role'] ?? 'user';
    });
    final result = await ApiService.getUserComplaints(userData['user_id']);
    if (result['success']) {
      final complaints = result['data'] as List;
      setState(() {
        _recentComplaints = complaints.take(3).toList();
        _stats = {
          'total': complaints.length,
          'pending': complaints.where((c) => c['status'] == 'pending').length,
          'inProgress': complaints.where((c) => c['status'] == 'inProgress').length,
          'resolved': complaints.where((c) => c['status'] == 'resolved').length,
        };
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _openAdminPanel() async {
    if (_userRole == 'admin') {
      Navigator.pushNamed(context, '/admin');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('❌ Sirf admin access kar sakta hai!'),
          backgroundColor: AppTheme.rejected,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending': return AppTheme.pending;
      case 'inProgress': return AppTheme.inProgress;
      case 'resolved': return AppTheme.resolved;
      default: return AppTheme.textGrey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending': return 'Pending';
      case 'inProgress': return 'In Progress';
      case 'resolved': return 'Resolved';
      default: return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: _isLoading
          ? const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryGreen))
          : RefreshIndicator(
        onRefresh: _loadData,
        color: AppTheme.primaryGreen,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 50, 20, 30),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Welcome back! 👋',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 14)),
                            const SizedBox(height: 4),
                            Text(_userName,
                                style: const TextStyle(
                                    color: AppTheme.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold)),
                            if (_userRole == 'admin')
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white24,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text('Admin',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold)),
                              ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () =>
                              Navigator.pushNamed(context, '/profile'),
                          child: const CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.white24,
                            child: Icon(Icons.person,
                                color: AppTheme.white, size: 28),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.search,
                              color: Colors.white70, size: 20),
                          SizedBox(width: 10),
                          Text('Search complaints...',
                              style: TextStyle(
                                  color: Colors.white60, fontSize: 14)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Overview',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildStatCard('Total',
                            _stats['total'].toString(),
                            Icons.list_alt_rounded,
                            AppTheme.primaryGreen),
                        const SizedBox(width: 10),
                        _buildStatCard('Pending',
                            _stats['pending'].toString(),
                            Icons.hourglass_empty_rounded,
                            AppTheme.pending),
                        const SizedBox(width: 10),
                        _buildStatCard('In Progress',
                            _stats['inProgress'].toString(),
                            Icons.autorenew_rounded,
                            AppTheme.inProgress),
                        const SizedBox(width: 10),
                        _buildStatCard('Resolved',
                            _stats['resolved'].toString(),
                            Icons.check_circle_outline_rounded,
                            AppTheme.resolved),
                      ],
                    ),

                    const SizedBox(height: 24),

                    const Text('Quick Actions',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textDark)),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        _buildActionCard(
                          'Report\nGarbage',
                          Icons.add_a_photo_outlined,
                          AppTheme.primaryGreen,
                              () => Navigator.pushNamed(context, '/camera'),
                        ),
                        const SizedBox(width: 12),
                        _buildActionCard(
                          'View\nMap',
                          Icons.map_outlined,
                          AppTheme.inProgress,
                              () => Navigator.pushNamed(context, '/map'),
                        ),
                        const SizedBox(width: 12),
                        _buildActionCard(
                          'My\nComplaints',
                          Icons.format_list_bulleted_rounded,
                          AppTheme.pending,
                              () => Navigator.pushNamed(
                              context, '/complaints'),
                        ),
                        const SizedBox(width: 12),
                        _buildActionCard(
                          'Admin\nPanel',
                          Icons.admin_panel_settings_outlined,
                          _userRole == 'admin'
                              ? AppTheme.rejected
                              : AppTheme.textGrey,
                          _openAdminPanel,
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Recent Complaints',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textDark)),
                        TextButton(
                          onPressed: () => Navigator.pushNamed(
                              context, '/complaints'),
                          child: const Text('See All',
                              style: TextStyle(
                                  color: AppTheme.primaryGreen)),
                        ),
                      ],
                    ),

                    _recentComplaints.isEmpty
                        ? Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Text(
                          'Koi complaint nahi — pehli complaint report karo!',
                          style: TextStyle(
                              color: AppTheme.textGrey,
                              fontSize: 14),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                        : ListView.builder(
                      shrinkWrap: true,
                      physics:
                      const NeverScrollableScrollPhysics(),
                      itemCount: _recentComplaints.length,
                      itemBuilder: (context, index) {
                        return _buildComplaintCard(
                            _recentComplaints[index]);
                      },
                    ),

                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      // Bottom Navigation
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          switch (index) {
            case 0:
              break;
            case 1:
              Navigator.pushNamed(context, '/complaints');
              break;
            case 2:
              Navigator.pushNamed(context, '/map');
              break;
            case 3:
              Navigator.pushNamed(context, '/profile');
              break;
          }
        },
        selectedItemColor: AppTheme.primaryGreen,
        unselectedItemColor: AppTheme.textGrey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home'),
          BottomNavigationBarItem(
              icon: Icon(Icons.list_alt_outlined),
              activeIcon: Icon(Icons.list_alt),
              label: 'Complaints'),
          BottomNavigationBarItem(
              icon: Icon(Icons.map_outlined),
              activeIcon: Icon(Icons.map),
              label: 'Map'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile'),
        ],
      ),

      // FAB — upar aur center mein
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/camera'),
        backgroundColor: AppTheme.primaryGreen,
        icon: const Icon(Icons.add_a_photo, color: Colors.white),
        label: const Text('Report',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color)),
            const SizedBox(height: 2),
            Text(title,
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textGrey),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
      String title, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(title,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: color),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComplaintCard(dynamic complaint) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(14),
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
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.delete_outline_rounded,
                color: AppTheme.primaryGreen, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(complaint['address'] ?? 'Location N/A',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: AppTheme.textDark)),
                const SizedBox(height: 4),
                Text(complaint['created_at'] ?? '',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textGrey)),
              ],
            ),
          ),
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                  color:
                  _getStatusColor(complaint['status'] ?? 'pending')),
            ),
          ),
        ],
      ),
    );
  }
}