import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/ticker_announcement_model.dart';
import '../../profile/profile_page.dart';

class TickerAnnouncementBar extends StatefulWidget {
  final List<TickerAnnouncement> announcements;
  final VoidCallback? onTap;

  const TickerAnnouncementBar({
    super.key,
    required this.announcements,
    this.onTap,
  });

  @override
  State<TickerAnnouncementBar> createState() => _TickerAnnouncementBarState();
}

class _TickerAnnouncementBarState extends State<TickerAnnouncementBar> {
  int _currentIndex = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant TickerAnnouncementBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.announcements.length != widget.announcements.length) {
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.announcements.length > 1) {
      _timer = Timer.periodic(const Duration(milliseconds: 3800), (timer) {
        if (!mounted) return;
        setState(() {
          _currentIndex = (_currentIndex + 1) % widget.announcements.length;
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _handleTap(TickerAnnouncement announcement) {
    if (widget.onTap != null) {
      widget.onTap!();
      return;
    }

    final target = announcement.target.toLowerCase();
    if (target.contains('wallet') || target.contains('balans') || target.contains('referral')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ProfilePage()),
      );
    } else {
      // General feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Text(announcement.icon, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  announcement.text,
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF2B0F6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.announcements.isEmpty) {
      return const SizedBox.shrink();
    }

    final current = widget.announcements[_currentIndex % widget.announcements.length];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _handleTap(current),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFF7F4FD),
                  Color(0xFFFFFDF2),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF5D3EBC).withValues(alpha: 0.16),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5D3EBC).withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Animated Icon Badge
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD500).withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    current.icon.isNotEmpty ? current.icon : '⚡',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),

                // Transitioning text
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    transitionBuilder: (child, animation) {
                      final inAnim = Tween<Offset>(
                        begin: const Offset(0, 0.7),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ));
                      return ClipRect(
                        child: SlideTransition(
                          position: inAnim,
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: Align(
                      alignment: Alignment.centerLeft,
                      key: ValueKey<int>(_currentIndex),
                      child: Text(
                        current.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunito(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF2B0F6B),
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 4),

                // Arrow indicator
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: const Color(0xFF5D3EBC).withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
