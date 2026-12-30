import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/pages/orders/order_tracking_page.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart' as app_auth;
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/providers/notification_provider.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NotificationProvider>().markAllAsRead();
      }
    });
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
        ),
        child: Column(
          children: [
            // Üst Orijinal Gelsin Mor Başlık Alanı (Kararma olmadan temiz mor)
            Container(
              color: const Color(0xFF531ABF),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                  child: SizedBox(
                    height: 38,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          left: 0,
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                            ),
                          ),
                        ),
                        // Ortalanmış Sarı gelsin Logosu
                        Center(
                          child: Text(
                            "gelsin",
                            style: GoogleFonts.nunito(
                              color: const Color(0xFFFFD500),
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Gövde Alanı - Düz Temiz Bağlantı
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Color(0xFFF9F7FC),
                ),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('notifications')
              .limit(150)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF2B0F6B),
                  strokeWidth: 2.5,
                ),
              );
            }

            final isRu = langProvider.selectedLang == 'RU';
            final isTr = langProvider.selectedLang == 'TR';
            final authProvider = context.watch<app_auth.AuthProvider>();
            final currentUid = FirebaseAuth.instance.currentUser?.uid ?? authProvider.userId;

            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline_rounded, size: 48, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    Text(
                      isRu ? "Произошла ошибка" : "Ýalňyşlyk ýüze çykdy",
                      style: GoogleFonts.nunito(color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              );
            }

            final docs = (snapshot.data?.docs ?? []).where((doc) {
              final data = doc.data() as Map<String, dynamic>? ?? {};
              return NotificationProvider.isForUser(
                data,
                currentUid,
                currentPhone: authProvider.phone,
              );
            }).toList()
              ..sort((a, b) {
                final aData = a.data() as Map<String, dynamic>? ?? {};
                final bData = b.data() as Map<String, dynamic>? ?? {};
                final aTs = (aData['timestamp'] as Timestamp?)?.millisecondsSinceEpoch ??
                    DateTime.now().millisecondsSinceEpoch;
                final bTs = (bData['timestamp'] as Timestamp?)?.millisecondsSinceEpoch ??
                    DateTime.now().millisecondsSinceEpoch;
                return bTs.compareTo(aTs);
              });

            if (docs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2B0F6B).withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.notifications_off_outlined, size: 48, color: Color(0xFF2B0F6B)),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isRu ? "Нет уведомлений" : "Bildiriş ýok",
                      style: GoogleFonts.nunito(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF130A2A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isRu ? "Здесь будут отображаться новые уведомления" : "Size degişli täze bildirişler bu ýerde bolar",
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        langProvider.translate('notifications'),
                        style: GoogleFonts.nunito(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF130A2A),
                          letterSpacing: -0.5,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD500).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          "${docs.length}",
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF130A2A),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    physics: const BouncingScrollPhysics(),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                final data = docs[index].data() as Map<String, dynamic>;
                final typeStr = (data['type'] ?? '').toString();
                final isReviewReply = typeStr == 'review_reply';
                final isReviewSubmitted = typeStr == 'review_submitted';
                final isReviewNotif = isReviewReply || isReviewSubmitted;
                final orderId = (data['orderId'] ?? '').toString().trim();
                final customerComment = (data['customerComment'] ?? '').toString().trim();
                final title = (isRu
                        ? (data['titleRu'] ?? data['title'])
                        : (isTr ? (data['titleTr'] ?? data['title']) : data['title']))
                    ?.toString() ??
                    (isRu ? 'Уведомление' : 'Bildiriş');
                final body = (isRu
                        ? (data['bodyRu'] ?? data['body'])
                        : (isTr ? (data['bodyTr'] ?? data['body']) : data['body']))
                    ?.toString() ??
                    '';
                final timestamp = data['timestamp'] as Timestamp?;
                
                String timeString = "";
                if (timestamp != null) {
                  timeString = DateFormat('dd.MM.yyyy HH:mm').format(timestamp.toDate());
                }

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isReviewNotif ? const Color(0xFFDDD6FE) : Colors.white,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: orderId.isNotEmpty
                          ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => OrderTrackingPage(orderId: orderId),
                                ),
                              );
                            }
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: (isReviewNotif ? const Color(0xFF531ABF) : const Color(0xFF2B0F6B))
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                isReviewReply
                                    ? Icons.mark_chat_read_rounded
                                    : (isReviewSubmitted ? Icons.rate_review_rounded : Icons.notifications_active_rounded),
                                color: isReviewNotif ? const Color(0xFF531ABF) : const Color(0xFF2B0F6B),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: GoogleFonts.nunito(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14.5,
                                            color: const Color(0xFF130A2A),
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFFFD500),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (isReviewNotif && customerComment.isNotEmpty) ...[
                                    const SizedBox(height: 5),
                                    Text(
                                      '"$customerComment"',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.nunito(
                                        fontSize: 12,
                                        fontStyle: FontStyle.italic,
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                  if (body.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      body,
                                      style: GoogleFonts.nunito(
                                        fontSize: 13.5,
                                        color: isReviewNotif ? const Color(0xFF1E0A45) : const Color(0xFF4B435C),
                                        height: 1.35,
                                        fontWeight: isReviewNotif ? FontWeight.w600 : FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                  if (timeString.isNotEmpty || (isReviewNotif && orderId.isNotEmpty)) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        if (timeString.isNotEmpty) ...[
                                          Icon(Icons.access_time_rounded, size: 12, color: Colors.grey.shade400),
                                          const SizedBox(width: 4),
                                          Text(
                                            timeString,
                                            style: GoogleFonts.nunito(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.grey.shade400,
                                            ),
                                          ),
                                        ],
                                        const Spacer(),
                                        if (isReviewNotif && orderId.isNotEmpty)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF5F3FF),
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(color: const Color(0xFFDDD6FE)),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  isRu ? "К заказу" : (isTr ? "Siparişe git" : "Sargyda geç"),
                                                  style: GoogleFonts.nunito(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                    color: const Color(0xFF531ABF),
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                const Icon(Icons.chevron_right_rounded, size: 14, color: Color(0xFF531ABF)),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    },
  ),
),
),
],
),
),
);
  }
}
