import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import 'profile_edit_screen.dart';
import 'splash_screen.dart';
import 'fees_screen.dart';
import 'transactions_screen.dart';
import 'support_screen.dart';
import 'privacy_policy_screen.dart';
import '../services/auth_service.dart';
import '../services/common_service.dart';
import '../services/student_service.dart';
import '../utils/toast_helper.dart';
import '../widgets/global_bottom_bar.dart';
import '../widgets/app_drawer.dart';

class ProfileScreen extends StatefulWidget {
  final String studentName;

  const ProfileScreen({super.key, required this.studentName});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  late PageController _pageController;
  Timer? _carouselTimer;

  bool _isLoading = true;
  Map<String, dynamic>? _profileData;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(
      begin: 0,
      end: 10,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _pageController = PageController(initialPage: 1000); // Start at a large number for infinite scroll
    _carouselTimer = Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      if (_pageController.hasClients) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        );
      }
    });

    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final cached = AuthService.userNotifier.value;
    final hasCachedProfile =
        cached != null &&
        cached['student'] != null &&
        cached['profile'] != null;

    if (hasCachedProfile) {
      setState(() {
        _profileData = cached;
        _isLoading = false;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    final result = await AuthService.getProfile();
    if (!mounted) return;

    if (result['success']) {
      setState(() {
        _profileData = result['data'];
        _isLoading = false;
      });
    } else if (!hasCachedProfile) {
      setState(() {
        _errorMessage = result['message'] ?? 'Failed to load profile';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _carouselTimer?.cancel();
    _pageController.dispose();
    _controller.dispose();
    super.dispose();
  }

  List<String> _getInterests() {
    if (_profileData == null || _profileData!['profile'] == null) {
      return [];
    }

    final interestIn = _profileData!['profile']['interest_in'];
    if (interestIn == null) return [];

    if (interestIn is List) {
      return List<String>.from(interestIn);
    } else if (interestIn is String) {
      try {
        final decodedString = interestIn.replaceAll('\\"', '"');
        if (decodedString.startsWith('[')) {
          final List<dynamic> parsed = jsonDecode(decodedString);
          return List<String>.from(parsed);
        }
        return [decodedString];
      } catch (e) {
        return [];
      }
    }
    return [];
  }

  IconData _getIconForInterest(String interest) {
    final Map<String, IconData> iconMap = {
      'Mathematics': Icons.calculate,
      'Science': Icons.science,
      'Coding': Icons.computer,
      'Hindi': Icons.translate,
      'English': Icons.abc,
      'Art & Drawing': Icons.palette,
      'Reading': Icons.book,
      'Music': Icons.music_note,
      'History': Icons.history_edu,
      'Geography': Icons.public,
      'Physics': Icons.science,
      'Chemistry': Icons.science,
      'Biology': Icons.biotech,
    };
    return iconMap[interest] ?? Icons.star;
  }

  Color _getColorForInterest(int index) {
    final List<Color> colors = [
      Colors.teal,
      Colors.lightBlue,
      Colors.cyan,
      Colors.indigoAccent,
      Colors.purple,
      Colors.pink,
      Colors.orange,
      Colors.green,
    ];
    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            'My Profile',
            style: TextStyle(
              color: AppColors.darkNavy,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.primaryOrange),
        ),
        drawer: AppDrawer(studentName: widget.studentName, currentRoute: 'Profile'),
        bottomNavigationBar: const GlobalBottomBar(currentIndex: 3),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            'My Profile',
            style: TextStyle(
              color: AppColors.darkNavy,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(_errorMessage!, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadProfile,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryOrange),
                child: const Text('Retry', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
        drawer: AppDrawer(studentName: widget.studentName, currentRoute: 'Profile'),
        bottomNavigationBar: const GlobalBottomBar(currentIndex: 3),
      );
    }

    final student = _profileData!['student'];
    final profile = _profileData!['profile'];
    final classDetails = _profileData!['class_details'];
    final interests = _getInterests();
    final className =
        (classDetails is Map ? classDetails['name'] : null)?.toString() ?? '';
    final boardObj = (classDetails is Map) ? classDetails['board'] : null;
    final boardName = (boardObj is Map ? boardObj['name'] : null)?.toString() ?? '';
    final classBoardLabel = [
      if (className.isNotEmpty) className,
      if (boardName.isNotEmpty) boardName,
    ].join(' • ');
    final hasGpFreeTrial = _profileData?['has_gp_free_trial'] == true;
    final gpFreeTrialEndDate =
        _profileData?['gp_free_trial_end_date']?.toString();
    final isWaiver = student is Map && student['type'] == 'waiver';
    final histories =
        (_profileData?['class_histories'] is List)
            ? (_profileData!['class_histories'] as List)
            : <dynamic>[];

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        backgroundColor: AppColors.primaryOrange,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              onPressed: _confirmLogout,
              tooltip: 'Logout',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.2),
              ),
              icon: const Icon(
                Icons.logout_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          children: [
            // ================= Header & Avatar Section =================
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                // Curved Brand Header (seamless with AppBar)
                Container(
                  height: 84,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryOrange,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        bottom: -25,
                        right: -25,
                        child: Container(
                          width: 95,
                          height: 95,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: -25,
                        left: -25,
                        child: Container(
                          width: 85,
                          height: 85,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Avatar
                Positioned(
                  top: 22,
                  child: Container(
                    width: 118,
                    height: 118,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.darkNavy.withValues(alpha: 0.12),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: ValueListenableBuilder<Map<String, dynamic>?>(
                        valueListenable: AuthService.userNotifier,
                        builder: (context, userData, _) {
                          final userProfile = userData?['profile'] ?? userData;
                          final profileImage =
                              (userProfile is Map)
                                  ? userProfile['profile_image']
                                  : null;
                          final profileImageUrl =
                              profileImage != null
                                  ? 'https://schoolwala.info/storage/$profileImage'
                                  : null;

                          return Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.primaryOrange,
                              image: DecorationImage(
                                image:
                                    profileImageUrl != null
                                        ? NetworkImage(profileImageUrl)
                                            as ImageProvider
                                        : const AssetImage(
                                          'assets/images/profile.jpg',
                                        ),
                                fit: BoxFit.cover,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // Floating Badges
                AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    return Positioned(
                      top: 26 - _animation.value * 0.6,
                      right: MediaQuery.of(context).size.width / 2 - 74,
                      child: _buildBadge(Icons.star, Colors.pinkAccent),
                    );
                  },
                ),
                AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    return Positioned(
                      top: 92 + _animation.value * 0.6,
                      left: MediaQuery.of(context).size.width / 2 - 80,
                      child: _buildBadge(Icons.lightbulb, Colors.amber),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 68), // Space for avatar

            // ================= User Info & Actions =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  ValueListenableBuilder<Map<String, dynamic>?>(
                    valueListenable: AuthService.userNotifier,
                    builder: (context, userData, _) {
                      final name =
                          userData?['student']?['student_name'] ??
                          student['student_name'] ??
                          'Student';
                      return Text(
                        name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkNavy,
                          letterSpacing: -0.4,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 6),

                  // Clean inline text for Class, Board, Status & Student ID
                  Text.rich(
                    TextSpan(
                      children: [
                        if (classBoardLabel.isNotEmpty)
                          TextSpan(
                            text: classBoardLabel,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.darkNavy,
                            ),
                          ),
                        if (isWaiver)
                          TextSpan(
                            text:
                                classBoardLabel.isNotEmpty
                                    ? '  •  Fee Waiver'
                                    : 'Fee Waiver',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.green,
                            ),
                          )
                        else if (hasGpFreeTrial)
                          TextSpan(
                            text:
                                '${classBoardLabel.isNotEmpty ? '  •  ' : ''}${gpFreeTrialEndDate != null ? 'Free Access till $gpFreeTrialEndDate' : 'Free Trial Active'}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.green,
                            ),
                          ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 4),

                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'ID: ${student['student_id'] ?? 'N/A'}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textGray,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Update Profile Primary Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final result = await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder:
                                (context) => ProfileEditScreen(
                                  profileData: _profileData!,
                                ),
                          ),
                        );
                        if (result == true) {
                          _loadProfile();
                        }
                      },
                      icon: const Icon(
                        Icons.edit_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'Update Profile',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 3,
                        shadowColor: AppColors.primaryOrange.withValues(
                          alpha: 0.35,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // ================= Round Class / Profile Switcher =================
            _buildRoundClassSwitcher(
              histories: histories,
              currentClassName: className.isNotEmpty ? className : 'Class',
              currentBoardName: boardName,
              student: student,
              classDetails: classDetails,
            ),

            const SizedBox(height: 20),

            // ================= Statistics Section =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _buildStatCard(
                    icon: Icons.videocam_rounded,
                    value: '${profile['no_practise_test'] ?? 0}',
                    label: 'Videos',
                    color: const Color(0xFF3B9EFF),
                  ),
                  const SizedBox(width: 12),
                  _buildStatCard(
                    icon: Icons.emoji_events_rounded,
                    value: '${profile['total_practise_test_score'] ?? 0}',
                    label: 'Points',
                    color: const Color(0xFFFF9F43),
                  ),
                  const SizedBox(width: 12),
                  _buildStatCard(
                    icon: Icons.check_circle_rounded,
                    value: '${profile['no_practise_test'] ?? 0}',
                    label: 'Tests',
                    color: const Color(0xFF4CAF50),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // ================= Quick Functions Grid =================
            _buildQuickActionsSection(
              studentName:
                  (student is Map
                          ? student['student_name']
                          : widget.studentName)
                      ?.toString() ??
                  widget.studentName,
              student: student,
              classDetails: classDetails,
            ),

            const SizedBox(height: 24),

            // ================= Showcase Section =================
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 4,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppColors.primaryOrange,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'My Showcase',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkNavy,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  
                  interests.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              children: [
                                Icon(Icons.interests_outlined, size: 48, color: Colors.grey.shade300),
                                const SizedBox(height: 12),
                                const Text(
                                  'No interests selected yet.\nUpdate your profile to add interests!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.textGray,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: List.generate(interests.length, (index) {
                              return _buildShowcaseCard(
                                interests[index],
                                _getIconForInterest(interests[index]),
                                _getColorForInterest(index),
                              );
                            }),
                          ),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
      drawer: AppDrawer(studentName: widget.studentName, currentRoute: 'Profile'),
      bottomNavigationBar: const GlobalBottomBar(currentIndex: 3),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Text('Logout'),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Logout'),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const SplashScreen()),
      (route) => false,
    );
  }

  Widget _buildRoundClassSwitcher({
    required List histories,
    required String currentClassName,
    required String currentBoardName,
    required dynamic student,
    required dynamic classDetails,
  }) {
    final currentRoll =
        (student is Map ? student['student_id'] : null)?.toString() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Class Profiles (Tap to Switch)',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.darkNavy,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 112,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              // Active Class Round Profile
              _buildRoundProfileCircle(
                label: currentClassName,
                subLabel:
                    currentBoardName.isNotEmpty ? currentBoardName : 'Active',
                isActive: true,
                onTap: () {},
              ),
              // Previous Classes from History
              ...histories.map((item) {
                if (item is! Map) return const SizedBox.shrink();
                final historyId = item['id']?.toString() ?? '';
                final classObj = item['class'];
                final cName =
                    (classObj is Map ? classObj['name'] : null)?.toString() ??
                    'Class';
                final boardObj = (classObj is Map) ? classObj['board'] : null;
                final bName =
                    (boardObj is Map ? boardObj['name'] : null)?.toString() ??
                    '';
                final rollNumber = item['roll_number']?.toString() ?? '';
                final fullTitle = bName.isNotEmpty ? '$cName ($bName)' : cName;

                return _buildRoundProfileCircle(
                  label: cName,
                  subLabel: bName.isNotEmpty ? bName : 'Switch',
                  isActive: false,
                  onTap:
                      historyId.isEmpty
                          ? () {}
                          : () => _confirmSwitchClass(
                            historyId: historyId,
                            targetClassName: fullTitle,
                            targetRoll: rollNumber,
                            currentClassName: currentClassName,
                            currentRoll: currentRoll,
                          ),
                );
              }),
              // Promote Round Button
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: GestureDetector(
                  onTap: () => _showPromoteClassSheet(student, classDetails),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryOrange.withValues(alpha: 0.1),
                          border: Border.all(
                            color: AppColors.primaryOrange.withValues(
                              alpha: 0.5,
                            ),
                            width: 1.8,
                          ),
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: AppColors.primaryOrange,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Promote',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryOrange,
                        ),
                      ),
                      const Text(
                        'New Class',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRoundProfileCircle({
    required String label,
    required String subLabel,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 78,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  // Instagram-story style outer gradient ring
                  Container(
                    width: 68,
                    height: 68,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors:
                            isActive
                                ? const [
                                  Color(0xFFFD1D1D),
                                  Color(0xFFFF8C00),
                                  Color(0xFFFCAF45),
                                ]
                                : const [
                                  Color(0xFF60A5FA),
                                  Color(0xFF3B82F6),
                                  Color(0xFF818CF8),
                                ],
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient:
                              isActive
                                  ? const LinearGradient(
                                    colors: AppColors.orangeGradient,
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                  : const LinearGradient(
                                    colors: [
                                      Color(0xFFEFF6FF),
                                      Color(0xFFDBEAFE),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      isActive
                                          ? Colors.white
                                          : Colors.blue.shade800,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (isActive)
                    Positioned(
                      bottom: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          size: 11,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
                  color: AppColors.darkNavy,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                subLabel,
                style: TextStyle(
                  fontSize: 10,
                  color:
                      isActive ? AppColors.primaryOrange : AppColors.textGray,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionsSection({
    required String studentName,
    required dynamic student,
    required dynamic classDetails,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.darkNavy,
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            padding: EdgeInsets.zero,
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.05,
            children: [
              _buildQuickActionTile(
                icon: Icons.upgrade_rounded,
                label: 'Promote',
                color: AppColors.primaryOrange,
                onTap: () => _showPromoteClassSheet(student, classDetails),
              ),
              _buildQuickActionTile(
                icon: Icons.account_balance_wallet_rounded,
                label: 'Fees & Plan',
                color: const Color(0xFF059669),
                onTap:
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FeesScreen(studentName: studentName),
                      ),
                    ),
              ),
              _buildQuickActionTile(
                icon: Icons.receipt_long_rounded,
                label: 'Transactions',
                color: const Color(0xFF2563EB),
                onTap:
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => TransactionsScreen(studentName: studentName),
                      ),
                    ),
              ),
              _buildQuickActionTile(
                icon: Icons.support_agent_rounded,
                label: 'Support',
                color: const Color(0xFF7C3AED),
                onTap:
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SupportScreen(studentName: studentName),
                      ),
                    ),
              ),
              _buildQuickActionTile(
                icon: Icons.privacy_tip_rounded,
                label: 'Privacy',
                color: const Color(0xFF0EA5E9),
                onTap:
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) =>
                                PrivacyPolicyScreen(studentName: studentName),
                      ),
                    ),
              ),
              _buildQuickActionTile(
                icon: Icons.edit_note_rounded,
                label: 'Edit Profile',
                color: const Color(0xFFE11D48),
                onTap: () async {
                  final result = await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder:
                          (context) =>
                              ProfileEditScreen(profileData: _profileData!),
                    ),
                  );
                  if (result == true) {
                    _loadProfile();
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionTile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.18)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.darkNavy,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmSwitchClass({
    required String historyId,
    required String targetClassName,
    required String targetRoll,
    required String currentClassName,
    required String currentRoll,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(Icons.swap_horiz_rounded, color: AppColors.primaryOrange),
                SizedBox(width: 8),
                Text(
                  'Switch Class?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            content: Text(
              'Switch to $targetClassName? You can switch back anytime.',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textGray,
                height: 1.4,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: AppColors.textGray),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Switch'),
              ),
            ],
          ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isLoading = true;
    });

    final result = await StudentService.switchClass(historyId);
    if (!mounted) return;

    if (result['success'] == true) {
      ToastHelper.showSuccess(
        context,
        result['message'] ?? 'Switched class successfully!',
      );
      await AuthService.getProfile();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder:
              (_, __, ___) => ProfileScreen(studentName: widget.studentName),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      );
    } else {
      setState(() {
        _isLoading = false;
      });
      ToastHelper.showError(
        context,
        result['message'] ?? 'Failed to switch class',
      );
    }
  }

  Future<void> _showPromoteClassSheet(
    dynamic student,
    dynamic classDetails,
  ) async {
    final currentClassId =
        (student is Map ? student['class_id'] : null)?.toString() ?? '';
    final currentClassName =
        (classDetails is Map ? classDetails['name'] : null)?.toString() ??
        'Current Class';
    final currentRoll =
        (student is Map ? student['student_id'] : null)?.toString() ?? '';
    final currentBoardId =
        (classDetails is Map ? classDetails['board_id'] : null)?.toString();
    final isWaiver = (student is Map && student['type'] == 'waiver');

    final classesFuture = CommonService.getClasses();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        String? selectedBoardId = currentBoardId;
        String? selectedClassId;
        bool isSubmitting = false;

        return FutureBuilder<List<dynamic>>(
          future: classesFuture,
          builder: (context, snapshot) {
            final allClasses = <Map<String, dynamic>>[];
            final boardMap = <String, String>{};

            if (snapshot.hasData) {
              for (final e in snapshot.data!) {
                if (e is Map) {
                  final id = e['id'].toString();
                  if (id == currentClassId) continue;
                  final name = e['name'].toString();
                  final boardId = e['board_id']?.toString();
                  final boardObj = e['board'];
                  final boardName =
                      boardObj is Map ? boardObj['name']?.toString() : null;

                  if (boardId != null && boardId.isNotEmpty) {
                    boardMap[boardId] = boardName ?? 'Board $boardId';
                  }

                  allClasses.add({
                    'id': id,
                    'name': name,
                    'board_id': boardId,
                    'board_name': boardName,
                  });
                }
              }
            }

            final boards =
                boardMap.entries
                    .map((e) => {'id': e.key, 'name': e.value})
                    .toList()
                  ..sort(
                    (a, b) =>
                        a['name'].toString().compareTo(b['name'].toString()),
                  );

            return StatefulBuilder(
              builder: (context, setSheetState) {
                if (selectedBoardId != null &&
                    !boards.any((b) => b['id'] == selectedBoardId)) {
                  selectedBoardId = null;
                }

                final filteredClasses =
                    selectedBoardId == null
                        ? allClasses
                        : allClasses
                            .where(
                              (c) =>
                                  c['board_id']?.toString() == selectedBoardId,
                            )
                            .toList();

                if (selectedClassId != null &&
                    !filteredClasses.any((c) => c['id'] == selectedClassId)) {
                  selectedClassId = null;
                }

                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    16,
                    20,
                    MediaQuery.of(context).viewInsets.bottom +
                        MediaQuery.of(context).padding.bottom +
                        20,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Promote to Another Class',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.darkNavy,
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(sheetCtx),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.primaryOrange.withValues(
                                alpha: 0.3,
                              ),
                            ),
                          ),
                          child: Text(
                            'Your current class ($currentClassName), Roll ID ($currentRoll), payment history, and test scores will remain safely saved in Academic History.'
                            '${isWaiver ? '\n\nWaiver Account: Your free waiver access will automatically continue in your new class.' : ''}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.darkNavy,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (snapshot.connectionState == ConnectionState.waiting)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: CircularProgressIndicator(
                                color: AppColors.primaryOrange,
                              ),
                            ),
                          )
                        else ...[
                          if (boards.isNotEmpty) ...[
                            const Text(
                              'Select Board',
                              style: AppTextStyles.inputLabel,
                            ),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String?>(
                              initialValue: selectedBoardId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: AppColors.inputBackground,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              items: [
                                const DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('All Boards'),
                                ),
                                ...boards.map(
                                  (b) => DropdownMenuItem<String?>(
                                    value: b['id'].toString(),
                                    child: Text(
                                      b['name'].toString(),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (val) {
                                setSheetState(() {
                                  selectedBoardId = val;
                                  selectedClassId = null;
                                });
                              },
                            ),
                            const SizedBox(height: 16),
                          ],
                          const Text(
                            'Select New Class *',
                            style: AppTextStyles.inputLabel,
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            key: ValueKey(selectedBoardId),
                            initialValue: selectedClassId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              hintText: 'Choose New Class',
                              filled: true,
                              fillColor: AppColors.inputBackground,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items:
                                filteredClasses.map((c) {
                                  final cName = c['name'].toString();
                                  final bName = c['board_name']?.toString();
                                  final label =
                                      (bName != null && selectedBoardId == null)
                                          ? '$cName ($bName)'
                                          : cName;
                                  return DropdownMenuItem<String>(
                                    value: c['id'].toString(),
                                    child: Text(
                                      label,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  );
                                }).toList(),
                            onChanged: (val) {
                              setSheetState(() {
                                selectedClassId = val;
                              });
                            },
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed:
                                      isSubmitting
                                          ? null
                                          : () => Navigator.pop(sheetCtx),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: const Text('Cancel'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton(
                                  onPressed:
                                      (isSubmitting || selectedClassId == null)
                                          ? null
                                          : () async {
                                            setSheetState(() {
                                              isSubmitting = true;
                                            });
                                            final navigator = Navigator.of(
                                              sheetCtx,
                                            );
                                            final result =
                                                await StudentService.promoteClass(
                                                  selectedClassId!,
                                                );
                                            if (!mounted) return;
                                            if (result['success'] == true) {
                                              navigator.pop();
                                              ToastHelper.showSuccess(
                                                this.context,
                                                result['message'] ??
                                                    'Promoted successfully!',
                                              );
                                              await AuthService.getProfile();
                                              if (!mounted) return;
                                              Navigator.pushReplacement(
                                                this.context,
                                                PageRouteBuilder(
                                                  pageBuilder:
                                                      (_, __, ___) =>
                                                          ProfileScreen(
                                                            studentName:
                                                                widget
                                                                    .studentName,
                                                          ),
                                                  transitionDuration:
                                                      Duration.zero,
                                                  reverseTransitionDuration:
                                                      Duration.zero,
                                                ),
                                              );
                                            } else {
                                              setSheetState(() {
                                                isSubmitting = false;
                                              });
                                              ToastHelper.showError(
                                                this.context,
                                                result['message'] ??
                                                    'Promotion failed',
                                              );
                                            }
                                          },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primaryOrange,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child:
                                      isSubmitting
                                          ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                          : const Text(
                                            'Confirm Promotion',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBadge(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: 16),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(color: color.withValues(alpha: 0.1), width: 1),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.darkNavy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textGray,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShowcaseCard(String title, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.darkNavy,
            ),
          ),
        ],
      ),
    );
  }
}
