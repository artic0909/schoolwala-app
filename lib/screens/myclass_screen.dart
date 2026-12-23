import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_constants.dart';
import '../widgets/subject_card.dart';
import '../screens/mychapters_screen.dart';
import '../services/auth_service.dart';
import '../services/common_service.dart';
import '../services/student_service.dart';
import '../widgets/global_bottom_bar.dart';
import '../widgets/app_drawer.dart';
import '../screens/payment_screen.dart';
import 'package:intl/intl.dart';

class MyClassScreen extends StatefulWidget {
  final String studentName;

  const MyClassScreen({super.key, required this.studentName});

  @override
  State<MyClassScreen> createState() => _MyClassScreenState();
}

class _MyClassScreenState extends State<MyClassScreen> {
  // Dynamic subjects loaded from backend
  List<SubjectData> _subjects = [];
  bool _isLoadingSubjects = true;
  String? _subjectsError;
  String _className = '';
  String _boardName = '';
  bool _hasGpFreeTrial = false;
  String? _gpFreeTrialEndDate;
  Map<String, dynamic>? _paymentInfo;
  bool _isLoadingPayment = true;

  // Header Carousel (Slide 0 = Profile Card, Slides 1..N = Admin Ad Banners)
  final PageController _bannerPageController = PageController();
  Timer? _bannerTimer;
  int _currentBannerPage = 0;
  List<Map<String, dynamic>> _adBanners = [];
  static const List<String> _fallbackBannerAssets = [
    'assets/images/1.jpeg',
    'assets/images/2.jpeg',
    'assets/images/3.jpeg',
    'assets/images/4.jpeg',
  ];

  String _getGreeting() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    final hour = now.hour;
    if (hour < 12) {
      return 'Good Morning';
    } else if (hour < 17) {
      return 'Good Afternoon';
    } else if (hour < 20) {
      return 'Good Evening';
    } else {
      return 'Good Night';
    }
  }

  @override
  void initState() {
    super.initState();
    _loadSubjects();
    _loadPaymentInfo();
    _loadAppBanners();
    _startBannerAutoPlay();
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerPageController.dispose();
    super.dispose();
  }

  int get _totalBannerSlides {
    final adCount = _adBanners.length;
    final totalWithAds = 1 + adCount;
    return totalWithAds >= 5 ? totalWithAds : 5;
  }

  Future<void> _loadAppBanners() async {
    final banners = await CommonService.getAppBanners();
    if (!mounted) return;
    setState(() {
      _adBanners =
          banners
              .whereType<Map>()
              .map((b) => Map<String, dynamic>.from(b))
              .toList();
    });
  }

  void _startBannerAutoPlay() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_bannerPageController.hasClients) return;
      final total = _totalBannerSlides;
      final nextPage = (_currentBannerPage + 1) % total;
      _bannerPageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _onBannerTap(String? linkUrl) async {
    if (linkUrl == null || linkUrl.isEmpty) return;
    final uri = Uri.tryParse(linkUrl);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _loadPaymentInfo() async {
    final result = await StudentService.getPaymentInfo();
    if (result['success'] && mounted) {
      setState(() {
        _paymentInfo = result['data']['data'];
        _isLoadingPayment = false;
      });
    } else if (mounted) {
      setState(() {
        _isLoadingPayment = false;
      });
    }
  }

  Future<void> _loadSubjects() async {
    final result = await StudentService.getMyClass();
    if (result['success'] && mounted) {
      try {
        final data = result['data'];
        List<dynamic> list = [];
        if (data is Map) {
          if (data.containsKey('name')) {
            _className = data['name']?.toString() ?? '';
          }
          if (data['board'] is Map && data['board']['name'] != null) {
            _boardName = data['board']['name'].toString();
          }
          if (data.containsKey('has_gp_free_trial')) {
            _hasGpFreeTrial = data['has_gp_free_trial'] == true;
            _gpFreeTrialEndDate = data['gp_free_trial_end_date']?.toString();
          }

          if (data.containsKey('subjects')) {
            list = data['subjects'] ?? [];
          } else if (data.containsKey('data') &&
              data['data'] is Map &&
              data['data'].containsKey('subjects')) {
            // Handle if data is nested inside another data key
            if (data['data'].containsKey('name')) {
              _className = data['data']['name']?.toString() ?? '';
            }
            if (data['data']['board'] is Map &&
                data['data']['board']['name'] != null) {
              _boardName = data['data']['board']['name'].toString();
            }
            if (data['data'].containsKey('has_gp_free_trial')) {
              _hasGpFreeTrial = data['data']['has_gp_free_trial'] == true;
              _gpFreeTrialEndDate =
                  data['data']['gp_free_trial_end_date']?.toString();
            }
            list = data['data']['subjects'] ?? [];
          } else if (data.containsKey('data') && data['data'] is List) {
            list = data['data'];
          }
        } else if (data is List) {
          list = data;
        }

        // Predefined fallback assets for round-robin assignment
        final List<String> fallbackImages = [
          'assets/images/1.jpeg',
          'assets/images/2.jpeg',
          'assets/images/3.jpeg',
          'assets/images/4.jpeg',
          'assets/images/5.jpeg',
          'assets/images/6.jpeg',
        ];

        final List<List<Color>> fallbackColors = [
          [Color(0xFFFF6B6B), Color(0xFFEE5A6F)],
          [Color(0xFF4ECDC4), Color(0xFF44A08D)],
          [Color(0xFF5F27CD), Color(0xFF341F97)],
          [Color(0xFF00B894), Color(0xFF00A885)],
          [Color(0xFF0984E3), Color(0xFF0652DD)],
          [Color(0xFFFD79A8), Color(0xFFE84393)],
        ];

        final List<IconData> fallbackIcons = [
          Icons.translate,
          Icons.book,
          Icons.calculate,
          Icons.science,
          Icons.abc,
          Icons.public,
        ];

        _subjects =
            list.asMap().entries.map((entry) {
              int index = entry.key;
              var item = entry.value;

              // Use modulo to cycle through local assets
              int assetIndex = index % fallbackImages.length;

              // Handle background image
              String? bgImage = item['background_image'];
              String? backgroundImageUrl;
              if (bgImage != null && bgImage.toString().isNotEmpty) {
                backgroundImageUrl = 'https://schoolwala.info/storage/$bgImage';
              }

              return SubjectData(
                id: item['id']?.toString() ?? '',
                name: item['name'] ?? '',
                englishName:
                    item['name'] ??
                    '', // Fallback to name as english_name is missing
                description:
                    'Build strong foundation in concepts with interactive problems and visual learning.', // Fixed description
                icon: fallbackIcons[assetIndex],
                imagePath: fallbackImages[assetIndex], // Use local asset
                colors: fallbackColors[assetIndex],
                backgroundImageUrl: backgroundImageUrl,
              );
            }).toList();

        if (_subjects.isEmpty) {
          _subjectsError = 'No subjects found for your class.';
        }

        setState(() {
          _isLoadingSubjects = false;
        });
      } catch (e) {
        setState(() {
          _subjectsError = 'Error loading subjects: $e';
          _isLoadingSubjects = false;
        });
      }
    } else {
      setState(() {
        _subjectsError = result['message'] ?? 'Failed to load subjects';
        _isLoadingSubjects = false;
      });
    }
  }

  void _handleSubjectTap(SubjectData subject) {
    // Navigate to MyChaptersScreen without sliding the bottom bar
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder:
            (_, __, ___) => MyChaptersScreen(
              subject: subject,
              studentName: widget.studentName,
              feeDetails: _paymentInfo?['fees'],
            ),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      drawer: AppDrawer(studentName: widget.studentName),
      body: Stack(
        children: [
          // --- SCROLLABLE CONTENT ---
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 272), // Starts below the header & profile card
              child: Column(
                children: [
                  // Quick Access Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Quick Subjects Access',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.darkNavy),
                        ),
                      ],
                    ),
                  ),

                  // Subjects Grid
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        if (_isLoadingSubjects) {
                          return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()));
                        }
                        if (_subjectsError != null) {
                          return Center(child: Text(_subjectsError!));
                        }
                        if (_subjects.isEmpty) {
                          return const Center(child: Text('No subjects available'));
                        }

                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.85,
                          ),
                          itemCount: _subjects.length, // Show all subjects
                          itemBuilder: (context, index) {
                            return SubjectCard(
                              subject: _subjects[index],
                              onTap: () => _handleSubjectTap(_subjects[index]),
                            );
                          },
                        );
                      },
                    ),
                  ),

                  // Fee Due Section
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 30, 20, 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Current Fees',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.darkNavy),
                        ),
                    
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: _buildCurrentFeesCard(),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
          // --- FIXED HEADER ---
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Top Header (Curved Background)
                Container(
                  height: 230,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryOrange,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Builder(
                            builder: (context) => IconButton(
                              icon: const Icon(Icons.menu, color: Colors.white, size: 28),
                              onPressed: () => Scaffold.of(context).openDrawer(),
                            ),
                          ),
                          // Schoolwala Logo Text or Image
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Column(
                              children: [
                                const Text(
                                  'SCHOOLWALA',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Education For All | WBBSE & CBSE',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.notifications_none, color: Colors.white, size: 28),
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Overlapping Profile & Ad Carousel Card (1st = Profile, 2+ = Admin Ad Banners)
                Positioned(
                  top: 130,
                  left: 20,
                  right: 20,
                  child: Container(
                    height: 140,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        children: [
                          PageView.builder(
                            controller: _bannerPageController,
                            physics: const ClampingScrollPhysics(),
                            itemCount: _totalBannerSlides,
                            onPageChanged: (index) {
                              setState(() {
                                _currentBannerPage = index;
                              });
                            },
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return _buildProfileSlide();
                              }
                              final adIndex = index - 1;
                              if (adIndex < _adBanners.length) {
                                final banner = _adBanners[adIndex];
                                final imageUrl =
                                    banner['image_url']?.toString();
                                final linkUrl =
                                    banner['link_url']?.toString();
                                return GestureDetector(
                                  onTap: () => _onBannerTap(linkUrl),
                                  child:
                                      imageUrl != null && imageUrl.isNotEmpty
                                          ? Image.network(
                                            imageUrl,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            height: double.infinity,
                                            errorBuilder:
                                                (_, __, ___) => Image.asset(
                                                  _fallbackBannerAssets[adIndex %
                                                      _fallbackBannerAssets
                                                          .length],
                                                  fit: BoxFit.cover,
                                                  width: double.infinity,
                                                  height: double.infinity,
                                                ),
                                          )
                                          : Image.asset(
                                            _fallbackBannerAssets[adIndex %
                                                _fallbackBannerAssets.length],
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            height: double.infinity,
                                          ),
                                );
                              }
                              final fallbackIndex = adIndex - _adBanners.length;
                              return Image.asset(
                                _fallbackBannerAssets[fallbackIndex %
                                    _fallbackBannerAssets.length],
                                fit: BoxFit.cover,
                                width: double.infinity,
                                height: double.infinity,
                              );
                            },
                          ),
                          // Dots indicator
                          Positioned(
                            bottom: 6,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(_totalBannerSlides, (i) {
                                final isActive = i == _currentBannerPage;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  width: isActive ? 16 : 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color:
                                        isActive
                                            ? AppColors.primaryOrange
                                            : (_currentBannerPage == 0
                                                ? Colors.grey.withValues(
                                                  alpha: 0.35,
                                                )
                                                : Colors.white.withValues(
                                                  alpha: 0.75,
                                                )),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

        ],
      ),
      bottomNavigationBar: const GlobalBottomBar(currentIndex: 0),
    );
  }

  Widget _buildProfileSlide() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      child: Row(
        children: [
          // Profile Image
          ValueListenableBuilder<Map<String, dynamic>?>(
            valueListenable: AuthService.userNotifier,
            builder: (context, userData, _) {
              final profile = userData?['profile'] ?? userData;
              final profileImage =
                  (profile is Map) ? profile['profile_image'] : null;
              final profileImageUrl =
                  profileImage != null
                      ? 'https://schoolwala.info/storage/$profileImage'
                      : null;
              return Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.grey[200],
                  border: Border.all(
                    color: AppColors.primaryOrange.withValues(alpha: 0.5),
                    width: 2,
                  ),
                  image: DecorationImage(
                    image:
                        profileImageUrl != null
                            ? NetworkImage(profileImageUrl) as ImageProvider
                            : const AssetImage('assets/images/profile.jpg'),
                    fit: BoxFit.cover,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 14),
          // Greeting and School
          Expanded(
            child: ValueListenableBuilder<Map<String, dynamic>?>(
              valueListenable: AuthService.userNotifier,
              builder: (context, userData, _) {
                final student = userData?['student'] ?? userData;
                final name =
                    (student is Map)
                        ? (student['student_name'] ?? widget.studentName)
                        : widget.studentName;
                final studentId =
                    (student is Map)
                        ? (student['student_id'] ?? 'N/A')
                        : 'N/A';

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_getGreeting()} 👋',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textGray.withValues(alpha: 0.8),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.darkNavy,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          Builder(
                            builder: (context) {
                              final classDetails = userData?['class_details'];
                              final studentClasses =
                                  (student is Map) ? student['classes'] : null;
                              final resolvedClass =
                                  _className.isNotEmpty
                                      ? _className
                                      : ((classDetails is Map
                                              ? classDetails['name']
                                              : studentClasses is Map
                                              ? studentClasses['name']
                                              : null)
                                          ?.toString() ??
                                          'Class');
                              final resolvedBoard =
                                  _boardName.isNotEmpty
                                      ? _boardName
                                      : ((classDetails is Map &&
                                                  classDetails['board'] is Map
                                              ? classDetails['board']['name']
                                              : (studentClasses is Map &&
                                                  studentClasses['board']
                                                      is Map)
                                              ? studentClasses['board']['name']
                                              : null)
                                          ?.toString() ??
                                          '');
                              final classBoardText =
                                  resolvedBoard.isNotEmpty
                                      ? '$resolvedClass • $resolvedBoard'
                                      : resolvedClass;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.withValues(
                                            alpha: 0.1,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.class_,
                                          size: 12,
                                          color: Colors.blue,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            classBoardText,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.darkNavy,
                                            ),
                                            maxLines: 1,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.inputBackground,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        'ID: $studentId',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textGray,
                                          letterSpacing: 0.2,
                                        ),
                                        maxLines: 1,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () {
                        if (studentId != 'N/A') {
                          Clipboard.setData(ClipboardData(text: studentId));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text(
                                'Student ID copied to clipboard',
                              ),
                              backgroundColor: Colors.green,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryOrange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.primaryOrange.withValues(
                              alpha: 0.3,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.copy_rounded,
                              size: 14,
                              color: AppColors.primaryOrange,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Copy ID',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryOrange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentFeesCard() {
    if (_isLoadingPayment) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primaryOrange));
    }
    
    if (_paymentInfo == null) {
      return const SizedBox.shrink();
    }

    final hasSubscription = _paymentInfo!['has_active_subscription'] ?? false;
    final isWaiver = _paymentInfo!['is_waiver'] ?? false;
    final hasGpFreeTrial =
        (_paymentInfo!['has_gp_free_trial'] == true) || _hasGpFreeTrial;
    final gpFreeTrialEndDate =
        _paymentInfo!['gp_free_trial_end_date']?.toString() ??
        _gpFreeTrialEndDate;
    final feesData = _paymentInfo!['fees'];
    final classData = _paymentInfo!['class'];
    final currentSubscription = _paymentInfo!['current_subscription'];

    final className = classData['name'] ?? 'Class';

    double amount = double.tryParse(feesData['amount']?.toString() ?? '0') ?? 0.0;

    String subtitle = 'Pending Fees';
    Color subtitleColor = Colors.red.withValues(alpha: 0.8);

    if (hasSubscription && currentSubscription != null) {
      final expiryDateStr = currentSubscription['expiry_date'];
      if (expiryDateStr != null) {
        final expiry = DateTime.tryParse(expiryDateStr);
        if (expiry != null) {
          subtitle = 'Valid till: ${DateFormat('dd MMM yyyy').format(expiry)}';
          subtitleColor = Colors.green;
        }
      } else {
        subtitle = 'Active Plan';
        subtitleColor = Colors.green;
      }
    } else if (isWaiver) {
      subtitle = 'Fee Waiver Active';
      subtitleColor = Colors.green;
    } else if (hasGpFreeTrial) {
      subtitle =
          gpFreeTrialEndDate != null
              ? 'Free Access till $gpFreeTrialEndDate'
              : 'Free Trial Active';
      subtitleColor = Colors.green;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.orange.withValues(alpha: 0.1),
                  blurRadius: 5,
                ),
              ],
            ),
            child: const Icon(Icons.account_balance_wallet, color: AppColors.primaryOrange, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$className Plan',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.darkNavy),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: subtitleColor, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${amount.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.darkNavy),
              ),
              const SizedBox(height: 6),
              if (!hasSubscription)
                GestureDetector(
                  onTap: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PaymentScreen(
                          classId: classData['id'].toString(),
                          subjectId: '',
                          feeId: feesData['id'].toString(),
                          amount: amount.toString(),
                          studentName: widget.studentName,
                        ),
                      ),
                    );
                    if (result == true) {
                      _loadPaymentInfo();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryOrange,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Pay Now',
                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Active',
                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// Data models
class SubjectData {
  final String id;
  final String name;
  final String englishName;
  final String description;
  final IconData icon;
  final String imagePath;
  final List<Color> colors;
  final String? backgroundImageUrl;

  SubjectData({
    required this.id,
    required this.name,
    required this.englishName,
    required this.description,
    required this.icon,
    required this.imagePath,
    required this.colors,
    this.backgroundImageUrl,
  });
}
