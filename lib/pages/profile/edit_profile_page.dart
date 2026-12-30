import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/language_provider.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final userData = auth.userData;
    final user = auth.user;

    _nameController = TextEditingController(
      text: (userData?['name'] ?? '').toString().trim(),
    );
    _emailController = TextEditingController(
      text: (userData?['email'] ?? user?.email ?? '').toString().trim(),
    );
    _phoneController = TextEditingController(
      text: (userData?['phone'] ??
              userData?['phoneNumber'] ??
              auth.phone ??
              user?.phoneNumber ??
              '')
          .toString()
          .trim(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _updateProfile() async {
    final langProvider = context.read<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';
    final isTr = langProvider.selectedLang == 'TR';
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final Map<String, dynamic> updates = {
        'name': _nameController.text.trim(),
      };
      final emailText = _emailController.text.trim();
      if (emailText.isNotEmpty) {
        updates['email'] = emailText;
      }
      await authProvider.updateUserData(updates);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isRu
                  ? 'Профиль успешно обновлен!'
                  : (isTr ? 'Profil başarıyla güncellendi!' : langProvider.translate('profile_updated_success')),
            ),
            backgroundColor: const Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _openChangePhoneDialog() async {
    final langProvider = context.read<LanguageProvider>();
    final authProvider = context.read<AuthProvider>();
    final isRu = langProvider.selectedLang == 'RU';
    final isTr = langProvider.selectedLang == 'TR';

    final newPhoneCtrl = TextEditingController();
    final otpCodeCtrl = TextEditingController();
    String selectedCountryCode = '+993';
    bool codeSent = false;
    bool isBusy = false;
    String? inlineError;
    int resendSeconds = 0;
    Timer? countdownTimer;

    void startCountdown(void Function(VoidCallback) setDialogState, bool Function() isDialogActive) {
      countdownTimer?.cancel();
      resendSeconds = 60;
      countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!isDialogActive()) {
          timer.cancel();
          return;
        }
        setDialogState(() {
          if (resendSeconds > 0) {
            resendSeconds--;
          } else {
            timer.cancel();
          }
        });
      });
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: !isBusy,
      builder: (dialogCtx) {
        bool dialogActive = true;
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> sendOtp() async {
              final rawDigits = newPhoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
              if (rawDigits.length < 7) {
                setDialogState(() {
                  inlineError = isRu
                      ? 'Введите корректный номер телефона'
                      : (isTr ? 'Geçerli bir telefon numarası girin' : 'Dogry telefon belgisini giriziň');
                });
                return;
              }
              final String fullPhone = '$selectedCountryCode$rawDigits';
              final String currentClean = _phoneController.text.replaceAll(RegExp(r'[^0-9+]'), '');
              if (fullPhone == currentClean) {
                setDialogState(() {
                  inlineError = isRu
                      ? 'Этот номер уже привязан к вашему аккаунту'
                      : (isTr ? 'Bu numara zaten hesabınıza kayıtlı' : 'Bu belgi eýýäm häzirki belgiňiz');
                });
                return;
              }

              setDialogState(() {
                isBusy = true;
                inlineError = null;
              });

              await authProvider.verifyPhoneNumber(
                phoneNumber: fullPhone,
                forPhoneUpdate: true,
                onCodeSent: (_) {
                  if (!dialogActive) return;
                  setDialogState(() {
                    isBusy = false;
                    codeSent = true;
                    inlineError = null;
                  });
                  startCountdown(setDialogState, () => dialogActive);
                },
                onError: (err) {
                  if (!dialogActive) return;
                  setDialogState(() {
                    isBusy = false;
                    inlineError = err;
                  });
                },
              );
            }

            Future<void> verifyAndSavePhone() async {
              final code = otpCodeCtrl.text.trim();
              final rawDigits = newPhoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
              final String fullPhone = '$selectedCountryCode$rawDigits';
              if (code.length < 6) {
                setDialogState(() {
                  inlineError = isRu
                      ? 'Введите 6-значный код из SMS'
                      : (isTr ? '6 haneli SMS kodunu girin' : '6 belgili SMS kodyny giriziň');
                });
                return;
              }

              setDialogState(() {
                isBusy = true;
                inlineError = null;
              });

              try {
                await authProvider.confirmPhoneChangeWithOTP(
                  newPhone: fullPhone,
                  smsCode: code,
                );
                if (!mounted) return;
                dialogActive = false;
                countdownTimer?.cancel();
                setState(() {
                  _phoneController.text = fullPhone;
                });
                if (ctx.mounted) Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isRu
                          ? 'Номер телефона успешно обновлен!'
                          : (isTr ? 'Telefon numarası güncellendi!' : 'Telefon belgiňiz üstünlikli täzelendi!'),
                    ),
                    backgroundColor: const Color(0xFF16A34A),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              } catch (e) {
                if (!dialogActive) return;
                setDialogState(() {
                  isBusy = false;
                  inlineError = e.toString();
                });
              }
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: const BoxDecoration(
                          color: Color(0xFFEDE9FE),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          codeSent ? Icons.sms_rounded : Icons.phone_android_rounded,
                          color: const Color(0xFF531ABF),
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      codeSent
                          ? (isRu ? 'Введите код из SMS' : (isTr ? 'SMS Kodunu Girin' : 'SMS kody giriziň'))
                          : (isRu ? 'Изменить номер телефона' : (isTr ? 'Telefon Numarasını Değiştir' : 'Telefon belgisini üýtget')),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      codeSent
                          ? (isRu
                              ? 'Код отправлен на номер $selectedCountryCode${newPhoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')}'
                              : (isTr
                                  ? '$selectedCountryCode${newPhoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')} numarasına doğrulama kodu gönderildi'
                                  : '$selectedCountryCode${newPhoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')} belgisine tassyklama kody iberildi'))
                          : (isRu
                              ? 'Для смены номера на новый телефон придёт SMS-код'
                              : (isTr
                                  ? 'Numara değişikliği için yeni numaranıza doğrulama kodu gönderilecektir'
                                  : 'Belgiňizi üýtgetmek üçin täze belgiňize SMS kod iberiler')),
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 13.5,
                        color: const Color(0xFF475569),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (!codeSent) ...[
                      Container(
                        height: 54,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            PopupMenuButton<String>(
                              initialValue: selectedCountryCode,
                              onSelected: (val) => setDialogState(() => selectedCountryCode = val),
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: '+993', child: Text('🇹🇲 +993')),
                                PopupMenuItem(value: '+90', child: Text('🇹🇷 +90')),
                                PopupMenuItem(value: '+7', child: Text('🇷🇺 +7')),
                              ],
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      selectedCountryCode,
                                      style: GoogleFonts.nunito(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF1E0A45),
                                      ),
                                    ),
                                    const Icon(Icons.arrow_drop_down_rounded, color: Color(0xFF531ABF)),
                                  ],
                                ),
                              ),
                            ),
                            Container(width: 1, height: 24, color: const Color(0xFFE2E8F0)),
                            Expanded(
                              child: TextField(
                                controller: newPhoneCtrl,
                                keyboardType: TextInputType.phone,
                                enabled: !isBusy,
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                                  hintText: isRu ? '65 00 00 00' : '65 00 00 00',
                                  hintStyle: GoogleFonts.nunito(color: const Color(0xFF94A3B8)),
                                ),
                                style: GoogleFonts.nunito(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      TextField(
                        controller: otpCodeCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        enabled: !isBusy,
                        style: GoogleFonts.nunito(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 6,
                          color: const Color(0xFF1E0A45),
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '••••••',
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFF531ABF), width: 1.8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: isBusy
                                ? null
                                : () {
                                    countdownTimer?.cancel();
                                    setDialogState(() {
                                      codeSent = false;
                                      otpCodeCtrl.clear();
                                      inlineError = null;
                                    });
                                  },
                            child: Text(
                              isRu ? 'Изменить номер' : (isTr ? 'Numarayı değiştir' : 'Belgini üýtget'),
                              style: GoogleFonts.nunito(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: (isBusy || resendSeconds > 0) ? null : sendOtp,
                            child: Text(
                              resendSeconds > 0
                                  ? '${resendSeconds}s'
                                  : (isRu ? 'Отправить снова' : (isTr ? 'Tekrar gönder' : 'Gaýtadan iber')),
                              style: GoogleFonts.nunito(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF531ABF),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    if (inlineError != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Text(
                          inlineError!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFDC2626),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: isBusy ? null : (codeSent ? verifyAndSavePhone : sendOtp),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF531ABF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: isBusy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                            )
                          : Text(
                              codeSent
                                  ? (isRu ? 'Подтвердить' : (isTr ? 'Onayla' : 'Tassykla'))
                                  : (isRu ? 'Отправить код' : (isTr ? 'Kod Gönder' : 'Kod iber')),
                              style: GoogleFonts.nunito(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: isBusy
                          ? null
                          : () {
                              dialogActive = false;
                              countdownTimer?.cancel();
                              Navigator.of(ctx).pop();
                            },
                      child: Text(
                        isRu ? 'Отмена' : (isTr ? 'Vazgeç' : 'Bes et'),
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    countdownTimer?.cancel();
    newPhoneCtrl.dispose();
    otpCodeCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final isRu = langProvider.selectedLang == 'RU';
    final isTr = langProvider.selectedLang == 'TR';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          langProvider.translate('edit_profile_title'),
          style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF531ABF),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                langProvider.translate('edit_profile_subtitle'),
                style: GoogleFonts.nunito(
                  fontSize: 15.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),

              // Name Field (editable directly)
              _buildTextField(
                controller: _nameController,
                label: langProvider.translate('full_name'),
                icon: Icons.person_outline_rounded,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? langProvider.translate('name_required_error') : null,
              ),
              const SizedBox(height: 16),

              // Phone Field (tap or press Üýtget -> opens OTP verification)
              _buildTextField(
                controller: _phoneController,
                label: langProvider.translate('phone'),
                icon: Icons.phone_android_rounded,
                readOnly: true,
                onTap: _openChangePhoneDialog,
                hint: isRu
                    ? 'Для смены номера потребуется SMS-код'
                    : (isTr
                        ? 'Numara değiştirmek için SMS kodu istenir'
                        : 'Telefon belgisini üýtgetmek üçin SMS kod bilen tassyklamaly'),
                suffix: TextButton(
                  onPressed: _openChangePhoneDialog,
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFEDE9FE),
                    foregroundColor: const Color(0xFF531ABF),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text(
                    isRu ? 'Изменить' : (isTr ? 'Değiştir' : 'Üýtget'),
                    style: GoogleFonts.nunito(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Email Field (Optional!)
              _buildTextField(
                controller: _emailController,
                label: '${langProvider.translate('email_label')} (${isRu ? 'необязательно' : (isTr ? 'isteğe bağlı' : 'islege görä')})',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: (v) {
                  final trimmed = (v ?? '').trim();
                  if (trimmed.isEmpty) return null;
                  if (!trimmed.contains('@') || !trimmed.contains('.')) {
                    return langProvider.translate('email_invalid_error');
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: ElevatedButton(
            onPressed: _isLoading ? null : _updateProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF531ABF),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 17),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : Text(
                    langProvider.translate('save_changes'),
                    style: GoogleFonts.nunito(fontSize: 15.5, fontWeight: FontWeight.w800),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    bool readOnly = false,
    String? hint,
    VoidCallback? onTap,
    Widget? suffix,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      readOnly: readOnly,
      onTap: onTap,
      style: GoogleFonts.nunito(
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        labelText: label,
        helperText: hint,
        helperMaxLines: 2,
        prefixIcon: Icon(icon, color: const Color(0xFF531ABF)),
        suffixIcon: suffix != null
            ? Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [suffix],
                ),
              )
            : null,
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF531ABF), width: 2),
        ),
      ),
    );
  }
}
