import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:mugut_gelsin/core/constants/app_colors.dart';

import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';

import 'package:google_fonts/google_fonts.dart';

class WalletProgressWidget extends StatelessWidget {
  const WalletProgressWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isLoggedIn) return const SizedBox.shrink();
    final double balance = auth.walletBalance;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8DEF8), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF2B0F6B), size: 14),
                        const SizedBox(width: 4),
                        Text(
                          "GAZANAN TMT",
                          style: GoogleFonts.nunito(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF2B0F6B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "Bonus balansyňyz",
                      style: GoogleFonts.nunito(
                        fontSize: 10,
                        color: const Color(0xFF6B7280),
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF22C55E).withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.monetization_on_rounded, color: Color(0xFF15803D), size: 12),
                    const SizedBox(width: 3),
                    Text(
                      "${balance.toInt()} TMT",
                      style: GoogleFonts.nunito(
                        color: const Color(0xFF15803D),
                        fontWeight: FontWeight.w900,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildProgressBar(balance),
        ],
      ),
    );
  }

  Widget _buildProgressBar(double currentBalance) {
    final List<int> steps = [10, 20, 30, 50];
    
    return LayoutBuilder(
      builder: (context, constraints) {
        final double progressRatio = (currentBalance.clamp(0, 50) / 50);

        return Stack(
          alignment: Alignment.center,
          children: [
            // Background line
            Container(
              height: 4,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Active progress fill
            Positioned(
              left: 0,
              child: Container(
                height: 4,
                width: constraints.maxWidth * progressRatio,
                decoration: BoxDecoration(
                  color: const Color(0xFF2B0F6B),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            // Milestone circles
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: steps.map((step) {
                final bool isReached = currentBalance >= step;
                
                return Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isReached ? const Color(0xFF2B0F6B) : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isReached ? const Color(0xFF2B0F6B) : const Color(0xFFD1D5DB),
                      width: 1.5,
                    ),
                    boxShadow: [
                      if (isReached)
                        BoxShadow(
                          color: const Color(0xFF2B0F6B).withValues(alpha: 0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                    ],
                  ),
                  child: Text(
                    step.toString(),
                    style: GoogleFonts.nunito(
                      color: isReached ? Colors.white : const Color(0xFF6B7280),
                      fontWeight: FontWeight.w800,
                      fontSize: 9.5,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      }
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
