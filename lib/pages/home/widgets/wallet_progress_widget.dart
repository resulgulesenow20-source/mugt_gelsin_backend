import 'package:flutter/material.dart';
import 'dart:async';

import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/pages/profile/profile_page.dart';

import 'package:google_fonts/google_fonts.dart';

class WalletProgressWidget extends StatelessWidget {
  const WalletProgressWidget({super.key});

  static const List<int> _milestones = [10, 15, 20, 30];

  double _computeTrackFill(double balance) {
    if (balance <= 10.0) return 0.0;
    if (balance < 15.0) {
      return ((balance - 10.0) / 5.0) * (1.0 / 3.0);
    }
    if (balance < 20.0) {
      return (1.0 / 3.0) + ((balance - 15.0) / 5.0) * (1.0 / 3.0);
    }
    if (balance < 30.0) {
      return (2.0 / 3.0) + ((balance - 20.0) / 10.0) * (1.0 / 3.0);
    }
    return 1.0;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<app_auth.AuthProvider>();
    final lang = context.watch<LanguageProvider>();
    final double balance = auth.isLoggedIn ? auth.walletBalance : 0.0;

    final String line1;
    final String line2;
    switch (lang.selectedLang) {
      case 'RU':
        line1 = "Заказывайте,";
        line2 = "копите баланс!";
        break;
      case 'TR':
        line1 = "Sipariş verin,";
        line2 = "para kazanın!";
        break;
      case 'EN':
        line1 = "Order now,";
        line2 = "earn cash!";
        break;
      default:
        line1 = "Sargyt ediň,";
        line2 = "pul gazanyň!";
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => ProfilePage.showWalletSheet(context, lang, balance),
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF6F1FF),
                  Color(0xFFEDE4FF),
                  Color(0xFFF5EFFF),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white, width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4B1BBF).withValues(alpha: 0.09),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/wallet_g_3d.png',
                    width: 40,
                    height: 40,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 7),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 88),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            line1,
                            maxLines: 1,
                            style: GoogleFonts.nunito(
                              fontSize: 11,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF3E1C8A),
                            ),
                          ),
                          Text(
                            line2,
                            maxLines: 1,
                            style: GoogleFonts.nunito(
                              fontSize: 13.5,
                              height: 1.18,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF2B0F6B),
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Container(
                      width: 1,
                      height: 34,
                      color: const Color(0xFF6B3FD0).withValues(alpha: 0.35),
                    ),
                  ),
                  Expanded(
                    child: _buildMilestoneTrack(balance),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF4B1BBF),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMilestoneTrack(double balance) {
    final double fillRatio = _computeTrackFill(balance);
    int highestReached = -1;
    for (int i = 0; i < _milestones.length; i++) {
      if (balance >= _milestones[i]) highestReached = _milestones[i];
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const double coinSize = 23.0;
        final double trackSpan = (constraints.maxWidth - coinSize).clamp(0.0, double.infinity);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: coinSize + 2,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Positioned(
                    left: coinSize / 2,
                    right: coinSize / 2,
                    child: Container(
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0D6F6),
                        borderRadius: BorderRadius.circular(3),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.7),
                          width: 0.6,
                        ),
                      ),
                    ),
                  ),
                  if (fillRatio > 0)
                    Positioned(
                      left: coinSize / 2,
                      child: Container(
                        height: 4.5,
                        width: trackSpan * fillRatio,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFD500), Color(0xFFF59E0B)],
                          ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: _milestones.map((step) {
                      final bool isReached = balance >= step;
                      return _buildCoinBadge(size: coinSize, active: isReached);
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: _milestones.map((step) {
                final bool isCurrentTarget = step == highestReached;
                final bool isReached = balance >= step;
                return Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      "$step TMT",
                      maxLines: 1,
                      style: GoogleFonts.nunito(
                        fontSize: 9.5,
                        height: 1.1,
                        fontWeight: isCurrentTarget
                            ? FontWeight.w900
                            : (isReached ? FontWeight.w700 : FontWeight.w600),
                        color: isCurrentTarget
                            ? const Color(0xFF2B0F6B)
                            : const Color(0xFF4C2D99),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCoinBadge({required double size, required bool active}) {
    if (active) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFEA61), Color(0xFFFFC700), Color(0xFFF59E0B)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.9), width: 1.1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Text(
            "g",
            style: GoogleFonts.nunito(
              fontSize: 13.5,
              height: 1.0,
              fontWeight: FontWeight.w900,
              color: const Color(0xFFB45309),
            ),
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFC5B9E2), Color(0xFFA393C9)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.1),
      ),
      child: Center(
        child: Text(
          "g",
          style: GoogleFonts.nunito(
            fontSize: 13.5,
            height: 1.0,
            fontWeight: FontWeight.w900,
            color: Colors.white.withValues(alpha: 0.92),
          ),
        ),
      ),
    );
  }
}

class CyclingMessageWidget extends StatefulWidget {
  final List<String> messages;
  const CyclingMessageWidget({Key? key, required this.messages}) : super(key: key);

  @override
  State<CyclingMessageWidget> createState() => _CyclingMessageWidgetState();
}

class _CyclingMessageWidgetState extends State<CyclingMessageWidget> {
  int _currentIndex = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(CyclingMessageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.messages != widget.messages) {
      _currentIndex = 0;
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.messages.length > 1) {
      _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
        if (mounted) {
          setState(() {
            _currentIndex = (_currentIndex + 1) % widget.messages.length;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.messages.isEmpty) return const SizedBox.shrink();
    
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.0, 0.5),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: Align(
        key: ValueKey<int>(_currentIndex),
        alignment: Alignment.centerLeft,
        child: Text(
          widget.messages[_currentIndex],
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade500,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
