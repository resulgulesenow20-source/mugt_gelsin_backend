import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/pages/auth/register_page.dart';
import 'package:mugut_gelsin/pages/profile/location_picker_page.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';

class GuestWelcomeOverlay extends StatefulWidget {
  const GuestWelcomeOverlay({super.key});

  static Future<void> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      useRootNavigator: true,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (context) {
        return const GuestWelcomeOverlay();
      },
    );

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    if (result == true && context.mounted) {
      final addressProvider = context.read<AddressProvider>();
      await addressProvider.fetchAddresses();
      if (context.mounted && addressProvider.addresses.isEmpty) {
        // Ilk once Getir yaly interaktiw harita acylsyn
        await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(
            builder: (context) => const LocationPickerPage(openFormOnSelect: true),
          ),
        );
        if (context.mounted) {
          addressProvider.fetchAddresses();
        }
      }
    }
  }

  @override
  State<GuestWelcomeOverlay> createState() => _GuestWelcomeOverlayState();
}

class _GuestWelcomeOverlayState extends State<GuestWelcomeOverlay> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  final FocusNode _phoneFocusNode = FocusNode();
  final FocusNode _codeFocusNode = FocusNode();
  bool _isLoading = false;
  bool _codeSent = false;
  String _selectedRegion = "Balkan"; // Default region: Balkan
  final String _countryCode = "+993";
  Timer? _resendTimer;
  int _resendCountdown = 120;
  bool _canResend = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RegionProvider>().fetchRegions();
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneFocusNode.dispose();
    _codeFocusNode.dispose();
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
    final authProvider = context.read<AuthProvider>();
    final langProvider = context.read<LanguageProvider>();

    setState(() {
      _isLoading = true;
      _codeController.clear();
    });

    String fullPhone = "$_countryCode${_phoneController.text.trim().replaceAll(' ', '')}";
    try {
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
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _canResend = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    }
  }



  void _verifyPhone() async {
    final authProvider = context.read<AuthProvider>();
    final langProvider = context.read<LanguageProvider>();

    if (_phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(langProvider.translate('fill_all_fields'))),
      );
      return;
    }

    setState(() => _isLoading = true);

    String fullPhone = "$_countryCode${_phoneController.text.trim().replaceAll(' ', '')}";

    try {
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
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _canResend = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _submitCode() async {
    final authProvider = context.read<AuthProvider>();
    final langProvider = context.read<LanguageProvider>();
    final regionProvider = context.read<RegionProvider>();

    if (_codeController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(langProvider.get('enter_code_error'))),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await authProvider.signInWithOTP(_codeController.text.trim());
      // Save the region after successful login
      await regionProvider.setGuestRegion(_selectedRegion);
      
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
          context.read<NavigationProvider>().triggerHomeReset();
        } catch (_) {}
        Navigator.of(context, rootNavigator: true).pop(true); // Close dialog with success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final regionProvider = context.watch<RegionProvider>();

    if (regionProvider.regions.isNotEmpty && _selectedRegion == "Balkan") {
      final balkan = regionProvider.regions.where((r) => r.name.toLowerCase().contains("balkan")).firstOrNull;
      if (balkan != null) {
        _selectedRegion = balkan.name;
      } else {
        _selectedRegion = regionProvider.regions.first.name;
      }
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      elevation: 0,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E1A47).withOpacity(0.22),
              blurRadius: 30,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Bar: Language Toggle on left, Close button on right
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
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

                  // Close Button with generous touch area
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context, rootNavigator: true).pop(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.black87, size: 22),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Brand Logo (Temiz, kararma olmadan)
              Text(
                "gelsin",
                style: GoogleFonts.nunito(
                  color: const Color(0xFF531ABF),
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 16),
              
              // Title
              Text(
                _codeSent ? langProvider.get('verify_code') : langProvider.get('welcome'),
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 24,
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
              const SizedBox(height: 24),
              
              // Input Field
              if (!_codeSent) 
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300, width: 1.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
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
                      const Padding(
                        padding: EdgeInsets.only(left: 12, right: 8),
                        child: Icon(Icons.phone_rounded, color: Color(0xFF6B528B), size: 20),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _phoneController,
                          focusNode: _phoneFocusNode,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.done,
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2E1A47),
                          ),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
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
                    border: Border.all(color: Colors.grey.shade300, width: 1.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: TextField(
                    controller: _codeController,
                    focusNode: _codeFocusNode,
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
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      hintText: "******",
                      hintStyle: TextStyle(
                        color: Colors.grey[300],
                        letterSpacing: 8,
                      ),
                    ),
                  ),
                ),
                
              const SizedBox(height: 20),
              
              // Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : (_codeSent ? _submitCode : _verifyPhone),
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
                          _codeSent ? langProvider.get('verify') : (langProvider.selectedLang == 'RU' ? "Отправить код" : "Kod iber"),
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),


              
              if (_codeSent) ...[
                const SizedBox(height: 14),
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
                const SizedBox(height: 6),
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
                const SizedBox(height: 18),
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
                             TextSpan(text: langProvider.selectedLang == 'RU' ? "условия" : "şertleri", style: const TextStyle(fontWeight: FontWeight.bold)),
                             TextSpan(text: langProvider.selectedLang == 'RU' ? " соглашения." : " kabul edýärsiňiz."),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () {
                    Navigator.of(context, rootNavigator: true).pop(); // Close dialog
                    Navigator.of(context, rootNavigator: true).push(
                      MaterialPageRoute(builder: (context) => const RegisterPage()),
                    );
                  },
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(fontFamily: 'Nunito', fontSize: 14, color: Color(0xFF6B7280)),
                      children: [
                        TextSpan(text: langProvider.selectedLang == 'RU' ? "Нет аккаунта? " : "Hasabyňyz ýokmy? "),
                        TextSpan(text: langProvider.selectedLang == 'RU' ? "Зарегистрироваться" : "Hasap açyň", style: const TextStyle(color: Color(0xFF531ABF), fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLangButton(BuildContext context, String code, String label) {
    final langProvider = context.watch<LanguageProvider>();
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
