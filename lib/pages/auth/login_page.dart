import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mugut_gelsin/pages/auth/register_page.dart';
import 'package:mugut_gelsin/pages/profile/privacy_policy_page.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoginPage extends StatefulWidget {
  final bool isFromCheckout;
  const LoginPage({super.key, this.isFromCheckout = false});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _phoneController = TextEditingController();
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
    _phoneController.dispose();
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

  void _login() async {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final authProvider = Provider.of<app_auth.AuthProvider>(context, listen: false);
    
    if (_phoneController.text.isEmpty) {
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
        await authProvider.signInWithOTP(_codeController.text.trim());
        try {
          final prefs = await SharedPreferences.getInstance();
          final alreadyPrompted = prefs.getBool('notification_permission_prompted_v1') ?? false;
          if (!alreadyPrompted) {
            await prefs.setBool('show_notification_prompt_after_auth', true);
          }
        } catch (_) {}
        SystemChrome.setSystemUIOverlayStyle(
          const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.dark,
          ),
        );
        if (mounted) {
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
    final langProvider = Provider.of<LanguageProvider>(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFF531ABF),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.dark,
          systemNavigationBarDividerColor: Colors.transparent,
        ),
        child: Stack(
          children: [
            // Brand Logo Header (Top Half)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.of(context).size.height * 0.50,
              child: Container(
                color: const Color(0xFF531ABF),
              alignment: const Alignment(0, -0.3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "gelsin",
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w900,
                      fontSize: 42,
                      letterSpacing: -0.8,
                      color: const Color(0xFFFFD500),
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    "seniň üçin",
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Close button (X)
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 12,
            child: IconButton(
              icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          
          // Bottom Sheet Content
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.55,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    // Drag handle
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Language Toggle
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade200),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildLangButton(context, 'TM', 'TM'),
                          _buildLangButton(context, 'RU', 'RU'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    // Title
                    Text(
                      _codeSent ? langProvider.get('verify_code') : langProvider.get('welcome'),
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF2E1A47),
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    // Subtitle
                    Text(
                      _codeSent 
                        ? langProvider.get('sms_sent_to').replaceAll('{phone}', "$_countryCode${_phoneController.text}") 
                        : langProvider.get('welcome_subtitle'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 32),
                    
                    // Input Field
                    if (!_codeSent) 
                      Container(
                        height: 56,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                _countryCode,
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2E1A47),
                                ),
                              ),
                            ),
                            Container(width: 1, height: 24, color: Colors.grey.shade300),
                            Padding(
                              padding: const EdgeInsets.only(left: 16, right: 8),
                              child: Icon(Icons.phone_rounded, color: const Color(0xFF6B528B), size: 20),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2E1A47),
                                ),
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  hintText: langProvider.translate('phone_hint') != 'phone_hint' ? langProvider.translate('phone_hint') : "Telefon belgiňiz",
                                  hintStyle: TextStyle(
                                    fontFamily: 'Nunito',
                                    color: Colors.grey[400],
                                    fontWeight: FontWeight.normal,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else 
                      Container(
                        height: 56,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: TextField(
                          controller: _codeController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          maxLength: 6,
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E1A47),
                            letterSpacing: 8,
                          ),
                          decoration: InputDecoration(
                            counterText: "",
                            border: InputBorder.none,
                            hintText: "******",
                            hintStyle: TextStyle(
                              color: Colors.grey[300],
                              letterSpacing: 8,
                            ),
                          ),
                        ),
                      ),
                      
                    const SizedBox(height: 24),
                    
                    // Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD500), // Yellow
                          foregroundColor: const Color(0xFF2E1A47), // Dark Purple text
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(color: Color(0xFF2E1A47), strokeWidth: 3),
                              )
                            : Text(
                                _codeSent
                                    ? langProvider.get('verify_code')
                                    : (langProvider.selectedLang == 'RU' ? "Отправить код" : "Kod iber"),
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),


                    
                    if (_codeSent) ...[
                      const SizedBox(height: 16),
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
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () {
                          _resendTimer?.cancel();
                          setState(() {
                            _codeSent = false;
                            _canResend = false;
                            _codeController.clear();
                          });
                        },
                        child: Text(
                          langProvider.selectedLang == 'RU' ? "Изменить номер телефона" : "Telefon belgisini üýtget", 
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    
                    if (!_codeSent) ...[
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.verified_user_outlined, size: 16, color: Colors.grey[500]),
                          const SizedBox(width: 6),
                          Flexible(
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: TextStyle(fontFamily: 'Nunito', fontSize: 12, color: Colors.grey[600]),
                                children: [
                                  TextSpan(text: langProvider.selectedLang == 'RU' ? "Продолжая, вы принимаете " : "Dowam etmek bilen "),
                                  TextSpan(
                                    text: langProvider.selectedLang == 'RU'
                                        ? "Политику конфиденциальности"
                                        : (langProvider.selectedLang == 'TR' ? "Gizlilik Politikası" : "Gizlinlik syýasaty"),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF531ABF),
                                      decoration: TextDecoration.underline,
                                    ),
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
                                        );
                                      },
                                  ),
                                  TextSpan(text: langProvider.selectedLang == 'RU' ? "." : " şertlerini kabul edýärsiňiz."),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 24),
                      GestureDetector(
                        onTap: () async {
                          if (widget.isFromCheckout) {
                            final res = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const RegisterPage(isFromCheckout: true),
                              ),
                            );
                            if (res == true && context.mounted) {
                              Navigator.pop(context, true);
                            }
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const RegisterPage()),
                            );
                          }
                        },
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(fontFamily: 'Nunito', fontSize: 14, color: Color(0xFF6B7280)),
                            children: [
                              TextSpan(text: langProvider.selectedLang == 'RU' ? "Нет аккаунта? " : "Hasabyňyz ýokmy? "),
                              TextSpan(
                                text: langProvider.selectedLang == 'RU' ? "Зарегистрироваться" : "Hasap açyň",
                                style: const TextStyle(color: Color(0xFF531ABF), fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildLangButton(BuildContext context, String code, String label) {
    final langProvider = Provider.of<LanguageProvider>(context);
    bool isSelected = langProvider.selectedLang == code;
    return InkWell(
      onTap: () {
        langProvider.setLanguage(code);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFD500) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Nunito',
            color: isSelected ? const Color(0xFF2E1A47) : Colors.grey[500],
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
