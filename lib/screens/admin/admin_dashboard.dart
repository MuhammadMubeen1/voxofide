import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:voxofide/screens/admin/admin_login_screen.dart';
import 'package:voxofide/screens/admin/user_detail_screen.dart';
import 'package:voxofide/screens/admin/add_user_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  List<UserData> _users = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _adminEmail = '';
  int _selectedIndex = 0; // 0 = Home, 1 = Users, 2 = Analytics, 3 = Settings
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  String _dateFilterType = 'All Time'; // All Time, Last 7 Days, Last 30 Days, Last 90 Days, Custom
  List<RecordingAnalytics> _recordings = [];
  bool _isLoadingAnalytics = false;
  
  // Settings state
  Map<String, dynamic> _appSettings = {};
  bool _isLoadingSettings = false;
  bool _maintenanceMode = false;
  bool _allowNewRegistrations = true;
  bool _enableDeepfakeCheck = true;
  int _maxRecordingsPerUser = 100;
  int _maxFileSizeMB = 50;
  int _freeUserMonthlyLimit = 10;
  int _premiumUserMonthlyLimit = 100;
  int _proUserMonthlyLimit = 1000;
  int _trialUserMonthlyLimit = 5;
  String _openaiApiKey = '';
  late TextEditingController _apiKeyController;
  
  // Subscription plan prices (in dollars)
  double _monthlyPrice = 7.99;
  double _yearlyPrice = 59.00;
  double _lifetimePrice = 199.00;

  @override
  void initState() {
    _apiKeyController = TextEditingController();
    super.initState();
    _checkAdminSession();
    _loadUsers();
    _loadAnalytics();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoadingSettings = true;
    });

    try {
      final settingsDoc = await _firestore.collection('admin').doc('settings').get();
      if (settingsDoc.exists && settingsDoc.data() != null) {
        final data = settingsDoc.data()!;
        setState(() {
          _appSettings = data;
          _maintenanceMode = data['maintenanceMode'] as bool? ?? false;
          _allowNewRegistrations = data['allowNewRegistrations'] as bool? ?? true;
          _enableDeepfakeCheck = data['enableDeepfakeCheck'] as bool? ?? true;
          _maxRecordingsPerUser = data['maxRecordingsPerUser'] as int? ?? 100;
          _maxFileSizeMB = data['maxFileSizeMB'] as int? ?? 50;
          _freeUserMonthlyLimit = data['freeUserMonthlyLimit'] as int? ?? 10;
          _premiumUserMonthlyLimit = data['premiumUserMonthlyLimit'] as int? ?? 100;
          _proUserMonthlyLimit = data['proUserMonthlyLimit'] as int? ?? 1000;
          _trialUserMonthlyLimit = data['trialUserMonthlyLimit'] as int? ?? 5;
          _openaiApiKey = data['openaiApiKey'] as String? ?? '';
          _apiKeyController.text = _openaiApiKey;
          _monthlyPrice = (data['monthlyPrice'] as num?)?.toDouble() ?? 7.99;
          _yearlyPrice = (data['yearlyPrice'] as num?)?.toDouble() ?? 59.00;
          _lifetimePrice = (data['lifetimePrice'] as num?)?.toDouble() ?? 199.00;
        });
      }
    } catch (e) {
      debugPrint('Error loading settings: $e');
    } finally {
      setState(() {
        _isLoadingSettings = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    try {
      await _firestore.collection('admin').doc('settings').set({
        'maintenanceMode': _maintenanceMode,
        'allowNewRegistrations': _allowNewRegistrations,
        'enableDeepfakeCheck': _enableDeepfakeCheck,
        'maxRecordingsPerUser': _maxRecordingsPerUser,
        'maxFileSizeMB': _maxFileSizeMB,
        'freeUserMonthlyLimit': _freeUserMonthlyLimit,
        'premiumUserMonthlyLimit': _premiumUserMonthlyLimit,
        'proUserMonthlyLimit': _proUserMonthlyLimit,
        'trialUserMonthlyLimit': _trialUserMonthlyLimit,
        'openaiApiKey': _openaiApiKey,
        'monthlyPrice': _monthlyPrice,
        'yearlyPrice': _yearlyPrice,
        'lifetimePrice': _lifetimePrice,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': _adminEmail,
      }, SetOptions(merge: true));

      // Save API key to SharedPreferences so the app can use it immediately
      if (_openaiApiKey.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('openai_api_key', _openaiApiKey);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving settings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _loadAnalytics() async {
    setState(() {
      _isLoadingAnalytics = true;
    });

    try {
      final audioFilesSnapshot = await _firestore.collection('audiofiles').get();
      List<RecordingAnalytics> recordings = [];

      for (var userDoc in audioFilesSnapshot.docs) {
        final data = userDoc.data();
        final files = data['files'] as List<dynamic>? ?? [];

        for (var fileData in files) {
          final hasAnalysis = fileData['hasAnalysis'] as bool? ?? false;
          if (!hasAnalysis) continue;

          final analysis = fileData['analysis'] as Map<String, dynamic>?;
          if (analysis == null) continue;

          final fileName = fileData['fileName'] as String? ?? 'Unknown';
          final importedAtStr = fileData['importedAt'] as String?;
          DateTime? importedAt;
          if (importedAtStr != null) {
            try {
              importedAt = DateTime.parse(importedAtStr);
            } catch (e) {
              importedAt = DateTime.now();
            }
          } else {
            importedAt = DateTime.now();
          }

          final primaryEmotion = analysis['primary_emotion'] as String? ??
                                 analysis['primaryEmotion'] as String? ??
                                 'Neutral';

          final reliability = analysis['reliability'] as Map<String, dynamic>?;
          final reliabilityLevel = reliability?['level'] as String? ?? 'Medium';

          recordings.add(RecordingAnalytics(
            userId: userDoc.id,
            fileName: fileName,
            emotion: primaryEmotion,
            reliabilityLevel: reliabilityLevel,
            createdAt: importedAt,
          ));
        }
      }

      setState(() {
        _recordings = recordings;
        _isLoadingAnalytics = false;
      });
    } catch (e) {
      debugPrint('Error loading analytics: $e');
      setState(() {
        _isLoadingAnalytics = false;
      });
    }
  }

  Future<void> _checkAdminSession() async {
    final prefs = await SharedPreferences.getInstance();
    final isAdminLoggedIn = prefs.getBool('admin_logged_in') ?? false;
    _adminEmail = prefs.getString('admin_email') ?? '';
    
    if (!isAdminLoggedIn && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
      );
    }
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Get all users from Firestore
      final usersSnapshot = await _firestore.collection('users').get();
      
      List<UserData> users = [];
      
      // Process Firestore users
      for (var doc in usersSnapshot.docs) {
        final data = doc.data();
        users.add(UserData(
          uid: doc.id,
          email: data['email'] as String? ?? 'No email',
          name: data['name'] as String? ?? 'Unknown',
          createdAt: data['createdAt'] != null
              ? (data['createdAt'] as Timestamp).toDate()
              : (data['created_at'] != null
                  ? (data['created_at'] as Timestamp).toDate()
                  : DateTime.now()),
          subscriptionStatus: data['subscriptionStatus'] as String? ?? 'Free',
          subscriptionPlan: data['subscriptionPlan'] as String? ?? 'None',
          subscriptionExpiry: data['subscriptionExpiry'] != null
              ? (data['subscriptionExpiry'] as Timestamp).toDate()
              : null,
        ));
      }
      
      // Sort by creation date (newest first)
      users.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      setState(() {
        _users = users;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading users: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading users: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<UserData> get _filteredUsers {
    if (_searchQuery.isEmpty) {
      return _users;
    }
    final query = _searchQuery.toLowerCase();
    return _users.where((user) {
      return user.name.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query) ||
          user.subscriptionStatus.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _deleteUser(UserData user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: Text('Are you sure you want to delete ${user.name}? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      // Delete from Firestore
      await _firestore.collection('users').doc(user.uid).delete();
      
      // Also delete related data
      try {
        await _firestore.collection('audiofiles').doc(user.uid).delete();
      } catch (e) {
        debugPrint('Error deleting audiofiles: $e');
      }
      
      try {
        await _firestore.collection('notes').doc(user.uid).delete();
      } catch (e) {
        debugPrint('Error deleting notes: $e');
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        _loadUsers();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting user: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Chart data methods
  Map<String, int> get _subscriptionStats {
    final filteredUsers = _filteredUsersByDate;
    final stats = <String, int>{};
    for (var user in filteredUsers) {
      final status = user.subscriptionStatus;
      stats[status] = (stats[status] ?? 0) + 1;
    }
    return stats;
  }

  List<PieChartSectionData> get _subscriptionPieData {
    final stats = _subscriptionStats;
    final filteredUsers = _filteredUsersByDate;
    final total = filteredUsers.length;
    if (total == 0) return [];

    final colors = {
      'Free': Colors.grey,
      'Premium': Colors.orange,
      'Pro': Colors.blue,
      'Trial': Colors.purple,
    };

    return stats.entries.map((entry) {
      final percentage = (entry.value / total * 100);
      return PieChartSectionData(
        value: entry.value.toDouble(),
        title: '${entry.value}\n(${percentage.toStringAsFixed(1)}%)',
        color: colors[entry.key] ?? Colors.grey,
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  List<UserData> get _filteredUsersByDate {
    if (_dateFilterType == 'All Time') {
      return _users;
    }
    
    DateTime startDate;
    final now = DateTime.now();
    
    switch (_dateFilterType) {
      case 'Last 7 Days':
        startDate = now.subtract(const Duration(days: 7));
        break;
      case 'Last 30 Days':
        startDate = now.subtract(const Duration(days: 30));
        break;
      case 'Last 90 Days':
        startDate = now.subtract(const Duration(days: 90));
        break;
      case 'Custom':
        if (_filterStartDate != null && _filterEndDate != null) {
          return _users.where((user) {
            return user.createdAt.isAfter(_filterStartDate!) &&
                   user.createdAt.isBefore(_filterEndDate!.add(const Duration(days: 1)));
          }).toList();
        }
        return _users;
      default:
        return _users;
    }
    
    return _users.where((user) => user.createdAt.isAfter(startDate)).toList();
  }

  List<BarChartGroupData> get _userGrowthData {
    final filteredUsers = _filteredUsersByDate;
    // Group users by month
    final monthlyData = <String, int>{};
    for (var user in filteredUsers) {
      final monthKey = '${user.createdAt.year}-${user.createdAt.month.toString().padLeft(2, '0')}';
      monthlyData[monthKey] = (monthlyData[monthKey] ?? 0) + 1;
    }

    final sortedMonths = monthlyData.keys.toList()..sort();
    return List.generate(sortedMonths.length, (index) {
      final month = sortedMonths[index];
      final count = monthlyData[month]!;
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: count.toDouble(),
            color: const Color(0xFF3B82F6),
            width: 20,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    });
  }

  List<String> get _userGrowthLabels {
    final filteredUsers = _filteredUsersByDate;
    final monthlyData = <String, int>{};
    for (var user in filteredUsers) {
      final monthKey = '${user.createdAt.year}-${user.createdAt.month.toString().padLeft(2, '0')}';
      monthlyData[monthKey] = (monthlyData[monthKey] ?? 0) + 1;
    }
    final sortedMonths = monthlyData.keys.toList()..sort();
    return sortedMonths.map((month) {
      final parts = month.split('-');
      final year = parts[0];
      final monthNum = int.parse(parts[1]);
      final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${monthNames[monthNum - 1]} $year';
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isWideScreen = MediaQuery.of(context).size.width > 800;
    
    return Scaffold(
      key: _scaffoldKey,
      drawer: isWideScreen ? null : _buildDrawer(),
      body: Row(
        children: [
          // Sidebar (only show on wide screens)
          if (isWideScreen) _buildSidebar(),
          // Main content area
          Expanded(
            child: Stack(
              children: [
                _selectedIndex == 0
                    ? _buildHomeTab(isWideScreen)
                    : _selectedIndex == 1
                        ? _buildUsersTab(isWideScreen)
                        : _selectedIndex == 2
                            ? _buildAnalyticsTab(isWideScreen)
                            : _buildSettingsTab(isWideScreen),
                // Floating menu button for mobile
                if (!isWideScreen)
                  Positioned(
                    top: 16,
                    left: 16,
                    child: FloatingActionButton(
                      mini: true,
                      backgroundColor: const Color(0xFF1E3A8A),
                      onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                      child: const Icon(Icons.menu, color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: _buildSidebar(),
    );
  }

  Widget _buildSidebar() {
    final isWideScreen = MediaQuery.of(context).size.width > 800;
    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: const Color(0xFF1E3A8A),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 32),
          // Logo with image
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/app_logo.png',
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: const Color(0xFF3B82F6),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.mic,
                          color: Colors.white,
                          size: 28,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Voxofide',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          // Navigation items
          _buildNavItem(
            icon: Icons.dashboard,
            title: 'Home',
            index: 0,
            isWideScreen: isWideScreen,
          ),
          _buildNavItem(
            icon: Icons.people,
            title: 'Users',
            index: 1,
            isWideScreen: isWideScreen,
          ),
          _buildNavItem(
            icon: Icons.analytics,
            title: 'Analytics',
            index: 2,
            isWideScreen: isWideScreen,
          ),
          _buildNavItem(
            icon: Icons.settings,
            title: 'Settings',
            index: 3,
            isWideScreen: isWideScreen,
          ),
          const Spacer(),
          // Admin info and logout
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                if (_adminEmail.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Row(
                      children: [
                        const Icon(Icons.person, color: Colors.white70, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _adminEmail,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                InkWell(
                  onTap: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('admin_logged_in', false);
                    await prefs.remove('admin_email');
                    if (mounted) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.logout, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Logout',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String title,
    required int index,
    required bool isWideScreen,
  }) {
    final isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
        // Close drawer on mobile after selection
        if (!isWideScreen) {
          Navigator.of(context).pop();
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF3B82F6) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 24,
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTab(bool isWideScreen) {
    final filteredUsers = _filteredUsersByDate;
    final stats = _subscriptionStats;
    final totalUsers = filteredUsers.length;
    final paidUsers = filteredUsers.where((u) => 
      u.subscriptionStatus == 'Premium' || u.subscriptionStatus == 'Pro'
    ).length;
    final subscribedUsers = filteredUsers.where((u) => 
      u.subscriptionStatus != 'Free' && u.subscriptionStatus != 'Trial'
    ).length;
    final freeUsers = filteredUsers.where((u) => u.subscriptionStatus == 'Free').length;
    final trialUsers = filteredUsers.where((u) => u.subscriptionStatus == 'Trial').length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with refresh and filters
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Dashboard Overview',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              Row(
                children: [
                  // Date filter dropdown
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: DropdownButton<String>(
                      value: _dateFilterType,
                      underline: const SizedBox(),
                      items: ['All Time', 'Last 7 Days', 'Last 30 Days', 'Last 90 Days', 'Custom']
                          .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _dateFilterType = value;
                            if (value != 'Custom') {
                              _filterStartDate = null;
                              _filterEndDate = null;
                            }
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (_dateFilterType == 'Custom')
                    Row(
                      children: [
                        InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _filterStartDate ?? DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now(),
                            );
                            if (date != null) {
                              setState(() {
                                _filterStartDate = date;
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: Text(
                              _filterStartDate != null
                                  ? 'From: ${_filterStartDate!.day}/${_filterStartDate!.month}/${_filterStartDate!.year}'
                                  : 'From Date',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _filterEndDate ?? DateTime.now(),
                              firstDate: _filterStartDate ?? DateTime(2020),
                              lastDate: DateTime.now(),
                            );
                            if (date != null) {
                              setState(() {
                                _filterEndDate = date;
                              });
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: Text(
                              _filterEndDate != null
                                  ? 'To: ${_filterEndDate!.day}/${_filterEndDate!.month}/${_filterEndDate!.year}'
                                  : 'To Date',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _loadUsers,
                    tooltip: 'Refresh',
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),
          // Stats Cards
          if (isWideScreen)
            Row(
              children: [
                Expanded(child: _StatCard(title: 'Total Users', value: totalUsers.toString(), icon: Icons.people, color: Colors.blue)),
                const SizedBox(width: 16),
                Expanded(child: _StatCard(title: 'Paid Users', value: paidUsers.toString(), icon: Icons.star, color: Colors.orange)),
                const SizedBox(width: 16),
                Expanded(child: _StatCard(title: 'Free Users', value: freeUsers.toString(), icon: Icons.person_outline, color: Colors.grey)),
                const SizedBox(width: 16),
                Expanded(child: _StatCard(title: 'Trial Users', value: trialUsers.toString(), icon: Icons.access_time, color: Colors.purple)),
              ],
            )
          else
            Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _StatCard(title: 'Total Users', value: totalUsers.toString(), icon: Icons.people, color: Colors.blue)),
                    const SizedBox(width: 16),
                    Expanded(child: _StatCard(title: 'Subscribed', value: subscribedUsers.toString(), icon: Icons.star, color: Colors.orange)),
                  ],
                ),
                const SizedBox(height: 16),
                _StatCard(title: 'Free Users', value: freeUsers.toString(), icon: Icons.person_outline, color: Colors.grey),
              ],
            ),

          const SizedBox(height: 32),

          // Subscription Distribution Pie Chart
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey[200]!),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Subscription Distribution',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_subscriptionPieData.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(40.0),
                        child: Text('No data available'),
                      ),
                    )
                  else
                    SizedBox(
                      height: 250,
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: PieChart(
                              PieChartData(
                                sections: _subscriptionPieData,
                                sectionsSpace: 2,
                                centerSpaceRadius: 40,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: stats.entries.map((entry) {
                                final colors = {
                                  'Free': Colors.grey,
                                  'Premium': Colors.orange,
                                  'Pro': Colors.blue,
                                  'Trial': Colors.purple,
                                };
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 16,
                                        height: 16,
                                        decoration: BoxDecoration(
                                          color: colors[entry.key] ?? Colors.grey,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${entry.key}: ${entry.value}',
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // User Growth Chart
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey[200]!),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'User Growth Over Time',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_userGrowthData.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(40.0),
                        child: Column(
                          children: [
                            Icon(Icons.bar_chart, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'No data available',
                              style: TextStyle(color: Colors.grey[600], fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: 300,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: _userGrowthData.isEmpty
                              ? 10
                              : (_userGrowthData.map((e) => e.barRods.first.toY).reduce((a, b) => a > b ? a : b) * 1.2).ceilToDouble(),
                          barTouchData: BarTouchData(
                            enabled: true,
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (_) => const Color(0xFF3B82F6),
                              tooltipRoundedRadius: 8,
                              tooltipPadding: const EdgeInsets.all(8),
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                final labels = _userGrowthLabels;
                                if (groupIndex < labels.length) {
                                  return BarTooltipItem(
                                    '${labels[groupIndex]}\n${rod.toY.toInt()} users',
                                    const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  );
                                }
                                return BarTooltipItem(
                                  '${rod.toY.toInt()} users',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                                getTitlesWidget: (value, meta) {
                                  final labels = _userGrowthLabels;
                                  if (value.toInt() < labels.length) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: Text(
                                        labels[value.toInt()],
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey[700],
                                          fontWeight: FontWeight.w500,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    );
                                  }
                                  return const Text('');
                                },
                                interval: 1,
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 50,
                                getTitlesWidget: (value, meta) {
                                  return Text(
                                    value.toInt().toString(),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[700],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  );
                                },
                                interval: 1,
                              ),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            horizontalInterval: 1,
                            getDrawingHorizontalLine: (value) {
                              return FlLine(
                                color: Colors.grey[200]!,
                                strokeWidth: 1,
                                dashArray: [5, 5],
                              );
                            },
                          ),
                          borderData: FlBorderData(
                            show: true,
                            border: Border(
                              bottom: BorderSide(color: Colors.grey[300]!, width: 1),
                              left: BorderSide(color: Colors.grey[300]!, width: 1),
                            ),
                          ),
                          barGroups: _userGrowthData,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab(bool isWideScreen) {
    final totalRecordings = _recordings.length;
    final emotionStats = <String, int>{};
    final reliabilityStats = <String, int>{};
    final recordingsByUser = <String, int>{};

    for (var recording in _recordings) {
      emotionStats[recording.emotion] = (emotionStats[recording.emotion] ?? 0) + 1;
      reliabilityStats[recording.reliabilityLevel] = (reliabilityStats[recording.reliabilityLevel] ?? 0) + 1;
      recordingsByUser[recording.userId] = (recordingsByUser[recording.userId] ?? 0) + 1;
    }

    // Get top 5 users by recordings
    final topUsers = recordingsByUser.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top5Users = topUsers.take(5).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Analytics & Insights',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _loadAnalytics,
                    tooltip: 'Refresh',
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Stats Cards
          if (isWideScreen)
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Total Recordings',
                    value: totalRecordings.toString(),
                    icon: Icons.mic,
                    color: const Color(0xFF3B82F6),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _StatCard(
                    title: 'Unique Users',
                    value: recordingsByUser.length.toString(),
                    icon: Icons.people,
                    color: const Color(0xFF10B981),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _StatCard(
                    title: 'Avg per User',
                    value: recordingsByUser.isEmpty
                        ? '0'
                        : (totalRecordings / recordingsByUser.length).toStringAsFixed(1),
                    icon: Icons.trending_up,
                    color: const Color(0xFFF59E0B),
                  ),
                ),
              ],
            )
          else
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Total Recordings',
                        value: totalRecordings.toString(),
                        icon: Icons.mic,
                        color: const Color(0xFF3B82F6),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _StatCard(
                        title: 'Unique Users',
                        value: recordingsByUser.length.toString(),
                        icon: Icons.people,
                        color: const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _StatCard(
                  title: 'Avg per User',
                  value: recordingsByUser.isEmpty
                      ? '0'
                      : (totalRecordings / recordingsByUser.length).toStringAsFixed(1),
                  icon: Icons.trending_up,
                  color: const Color(0xFFF59E0B),
                ),
              ],
            ),

          const SizedBox(height: 32),

          // Charts Row
          if (isWideScreen)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildEmotionChart(emotionStats, totalRecordings),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildReliabilityChart(reliabilityStats, totalRecordings),
                ),
              ],
            )
          else
            Column(
              children: [
                _buildEmotionChart(emotionStats, totalRecordings),
                const SizedBox(height: 16),
                _buildReliabilityChart(reliabilityStats, totalRecordings),
              ],
            ),

          const SizedBox(height: 32),

          // Recordings Over Time
          _buildRecordingsOverTimeChart(),

          const SizedBox(height: 32),

          // Top Users
          _buildTopUsersCard(top5Users),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildEmotionChart(Map<String, int> stats, int total) {
    if (total == 0) {
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey[200]!),
        ),
        child: const Padding(
          padding: EdgeInsets.all(40.0),
          child: Center(child: Text('No emotion data available')),
        ),
      );
    }

    final pieData = stats.entries.map((entry) {
      final percentage = (entry.value / total * 100);
      final colors = {
        'Happy': Colors.green,
        'Sad': Colors.blue,
        'Angry': Colors.red,
        'Neutral': Colors.grey,
        'Stressed': Colors.orange,
        'Calm': Colors.teal,
      };
      return PieChartSectionData(
        value: entry.value.toDouble(),
        title: '${entry.value}\n(${percentage.toStringAsFixed(1)}%)',
        color: colors[entry.key] ?? Colors.purple,
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Emotion Distribution',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 250,
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: PieChart(
                      PieChartData(
                        sections: pieData,
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: stats.entries.map((entry) {
                        final colors = {
                          'Happy': Colors.green,
                          'Sad': Colors.blue,
                          'Angry': Colors.red,
                          'Neutral': Colors.grey,
                          'Stressed': Colors.orange,
                          'Calm': Colors.teal,
                        };
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: Row(
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: colors[entry.key] ?? Colors.purple,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${entry.key}: ${entry.value}',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReliabilityChart(Map<String, int> stats, int total) {
    if (total == 0) {
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey[200]!),
        ),
        child: const Padding(
          padding: EdgeInsets.all(40.0),
          child: Center(child: Text('No reliability data available')),
        ),
      );
    }

    final pieData = stats.entries.map((entry) {
      final percentage = (entry.value / total * 100);
      final colors = {
        'High': Colors.green,
        'Medium': Colors.orange,
        'Low': Colors.red,
      };
      return PieChartSectionData(
        value: entry.value.toDouble(),
        title: '${entry.value}\n(${percentage.toStringAsFixed(1)}%)',
        color: colors[entry.key] ?? Colors.grey,
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Reliability Distribution',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 250,
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: PieChart(
                      PieChartData(
                        sections: pieData,
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: stats.entries.map((entry) {
                        final colors = {
                          'High': Colors.green,
                          'Medium': Colors.orange,
                          'Low': Colors.red,
                        };
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: Row(
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: colors[entry.key] ?? Colors.grey,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${entry.key}: ${entry.value}',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordingsOverTimeChart() {
    final monthlyData = <String, int>{};
    for (var recording in _recordings) {
      final monthKey = '${recording.createdAt.year}-${recording.createdAt.month.toString().padLeft(2, '0')}';
      monthlyData[monthKey] = (monthlyData[monthKey] ?? 0) + 1;
    }

    final sortedMonths = monthlyData.keys.toList()..sort();
    final barData = List.generate(sortedMonths.length, (index) {
      final month = sortedMonths[index];
      final count = monthlyData[month]!;
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: count.toDouble(),
            color: const Color(0xFF8B5CF6),
            width: 20,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    });

    final labels = sortedMonths.map((month) {
      final parts = month.split('-');
      final year = parts[0];
      final monthNum = int.parse(parts[1]);
      final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${monthNames[monthNum - 1]} $year';
    }).toList();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recordings Over Time',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 24),
            if (barData.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40.0),
                  child: Text('No data available'),
                ),
              )
            else
              SizedBox(
                height: 300,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: barData.isEmpty
                        ? 10
                        : (barData.map((e) => e.barRods.first.toY).reduce((a, b) => a > b ? a : b) * 1.2).ceilToDouble(),
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => const Color(0xFF8B5CF6),
                        tooltipRoundedRadius: 8,
                        tooltipPadding: const EdgeInsets.all(8),
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          if (groupIndex < labels.length) {
                            return BarTooltipItem(
                              '${labels[groupIndex]}\n${rod.toY.toInt()} recordings',
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            );
                          }
                          return BarTooltipItem(
                            '${rod.toY.toInt()} recordings',
                            const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          getTitlesWidget: (value, meta) {
                            if (value.toInt() < labels.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  labels[value.toInt()],
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[700],
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              );
                            }
                            return const Text('');
                          },
                          interval: 1,
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 50,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              value.toInt().toString(),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[700],
                                fontWeight: FontWeight.w500,
                              ),
                            );
                          },
                          interval: 1,
                        ),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 1,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color: Colors.grey[200]!,
                          strokeWidth: 1,
                          dashArray: [5, 5],
                        );
                      },
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: Border(
                        bottom: BorderSide(color: Colors.grey[300]!, width: 1),
                        left: BorderSide(color: Colors.grey[300]!, width: 1),
                      ),
                    ),
                    barGroups: barData,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopUsersCard(List<MapEntry<String, int>> topUsers) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Top Users by Recordings',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 24),
            if (topUsers.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40.0),
                  child: Text('No user data available'),
                ),
              )
            else
              ...topUsers.asMap().entries.map((entry) {
                final index = entry.key;
                final userEntry = entry.value;
                final user = _users.firstWhere(
                  (u) => u.uid == userEntry.key,
                  orElse: () => UserData(
                    uid: userEntry.key,
                    email: 'Unknown',
                    name: 'Unknown User',
                    createdAt: DateTime.now(),
                    subscriptionStatus: 'Free',
                    subscriptionPlan: 'None',
                  ),
                );
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: index < 3 ? Colors.amber.withOpacity(0.1) : Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: index < 3 ? Colors.amber.withOpacity(0.3) : Colors.grey[200]!,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: index < 3 ? Colors.amber : Colors.grey[300],
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: index < 3 ? Colors.white : Colors.grey[700],
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              user.email,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF3B82F6).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${userEntry.value} recordings',
                          style: const TextStyle(
                            color: Color(0xFF3B82F6),
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab(bool isWideScreen) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'App Settings',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _loadSettings,
                    tooltip: 'Refresh',
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _isLoadingSettings ? null : _saveSettings,
                    icon: _isLoadingSettings
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.save),
                    label: const Text('Save Settings'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 32),

          if (_isLoadingSettings)
            const Center(child: CircularProgressIndicator())
          else
            Column(
              children: [
                // System Settings
                _buildSettingsSection(
                  title: 'System Settings',
                  icon: Icons.settings,
                  children: [
                    _buildSwitchTile(
                      title: 'Maintenance Mode',
                      subtitle: 'Disable app access for all users except admins',
                      value: _maintenanceMode,
                      onChanged: (value) {
                        setState(() {
                          _maintenanceMode = value;
                        });
                      },
                      icon: Icons.build,
                      color: Colors.orange,
                    ),
                    _buildSwitchTile(
                      title: 'Allow New Registrations',
                      subtitle: 'Enable or disable new user sign-ups',
                      value: _allowNewRegistrations,
                      onChanged: (value) {
                        setState(() {
                          _allowNewRegistrations = value;
                        });
                      },
                      icon: Icons.person_add,
                      color: Colors.blue,
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Feature Settings
                _buildSettingsSection(
                  title: 'Feature Settings',
                  icon: Icons.toggle_on,
                  children: [
                    _buildSwitchTile(
                      title: 'Enable Deepfake Check',
                      subtitle: 'Automatically check for synthetic voices in recordings',
                      value: _enableDeepfakeCheck,
                      onChanged: (value) {
                        setState(() {
                          _enableDeepfakeCheck = value;
                        });
                      },
                      icon: Icons.security,
                      color: Colors.purple,
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Limits & Quotas
                _buildSettingsSection(
                  title: 'Limits & Quotas',
                  icon: Icons.light,
                  children: [
                    _buildNumberInputTile(
                      title: 'Max Recordings Per User',
                      subtitle: 'Maximum number of recordings a user can have',
                      value: _maxRecordingsPerUser,
                      icon: Icons.library_music,
                      color: Colors.teal,
                      min: 1,
                      max: 1000,
                      onChanged: (value) {
                        setState(() {
                          _maxRecordingsPerUser = value;
                        });
                      },
                    ),
                    _buildNumberInputTile(
                      title: 'Max File Size (MB)',
                      subtitle: 'Maximum file size for audio uploads in megabytes',
                      value: _maxFileSizeMB,
                      icon: Icons.storage,
                      color: Colors.indigo,
                      min: 1,
                      max: 500,
                      onChanged: (value) {
                        setState(() {
                          _maxFileSizeMB = value;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Monthly Limits by Subscription Plan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildNumberInputTile(
                      title: 'Free Plan Monthly Limit',
                      subtitle: 'Maximum recordings per month for Free users',
                      value: _freeUserMonthlyLimit,
                      icon: Icons.person_outline,
                      color: Colors.grey,
                      min: 1,
                      max: 1000,
                      onChanged: (value) {
                        setState(() {
                          _freeUserMonthlyLimit = value;
                        });
                      },
                    ),
                    _buildNumberInputTile(
                      title: 'Premium Plan Monthly Limit',
                      subtitle: 'Maximum recordings per month for Premium users',
                      value: _premiumUserMonthlyLimit,
                      icon: Icons.star,
                      color: Colors.orange,
                      min: 1,
                      max: 10000,
                      onChanged: (value) {
                        setState(() {
                          _premiumUserMonthlyLimit = value;
                        });
                      },
                    ),
                    _buildNumberInputTile(
                      title: 'Pro Plan Monthly Limit',
                      subtitle: 'Maximum recordings per month for Pro users',
                      value: _proUserMonthlyLimit,
                      icon: Icons.workspace_premium,
                      color: Colors.blue,
                      min: 1,
                      max: 100000,
                      onChanged: (value) {
                        setState(() {
                          _proUserMonthlyLimit = value;
                        });
                      },
                    ),
                    _buildNumberInputTile(
                      title: 'Trial Plan Monthly Limit',
                      subtitle: 'Maximum recordings per month for Trial users',
                      value: _trialUserMonthlyLimit,
                      icon: Icons.access_time,
                      color: Colors.purple,
                      min: 1,
                      max: 1000,
                      onChanged: (value) {
                        setState(() {
                          _trialUserMonthlyLimit = value;
                        });
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // API Configuration
                _buildSettingsSection(
                  title: 'API Configuration',
                  icon: Icons.key,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.vpn_key, color: Colors.blue, size: 24),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'OpenAI API Key',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF1F2937),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Enter your OpenAI API key for voice analysis',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _apiKeyController,
                            onChanged: (value) => setState(() => _openaiApiKey = value),
                            obscureText: true,
                            decoration: InputDecoration(
                              hintText: 'sk-proj-...',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              suffixIcon: IconButton(
                                icon: Icon(_openaiApiKey.isEmpty ? Icons.visibility_off : Icons.check_circle, color: _openaiApiKey.isEmpty ? Colors.grey : Colors.green),
                                onPressed: null,
                              ),
                            ),
                          ),
                          if (_openaiApiKey.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                'API key is set (${_openaiApiKey.length} characters)',
                                style: TextStyle(fontSize: 12, color: Colors.green[700]),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Subscription Pricing
                _buildSettingsSection(
                  title: 'Subscription Pricing',
                  icon: Icons.attach_money,
                  children: [
                    _buildPriceInputTile(
                      title: 'Monthly Plan Price',
                      subtitle: 'Price for Pro Monthly subscription',
                      value: _monthlyPrice,
                      icon: Icons.calendar_month,
                      color: Colors.blue,
                      onChanged: (value) {
                        setState(() {
                          _monthlyPrice = value;
                        });
                      },
                    ),
                    _buildPriceInputTile(
                      title: 'Yearly Plan Price',
                      subtitle: 'Price for Pro Yearly subscription',
                      value: _yearlyPrice,
                      icon: Icons.calendar_today,
                      color: Colors.green,
                      onChanged: (value) {
                        setState(() {
                          _yearlyPrice = value;
                        });
                      },
                    ),
                    _buildPriceInputTile(
                      title: 'Lifetime Plan Price',
                      subtitle: 'One-time price for Pro Lifetime subscription',
                      value: _lifetimePrice,
                      icon: Icons.all_inclusive,
                      color: Colors.purple,
                      onChanged: (value) {
                        setState(() {
                          _lifetimePrice = value;
                        });
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // App Information
                _buildSettingsSection(
                  title: 'App Information',
                  icon: Icons.info,
                  children: [
                    _buildInfoTile(
                      title: 'Total Users',
                      value: _users.length.toString(),
                      icon: Icons.people,
                    ),
                    _buildInfoTile(
                      title: 'Total Recordings',
                      value: _recordings.length.toString(),
                      icon: Icons.mic,
                    ),
                    _buildInfoTile(
                      title: 'Last Updated',
                      value: _appSettings['updatedAt'] != null
                          ? '${_appSettings['updatedAt']}'
                          : 'Never',
                      icon: Icons.update,
                    ),
                    if (_appSettings['updatedBy'] != null)
                      _buildInfoTile(
                        title: 'Last Updated By',
                        value: _appSettings['updatedBy'] as String,
                        icon: Icons.person,
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSettingsSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF3B82F6), size: 24),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: color,
          ),
        ],
      ),
    );
  }

  Widget _buildNumberInputTile({
    required String title,
    required String subtitle,
    required int value,
    required ValueChanged<int> onChanged,
    required IconData icon,
    required Color color,
    required int min,
    required int max,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove),
                onPressed: value > min
                    ? () => onChanged(value - 1)
                    : null,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.grey[200],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Text(
                  value.toString(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: value < max
                    ? () => onChanged(value + 1)
                    : null,
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey[600], size: 20),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1F2937),
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceInputTile({
    required String title,
    required String subtitle,
    required double value,
    required IconData icon,
    required Color color,
    required ValueChanged<double> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('\$', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  controller: TextEditingController(text: value.toStringAsFixed(2)),
                  onChanged: (text) {
                    final newValue = double.tryParse(text);
                    if (newValue != null && newValue >= 0) {
                      onChanged(newValue);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUsersTab(bool isWideScreen) {
    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'User Management',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadUsers,
                tooltip: 'Refresh',
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
        // Search bar and Add button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search users by name, email, or subscription...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[100],
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AddUserScreen()),
                  ).then((_) => _loadUsers());
                },
                icon: const Icon(Icons.add),
                label: const Text('Add User'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                ),
              ),
            ],
          ),
        ),

        // Users list
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredUsers.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            _searchQuery.isEmpty
                                ? 'No users found'
                                : 'No users match your search',
                            style: TextStyle(color: Colors.grey[600], fontSize: 16),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      itemCount: _filteredUsers.length,
                      itemBuilder: (context, index) {
                        final user = _filteredUsers[index];
                        return _UserCard(
                          user: user,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => UserDetailScreen(user: user),
                              ),
                            ).then((_) => _loadUsers());
                          },
                          onDelete: () => _deleteUser(user),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.1),
            color.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: color,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final UserData user;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _UserCard({
    required this.user,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getSubscriptionColor(user.subscriptionStatus),
          child: Text(
            user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          user.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(user.email),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getSubscriptionColor(user.subscriptionStatus).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    user.subscriptionStatus,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _getSubscriptionColor(user.subscriptionStatus),
                    ),
                  ),
                ),
                if (user.subscriptionPlan != 'None') ...[
                  const SizedBox(width: 8),
                  Text(
                    user.subscriptionPlan,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          onPressed: onDelete,
        ),
        onTap: onTap,
      ),
    );
  }

  Color _getSubscriptionColor(String status) {
    switch (status.toLowerCase()) {
      case 'premium':
      case 'pro':
        return Colors.orange;
      case 'free':
        return Colors.grey;
      default:
        return Colors.blue;
    }
  }
}

class UserData {
  final String uid;
  final String email;
  final String name;
  final DateTime createdAt;
  final String subscriptionStatus;
  final String subscriptionPlan;
  final DateTime? subscriptionExpiry;

  UserData({
    required this.uid,
    required this.email,
    required this.name,
    required this.createdAt,
    required this.subscriptionStatus,
    required this.subscriptionPlan,
    this.subscriptionExpiry,
  });
}

class RecordingAnalytics {
  final String userId;
  final String fileName;
  final String emotion;
  final String reliabilityLevel;
  final DateTime createdAt;

  RecordingAnalytics({
    required this.userId,
    required this.fileName,
    required this.emotion,
    required this.reliabilityLevel,
    required this.createdAt,
  });
}
