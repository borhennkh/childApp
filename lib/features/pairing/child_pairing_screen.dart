import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/onboarding_service.dart';
import '../../core/models/api_error.dart';
import '../onboarding/onboarding_page.dart';
import '../home/home_screen.dart';

/// Child App Pairing Screen
/// First screen shown when launching SmartScreens Kids
/// Allows child to connect their device to parent's account
class ChildPairingScreen extends StatefulWidget {
  const ChildPairingScreen({super.key});

  @override
  State<ChildPairingScreen> createState() => _ChildPairingScreenState();
}

class _ChildPairingScreenState extends State<ChildPairingScreen> with SingleTickerProviderStateMixin {
  // Color Palette
  static const Color primaryViolet = Color(0xFF7A5AF8);
  static const Color lightVioletTint = Color(0xFFEFEBFD);
  static const Color pageBackground = Color(0xFFFFFFFF);
  static const Color surfaceBackground = Color(0xFFF6F5FA);
  static const Color borderColor = Color(0xFFECEAF5);
  static const Color darkText = Color(0xFF2D1B69);
  static const Color mutedText = Color(0xFF9893B4);
  static const Color successGreen = Color(0xFF388E3C);
  static const Color errorRed = Color(0xFFD32F2F);
  static const Color errorTint = Color(0xFFFFEBEE);

  // OTP Input State
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  final OnboardingService _onboardingService = OnboardingService();
  
  String? _errorMessage;
  bool _isLoading = false;

  // Entry Animation
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    
    // Initialize entry animation
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOut));
    
    // Start animation
    _animationController.forward();
    
    // Auto-focus first OTP box
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _onOtpChanged(int index, String value) {
    // Clear error when user starts typing
    if (_errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }

    if (value.isNotEmpty) {
      // Move to next box
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        // All boxes filled, auto-submit
        _focusNodes[index].unfocus();
        _submitCode();
      }
    }
  }

  String _getOtpCode() {
    return _controllers.map((controller) => controller.text).join();
  }

  Future<void> _submitCode() async {
    final code = _getOtpCode();
    
    if (code.length != 6) {
      setState(() {
        _errorMessage = 'Please enter all 6 digits';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Call real API
      final authService = context.read<AuthService>();
      await authService.authenticate(code: code);
      
      if (!mounted) return;
      
      // Check if onboarding is complete
      final hasCompletedOnboarding = await _onboardingService.isOnboardingComplete();
      
      // Navigate to appropriate screen
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => hasCompletedOnboarding
              ? const HomePage()
              : const OnboardingPage(),
        ),
      );
    } on ApiError catch (error) {
      // API error with user-friendly message
      if (mounted) {
        setState(() {
          _errorMessage = error.userFriendlyMessage;
          _isLoading = false;
        });
      }
    } catch (error) {
      // Unexpected error
      if (mounted) {
        setState(() {
          _errorMessage = 'An unexpected error occurred. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  void _showQrComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('QR scanning coming soon!'),
        backgroundColor: mutedText,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    _buildHeroBanner(),
                    const SizedBox(height: 28),
                    _buildStepTracker(),
                    const SizedBox(height: 24),
                    
                    // "Or" Divider
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 0),
                      child: Row(
                        children: [
                          const Expanded(child: Divider(color: borderColor)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'or',
                              style: TextStyle(
                                fontSize: 13,
                                color: mutedText,
                              ),
                            ),
                          ),
                          const Expanded(child: Divider(color: borderColor)),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // QR Code Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _showQrComingSoon,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryViolet,
                          side: const BorderSide(color: primaryViolet, width: 2),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          minimumSize: const Size(double.infinity, 52),
                        ),
                        icon: const Icon(Icons.qr_code_scanner, size: 22),
                        label: const Text(
                          'Scan QR Code from parent app',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Primary Action Button
                    _buildPrimaryButton(),
                    
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [lightVioletTint, Color(0xFFF5F3FE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SmartScreens',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: primaryViolet,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: primaryViolet,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Kids',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: pageBackground,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Welcome to\nSmartScreens Kids',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Connect with your parent\'s app to get started.',
                      style: TextStyle(
                        fontSize: 13,
                        color: mutedText,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: pageBackground.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.phone_android,
                  size: 30,
                  color: primaryViolet,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 3,
                decoration: BoxDecoration(
                  color: primaryViolet,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 6,
                height: 3,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 6,
                height: 3,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepTracker() {
    return Column(
      children: [
        _buildStep(
          stepNumber: 1,
          title: 'SmartScreens Kids is ready',
          subtitle: 'You\'ve already installed this app — great!',
          isCompleted: true,
          hasConnector: true,
        ),
        _buildStep(
          stepNumber: 2,
          title: 'Get the code from the parent app',
          subtitle: null,
          isCompleted: false,
          hasConnector: true,
          content: _buildInfoCard(),
        ),
        _buildStep(
          stepNumber: 3,
          title: 'Enter the 6-digit code',
          subtitle: null,
          isCompleted: false,
          hasConnector: false,
          content: _buildPairingInput(),
        ),
      ],
    );
  }

  Widget _buildStep({
    required int stepNumber,
    required String title,
    String? subtitle,
    required bool isCompleted,
    required bool hasConnector,
    Widget? content,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step number and connector
          Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isCompleted ? successGreen : lightVioletTint,
                  shape: BoxShape.circle,
                  border: isCompleted ? null : Border.all(color: primaryViolet, width: 2),
                ),
                child: Center(
                  child: isCompleted
                      ? const Icon(Icons.check, color: pageBackground, size: 18)
                      : Text(
                          '$stepNumber',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: primaryViolet,
                          ),
                        ),
                ),
              ),
              if (hasConnector)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    color: isCompleted ? lightVioletTint : borderColor,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          // Step content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: hasConnector ? 20 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: mutedText,
                      ),
                    ),
                  ],
                  if (content != null) ...[
                    const SizedBox(height: 12),
                    content,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: surfaceBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: lightVioletTint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.info_outline,
              color: primaryViolet,
              size: 16,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Ask your parent to open SmartScreens, go to your child profile, and tap \'Generate Code\'. They will see a 6-digit code — enter it below.',
              style: TextStyle(
                fontSize: 13,
                color: darkText,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPairingInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Label for pairing code
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '6-Digit Pairing Code',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
        ),
        
        // OTP Input Boxes
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int i = 0; i < 6; i++) ...[
              _buildOtpBox(i),
              if (i < 5) const SizedBox(width: 6),
            ]
          ],
        ),
        
        // Error Banner
        if (_errorMessage != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: errorTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: errorRed),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: errorRed, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: errorRed,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOtpBox(int index) {
    return Container(
      width: 42,
      height: 52,
      decoration: BoxDecoration(
        color: _controllers[index].text.isEmpty ? pageBackground : lightVioletTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _focusNodes[index].hasFocus
              ? primaryViolet
              : (_errorMessage != null ? errorRed : borderColor),
          width: _focusNodes[index].hasFocus ? 2 : 1.5,
        ),
        boxShadow: _focusNodes[index].hasFocus
            ? [
                BoxShadow(
                  color: primaryViolet.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : [],
      ),
      child: TextField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: darkText,
        ),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(
          border: InputBorder.none,
          counterText: '',
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (value) => _onOtpChanged(index, value),
      ),
    );
  }

  Widget _buildPrimaryButton() {
    final allFilled = _controllers.every((controller) => controller.text.isNotEmpty);
    
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading || !allFilled ? null : _submitCode,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryViolet,
          foregroundColor: pageBackground,
          disabledBackgroundColor: borderColor,
          disabledForegroundColor: mutedText,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(pageBackground),
                ),
              )
            : const Text(
                'Connect to Parent',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
