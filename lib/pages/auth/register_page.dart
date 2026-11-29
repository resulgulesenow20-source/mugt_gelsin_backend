import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/pages/auth/login_page.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RegisterPage extends StatefulWidget {
  final bool isFromCheckout;
  const RegisterPage({super.key, this.isFromCheckout = false});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _referralCodeController = TextEditingController();
  final _codeController = TextEditingController();
  bool _isLoading = false;
  bool _codeSent = false;
  final String _countryCode = "+993"; 
  Timer? _resendTimer;
  int _resendCountdown = 120;
  bool _canResend = false;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _referralCodeController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() {
      _resendCountdown = 120;
      _canResend = false;
    });
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCountdown > 1) {
        if (mounted) {
          setState(() {
            _resendCountdown--;
          });
        }
      } else {
        timer.cancel();
        if (mounted) {
          setState(() {
            _resendCountdown = 0;
            _canResend = true;
          });
        }
      }
    });
  }

  void _resendCode() async {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final authProvider = Provider.of<app_auth.AuthProvider>(context, listen: false);

    setState(() {
      _isLoading = true;
      _codeController.clear();
    });

    String fullPhone = "$_countryCode${_phoneController.text.trim().replaceAll(' ', '')}";
    await authProvider.verifyPhoneNumber(
      phoneNumber: fullPhone,
      onCodeSent: (verificationId) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          _startResendTimer();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF16A34A),
              content: Text(langProvider.get('code_sent_msg')),
            ),
          );
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _canResend = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error), backgroundColor: Colors.red),
          );
        }
      },
    );
  }

  void _register() async {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final authProvider = Provider.of<app_auth.AuthProvider>(context, listen: false);

    if (_nameController.text.isEmpty || _phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(langProvider.translate('fill_all_fields'))),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      String fullPhone = "$_countryCode${_phoneController.text.trim().replaceAll(' ', '')}";

      if (!_codeSent) {
        await authProvider.verifyPhoneNumber(
          phoneNumber: fullPhone,
          onCodeSent: (verificationId) {
            if (mounted) {
              setState(() {
                _codeSent = true;
                _isLoading = false;
              });
              _startResendTimer();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(langProvider.get('code_sent_msg'))),
              );
            }
          },
          onError: (error) {
            if (mounted) {
              setState(() => _isLoading = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(error), backgroundColor: Colors.red),
              );
            }
          },
        );
      } else {
        if (_codeController.text.isEmpty) {
          throw langProvider.get('enter_code_error');
        }
        await authProvider.signInWithOTP(
          _codeController.text.trim(),
          name: _nameController.text.trim(),
          referralCode: _referralCodeController.text.trim(),
        );
        try {
          final prefs = await SharedPreferences.getInstance();
          final alreadyPrompted = prefs.getBool('notification_permission_prompted_v1') ?? false;
          if (!alreadyPrompted) {
            await prefs.setBool('show_notification_prompt_after_auth', true);
          }
        } catch (_) {}
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(langProvider.translate('register_success'))),
          );
          try {
            Provider.of<NavigationProvider>(context, listen: false).triggerHomeReset();
          } catch (_) {}

          if (widget.isFromCheckout) {
            Navigator.of(context).pop(true);
          } else {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).popUntil((route) => route.isFirst);
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _canResend = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        if (_codeSent) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(langProvider.translate('register_title')),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Text(
              langProvider.translate('create_account'),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              langProvider.translate('register_desc'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 32),

            if (!_codeSent) ...[
              _buildTextField(
                controller: _nameController,
                hintText: langProvider.translate('full_name'),
                icon: Icons.person_outline,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _phoneController,
                hintText: langProvider.translate('phone_label'),
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                maxLength: 8,
                counterText: "",
                prefix: Container(
                  width: 70,
                  alignment: Alignment.center,
                  child: const Text(
                    "+993",
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.sms_outlined, color: AppColors.primary, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      langProvider.get('verify_code'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      langProvider.get('sms_sent_to').replaceAll('{phone}', "$_countryCode${_phoneController.text}"),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 6,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 10,
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        counterText: "",
                        hintText: "******",
                        hintStyle: const TextStyle(color: Colors.grey),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _referralCodeController,
                      hintText: langProvider.selectedLang == 'RU'
                          ? "Код приглашения (необязательно)"
                          : (langProvider.selectedLang == 'TR'
                              ? "Davet Kodu (İsteğe bağlı)"
                              : "Çakylyk kody (islige bagly)"),
                      icon: Icons.card_giftcard_rounded,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _register,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD500),
                  foregroundColor: const Color(0xFF531ABF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(color: Color(0xFF531ABF), strokeWidth: 3),
                      )
                    : Text(
                        _codeSent ? langProvider.get('verify_and_register') : langProvider.translate('register_title'),
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF531ABF),
                        ),
                      ),
              ),
            ),

            // Demo / Test Girişi Rozeti

            if (_codeSent) ...[
              const SizedBox(height: 12),
              if (_canResend)
                TextButton.icon(
                  onPressed: _isLoading ? null : _resendCode,
                  icon: const Icon(Icons.refresh_rounded, size: 18, color: Color(0xFF531ABF)),
                  label: Text(
                    langProvider.selectedLang == 'RU' ? "Отправить код повторно" : "Kody gaýtadan iber",
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      color: Color(0xFF531ABF),
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.timer_outlined, size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(
                      langProvider.selectedLang == 'RU'
                          ? "Повторить через: ${(_resendCountdown ~/ 60).toString().padLeft(2, '0')}:${(_resendCountdown % 60).toString().padLeft(2, '0')}"
                          : "Gaýtadan ibermek: ${(_resendCountdown ~/ 60).toString().padLeft(2, '0')}:${(_resendCountdown % 60).toString().padLeft(2, '0')}",
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () {
                  _resendTimer?.cancel();
                  setState(() {
                    _codeSent = false;
                    _canResend = false;
                    _codeController.clear();
                  });
                },
                child: Text(langProvider.get('update'), style: const TextStyle(color: AppColors.textSecondary)),
              ),
            ],
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  langProvider.translate('already_have_account'),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                TextButton(
                  onPressed: () async {
                    if (widget.isFromCheckout) {
                      final loggedIn = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginPage(isFromCheckout: true),
                        ),
                      );
                      if (loggedIn == true && context.mounted) {
                        Navigator.pop(context, true);
                      }
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginPage()),
                      );
                    }
                  },
                  child: Text(
                    langProvider.translate('login_button'),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    Widget? prefix,
    int? maxLength,
    String? counterText,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLength: maxLength,
      decoration: InputDecoration(
        labelText: hintText,
        counterText: counterText,
        prefixIcon: prefix ?? Icon(icon, color: AppColors.textPrimary),
        filled: true,
        fillColor: Colors.grey[100],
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
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}
