import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import '../constants/app_constants.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_button.dart';
import '../services/auth_service.dart';
import '../services/common_service.dart';
import '../utils/toast_helper.dart';
import 'myclass_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen>
    with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final PageController _pageController = PageController();

  // Form controllers
  final TextEditingController _parentNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _childNameController = TextEditingController();
  final TextEditingController _childAgeController = TextEditingController();
  final TextEditingController _gpCodeController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _obscurePassword = true;
  bool _agreeToTerms = false;
  bool _isLoading = false;
  String? _selectedBoard;
  String? _selectedClass;

  int _currentPage = 0;
  Timer? _carouselTimer;

  late AnimationController _arrowAnimationController;
  late Animation<double> _arrowAnimation;

  // Carousel images
  final List<String> _carouselImages = [
    'assets/images/1.jpeg',
    'assets/images/2.jpeg',
    'assets/images/3.jpeg',
    'assets/images/4.jpeg',
    'assets/images/7.jpeg',
  ];

  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _boards = [];
  bool _isLoadingClasses = true;

  @override
  void initState() {
    super.initState();
    _fetchClasses();
    _setupArrowAnimation();
    _startCarouselAutoPlay();
  }

  Future<void> _fetchClasses() async {
    try {
      final classes = await CommonService.getClasses();
      if (mounted) {
        final parsedClasses = <Map<String, dynamic>>[];
        final boardMap = <String, String>{};

        for (final e in classes) {
          if (e is Map) {
            final id = e['id'].toString();
            final name = e['name'].toString();
            final boardId = e['board_id']?.toString();
            final boardObj = e['board'];
            final boardName =
                boardObj is Map ? boardObj['name']?.toString() : null;

            if (boardId != null && boardId.isNotEmpty) {
              boardMap[boardId] = boardName ?? 'Board $boardId';
            }

            parsedClasses.add({
              'id': id,
              'name': name,
              'board_id': boardId,
              'board_name': boardName,
            });
          } else {
            parsedClasses.add({'id': e.toString(), 'name': e.toString()});
          }
        }

        final parsedBoards =
            boardMap.entries
                .map((entry) => {'id': entry.key, 'name': entry.value})
                .toList()
              ..sort(
                (a, b) => a['name'].toString().compareTo(b['name'].toString()),
              );

        setState(() {
          _classes = parsedClasses;
          _boards = parsedBoards;
          _isLoadingClasses = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingClasses = false;
          _classes = [];
          _boards = [];
        });
      }
    }
  }

  List<Map<String, dynamic>> get _filteredClasses {
    if (_selectedBoard == null) return _classes;
    return _classes
        .where((c) => c['board_id']?.toString() == _selectedBoard)
        .toList();
  }

  void _setupArrowAnimation() {
    _arrowAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _arrowAnimation = Tween<double>(begin: 0, end: 15).animate(
      CurvedAnimation(
        parent: _arrowAnimationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  void _startCarouselAutoPlay() {
    _carouselTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted || !_pageController.hasClients) return;
      if (_currentPage < _carouselImages.length - 1) {
        _currentPage++;
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      } else {
        _currentPage = 0;
        _pageController.jumpToPage(0);
      }
    });
  }

  void _scrollToForm() {
    _scrollController.animateTo(
      MediaQuery.of(context).size.height,
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _pageController.dispose();
    _carouselTimer?.cancel();
    _arrowAnimationController.dispose();
    _parentNameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _childNameController.dispose();
    _childAgeController.dispose();
    _gpCodeController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    if (_formKey.currentState!.validate()) {
      if (!_agreeToTerms) {
        ToastHelper.showError(context, 'Please agree to the Terms & Conditions');
        return;
      }

      setState(() {
        _isLoading = true;
      });

      final registerData = {
        'parent_name': _parentNameController.text.trim(),
        'email': _emailController.text.trim(),
        'mobile': _mobileController.text.trim(),
        'student_name': _childNameController.text.trim(),
        'age': _childAgeController.text.trim(),
        'class_id': _selectedClass ?? '',
        'password': _passwordController.text,
      };

      if (_gpCodeController.text.trim().isNotEmpty) {
        registerData['gp_code'] = _gpCodeController.text.trim();
      }

      final result = await AuthService.register(registerData);

      setState(() {
        _isLoading = false;
      });

      if (result['success']) {
        if (mounted) {
          final dataPayload = result['data']?['data'];
          final token = dataPayload is Map ? dataPayload['token'] : null;
          final student = dataPayload is Map ? dataPayload['student'] : null;

          if (token != null) {
            final studentName =
                (student is Map && student['student_name'] != null)
                    ? student['student_name'].toString()
                    : _childNameController.text.trim();
            ToastHelper.showSuccess(context, 'Registration Successful!');
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => MyClassScreen(studentName: studentName),
              ),
              (route) => false,
            );
          } else {
            ToastHelper.showSuccess(
              context,
              'Registration Successful. Please Login.',
            );
            Navigator.of(context).pop();
          }
        }
      } else {
        if (mounted) {
          ToastHelper.showError(context, result['message'] ?? 'Registration Failed');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        controller: _scrollController,
        physics: const ClampingScrollPhysics(),
        child: Column(
          children: [
            // Split-screen landing section
            SizedBox(
              height: screenHeight,
              child: Column(
                children: [
                  // Top half - Image Carousel
                  Expanded(
                    child: Stack(
                      children: [
                        // Image PageView
                        PageView.builder(
                          controller: _pageController,
                          physics: const ClampingScrollPhysics(),
                          onPageChanged: (index) {
                            setState(() {
                              _currentPage = index;
                            });
                          },
                          itemCount: _carouselImages.length,
                          itemBuilder: (context, index) {
                            return Container(
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.only(
                                  bottomLeft: Radius.circular(30),
                                  bottomRight: Radius.circular(30),
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: const BorderRadius.only(
                                  bottomLeft: Radius.circular(30),
                                  bottomRight: Radius.circular(30),
                                ),
                                child: Image.asset(
                                  _carouselImages[index],
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: AppColors.orangeGradient,
                                        ),
                                        borderRadius: const BorderRadius.only(
                                          bottomLeft: Radius.circular(30),
                                          bottomRight: Radius.circular(30),
                                        ),
                                      ),
                                      child: const Center(
                                        child: Icon(
                                          Icons.image,
                                          size: 80,
                                          color: Colors.white,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),

                        // Page indicators
                        Positioned(
                          bottom: 20,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              _carouselImages.length,
                              (index) =>
                                  _buildPageIndicator(index == _currentPage),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bottom half - Intro content
                  Expanded(
                    child: Container(
                      color: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 20,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Spacer(),

                          // Scroll button (moved to top)
                          GestureDetector(
                            onTap: _scrollToForm,
                            child: AnimatedBuilder(
                              animation: _arrowAnimation,
                              builder: (context, child) {
                                return Transform.translate(
                                  offset: Offset(0, _arrowAnimation.value),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryOrange,
                                      borderRadius: BorderRadius.circular(30),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primaryOrange
                                              .withValues(alpha: 0.3),
                                          blurRadius: 20,
                                          offset: const Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Scroll Up to Signup',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Icon(
                                          Icons.keyboard_arrow_up_rounded,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),

                          const Spacer(),

                          // Logo
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: AppColors.primaryOrange.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Image.asset(
                              'assets/images/logo.png',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return const Icon(
                                  Icons.school,
                                  size: 50,
                                  color: AppColors.primaryOrange,
                                );
                              },
                            ),
                          ),

                          const Spacer(),

                          // Title + Subtitle group
                          Column(
                            children: [
                              const Text(
                                'Make Your Future',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkNavy,
                                ),
                                textAlign: TextAlign.center,
                              ),

                              const SizedBox(height: 6),

                              const Text(
                                'Join the Schoolwala community',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textGray,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),

                          const Spacer(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Registration form section
            _buildRegistrationForm(),
          ],
        ),
      ),
    );
  }

  Widget _buildPageIndicator(bool isActive) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 8,
      width: isActive ? 24 : 8,
      decoration: BoxDecoration(
        color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  Widget _buildRegistrationForm() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white,
            AppColors.inputBackground.withValues(alpha: 0.45),
          ],
        ),
      ),
      child: SafeArea(
        top: true,
        bottom: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            children: [
              // Header
              SizedBox(
                width: 58,
                height: 58,
                child: Image.asset(
                  'assets/images/logo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.school_rounded,
                      size: 36,
                      color: AppColors.primaryOrange,
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Create Account',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkNavy,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Fill in the details below to join Schoolwala',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textGray,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),

              // Form Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.inputBorder.withValues(alpha: 0.8),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.darkNavy.withValues(alpha: 0.05),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                // Parent's Name
                CustomTextField(
                  controller: _parentNameController,
                  label: "Parent's Name",
                  hintText: "Enter Parent's Name",
                  prefixIcon: Icons.person_outline,
                  isRequired: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please enter parent's name";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Email Address
                CustomTextField(
                  controller: _emailController,
                  label: 'Email Address',
                  hintText: 'sosi@gmail.com',
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.email_outlined,
                  isRequired: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!RegExp(
                      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                    ).hasMatch(value)) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Mobile Number
                CustomTextField(
                  controller: _mobileController,
                  label: 'Mobile Number',
                  hintText: '1234567890',
                  keyboardType: TextInputType.phone,
                  prefixIcon: Icons.phone_outlined,
                  isRequired: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter mobile number';
                    }
                    if (value.length != 10) {
                      return 'Please enter a valid 10-digit mobile number';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Student's Name
                CustomTextField(
                  controller: _childNameController,
                  label: "Student's Name",
                  hintText: "Enter Student's Name",
                  prefixIcon: Icons.child_care_outlined,
                  isRequired: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please enter Student's name";
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Student's Age
                CustomTextField(
                  controller: _childAgeController,
                  label: "Student's Age",
                  hintText: "Enter Student's Age",
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.cake_outlined,
                  isRequired: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return "Please enter Student's age";
                    }
                    final age = int.tryParse(value);
                    if (age == null || age < 3 || age > 30) {
                      return 'Please enter a valid age (3-30)';
                    }
                    return null;
                  },
                ),

                if (_boards.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text.rich(
                    TextSpan(
                      text: 'Select Board',
                      style: AppTextStyles.inputLabel,
                      children: const [
                        TextSpan(
                          text: ' *',
                          style: TextStyle(
                            color: AppColors.primaryOrange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedBoard,
                    isExpanded: true,
                    decoration: InputDecoration(
                      hintText: 'Choose Board',
                      hintStyle: TextStyle(
                        fontSize: 16,
                        color: AppColors.textGray.withValues(alpha: 0.5),
                      ),
                      prefixIcon: const Icon(
                        Icons.account_balance_outlined,
                        color: AppColors.textGray,
                        size: 22,
                      ),
                      filled: true,
                      fillColor: AppColors.inputBackground,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.primaryOrange,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                    items:
                        _boards.map<DropdownMenuItem<String>>((board) {
                          return DropdownMenuItem<String>(
                            value: board['id'].toString(),
                            child: Text(
                              board['name'].toString(),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          );
                        }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedBoard = newValue;
                        final stillValid = _filteredClasses.any(
                          (c) => c['id'].toString() == _selectedClass,
                        );
                        if (!stillValid) {
                          _selectedClass = null;
                        }
                      });
                    },
                    validator: (value) {
                      if (_boards.isNotEmpty && value == null) {
                        return 'Please select a board';
                      }
                      return null;
                    },
                  ),
                ],

                const SizedBox(height: 16),

                // Select Class Dropdown
                Text.rich(
                  TextSpan(
                    text: 'Select Class',
                    style: AppTextStyles.inputLabel,
                    children: const [
                      TextSpan(
                        text: ' *',
                        style: TextStyle(
                          color: AppColors.primaryOrange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _isLoadingClasses
                    ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(8.0),
                        child: CircularProgressIndicator(),
                      ),
                    )
                    : DropdownButtonFormField<String>(
                      key: ValueKey(_selectedBoard),
                      initialValue: _selectedClass,
                      isExpanded: true,
                      decoration: InputDecoration(
                        hintText: 'Choose Class',
                        hintStyle: TextStyle(
                          fontSize: 16,
                          color: AppColors.textGray.withValues(alpha: 0.5),
                        ),
                        prefixIcon: const Icon(
                          Icons.school_outlined,
                          color: AppColors.textGray,
                          size: 22,
                        ),
                        filled: true,
                        fillColor: AppColors.inputBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.primaryOrange,
                            width: 2,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                      ),
                      items:
                          _filteredClasses.map<DropdownMenuItem<String>>((
                            Map<String, dynamic> classItem,
                          ) {
                            final className = classItem['name'].toString();
                            final boardName =
                                classItem['board_name']?.toString();
                            final displayName =
                                (boardName != null && _selectedBoard == null)
                                    ? '$className ($boardName)'
                                    : className;
                            return DropdownMenuItem<String>(
                              value: classItem['id'].toString(),
                              child: Text(
                                displayName,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            );
                          }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedClass = newValue;
                        });
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Please select a class';
                        }
                        return null;
                      },
                    ),

                const SizedBox(height: 16),

                // Password
                CustomTextField(
                  controller: _passwordController,
                  label: 'Password',
                  hintText: '••••••••',
                  obscureText: _obscurePassword,
                  prefixIcon: Icons.lock_outline,
                  isRequired: true,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.textGray,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // GP Code (Optional) - placed at last
                CustomTextField(
                  controller: _gpCodeController,
                  label: 'GP Code (Optional)',
                  hintText: 'Enter GP Code (e.g. GPALL001)',
                  prefixIcon: Icons.qr_code_outlined,
                  isRequired: false,
                ),



                const SizedBox(height: 16),

                // Terms and Conditions
                Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _agreeToTerms,
                        onChanged: (value) {
                          setState(() {
                            _agreeToTerms = value ?? false;
                          });
                        },
                        activeColor: AppColors.primaryOrange,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Wrap(
                        children: [
                          const Text(
                            'I agree to the ',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textGray,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              // Open Terms & Conditions
                            },
                            child: const Text(
                              'Terms & Conditions',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.primaryOrange,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                // Sign Up Button
                _isLoading
                    ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryOrange,
                      ),
                    )
                    : CustomButton(text: 'Sign Up', onPressed: _handleSignUp),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Already have account link
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Already have an account? ',
                    style: TextStyle(fontSize: 14, color: AppColors.textGray),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(50, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Login',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryOrange,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
