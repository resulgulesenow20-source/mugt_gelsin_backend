import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mugut_gelsin/pages/orders/order_tracking_page.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/utils/distance_calculator.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/navigation_provider.dart';

class ActiveOrderWidget extends StatefulWidget {
  const ActiveOrderWidget({super.key});

  @override
  State<ActiveOrderWidget> createState() => _ActiveOrderWidgetState();
}

class _ActiveOrderWidgetState extends State<ActiveOrderWidget> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();
    
    final langProvider = Provider.of<LanguageProvider>(context);

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Emirler')
          .where('customerUid', isEqualTo: user.uid)
          // Removed whereIn to avoid composite index requirement
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint("ActiveOrderWidget Error: ${snapshot.error}");
          return const SizedBox.shrink();
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final activeStatuses = ['pending', 'hazırlanıyor', 'yolda', 'yola çıktı', 'onay bekliyor', 'onaylanıyor', 'on_the_way'];
        var docs = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final status = (data['status'] ?? '').toString().toLowerCase();
          return activeStatuses.contains(status);
        }).toList();

        if (docs.isEmpty) {
          return const SizedBox.shrink();
        }

        docs.sort((a, b) {
          final aTime = (a.data() as Map<String, dynamic>)['timestamp'];
          final bTime = (b.data() as Map<String, dynamic>)['timestamp'];
          
          if (aTime is Timestamp && bTime is Timestamp) {
            return bTime.compareTo(aTime); 
          }
          return 0;
        });

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    docs.length > 1
                        ? "${langProvider.translate('active_orders')} (${docs.length})"
                        : langProvider.translate('active_order'),
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF2B0F6B),
                      letterSpacing: -0.3,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      final navProvider = context.read<NavigationProvider>();
                      navProvider.setIndex(1); // Sargytlar tab
                    },
                    child: Row(
                      children: [
                        Text(
                          langProvider.translate('view_all'),
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF2B0F6B),
                          ),
                        ),
                        const SizedBox(width: 3),
                        const Icon(Icons.arrow_forward_rounded, color: Color(0xFF2B0F6B), size: 15),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            SizedBox(
              height: 240, 
              child: PageView.builder(
                controller: _pageController,
                itemCount: docs.length,
                onPageChanged: (int page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                itemBuilder: (context, index) {
                  final orderDoc = docs[index];
                  final orderData = orderDoc.data() as Map<String, dynamic>;
                  final String status = orderData['status'] ?? 'hazırlanıyor';
                  final String shopName = orderData['shop_name'] ?? orderData['shopName'] ?? 'Mugut Gelsin';
                  final double totalPrice = (orderData['totalPrice'] ??
                      orderData['total_price'] ??
                      double.tryParse(orderData['total']?.toString() ?? '0') ??
                      0).toDouble();

                  String summary = orderData['summary']?.toString() ?? '';
                  if (summary.isEmpty) {
                    final items = orderData['items'] as List? ?? [];
                    if (items.isNotEmpty) {
                      summary = items.map((i) => "${i['quantity'] ?? 1}x ${i['name'] ?? ''}").join(', ');
                    } else {
                      summary = "Sargyt harytlary";
                    }
                  }

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => OrderTrackingPage(orderId: orderDoc.id),
                        ),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFE8DEF8), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2B0F6B).withValues(alpha: 0.08),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top Header Section
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _buildAvatar(orderData),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      shopName,
                                      style: GoogleFonts.nunito(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 18,
                                        color: const Color(0xFF2B0F6B),
                                        letterSpacing: -0.4,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      summary,
                                      style: GoogleFonts.nunito(
                                        color: const Color(0xFF374151),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 6),
                                    FutureBuilder<DocumentSnapshot>(
                                      future: FirebaseFirestore.instance.collection('Restoranlar').doc(orderData['shop_id']).get(),
                                      builder: (context, resSnap) {
                                        String prepTime = "20-30 dk";
                                        String distanceStr = "1.5 km";
                                        
                                        if (resSnap.hasData && resSnap.data!.exists) {
                                          final resData = resSnap.data!.data() as Map<String, dynamic>;
                                          if (resData['preparation_time'] != null) {
                                            prepTime = "${resData['preparation_time']} dk";
                                          }
                                          final userLat = context.read<AddressProvider>().defaultAddress?.latitude;
                                          final userLng = context.read<AddressProvider>().defaultAddress?.longitude;
                                          final resLat = resData['latitude'];
                                          final resLng = resData['longitude'];
                                          
                                          if (userLat != null && userLng != null && resLat != null && resLng != null) {
                                            double dist = DistanceCalculator.calculateDistanceKm(userLat, userLng, resLat, resLng);
                                            distanceStr = dist < 1.0 ? "${(dist * 1000).toStringAsFixed(0)} m" : "${dist.toStringAsFixed(1)} km";
                                          }
                                        }

                                        return Row(
                                          children: [
                                            _buildPill(Icons.access_time_rounded, prepTime),
                                            const SizedBox(width: 6),
                                            _buildPill(Icons.location_on_rounded, distanceStr),
                                          ],
                                        );
                                      }
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2B0F6B),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  "${totalPrice.toStringAsFixed(totalPrice % 1 == 0 ? 0 : 2)} TMT",
                                  style: GoogleFonts.nunito(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFFFFD500),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 12),
                          Divider(height: 1, thickness: 1, color: const Color(0xFFF3EDFA)),
                          const SizedBox(height: 12),
                          
                          // Timeline Section
                          _buildTimeline(status, orderData, langProvider),
                        ],
                      ),
                    ),
                  );
            },
          ),
        ),
      ],
    );
  },
);
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return "--:--";
    DateTime date;
    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else {
      date = DateTime.now();
    }
    return "${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";
  }

  Widget _buildAvatar(Map<String, dynamic> orderData) {
    final items = orderData['items'] as List? ?? [];
    String imageUrl = '';
    if (items.isNotEmpty) {
      final firstItem = items[0] as Map<String, dynamic>?;
      if (firstItem != null) {
        imageUrl = (firstItem['imageUrl'] ?? firstItem['image_url'] ?? firstItem['Resim'] ?? '') as String;
      }
    }

    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF2B0F6B),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: imageUrl.isNotEmpty
            ? (kIsWeb && imageUrl.startsWith('http'))
                ? Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.fastfood, color: Colors.white, size: 28),
                  )
                : CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    memCacheWidth: 120,
                    memCacheHeight: 120,
                    placeholder: (context, url) => const Center(
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      ),
                    ),
                    errorWidget: (context, url, error) => const Icon(Icons.fastfood, color: Colors.white, size: 28),
                  )
            : const Icon(Icons.fastfood, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: const Color(0xFF2B0F6B).withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xFF2B0F6B)),
          const SizedBox(width: 3),
          Text(
            text,
            style: GoogleFonts.nunito(
              fontSize: 11, 
              color: const Color(0xFF2B0F6B), 
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDottedLine() {
    return Expanded(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final boxWidth = constraints.constrainWidth();
          const dashWidth = 3.0;
          const dashSpace = 3.0;
          final dashCount = (boxWidth / (dashWidth + dashSpace)).floor();
          return Flex(
            direction: Axis.horizontal,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(dashCount, (_) {
              return SizedBox(
                width: dashWidth,
                height: 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: Colors.grey[300]),
                ),
              );
            }),
          );
        },
      ),
    );
  }

  Widget _buildTimeline(String status, Map<String, dynamic> orderData, LanguageProvider langProvider) {
    int currentStep = 0;
    final s = status.toLowerCase();
    if (s.contains('onay') || s.contains('pending')) {
      currentStep = 0;
    } else if (s.contains('hazırlanıyor') || s.contains('hazirlaniyor')) {
      currentStep = 1;
    } else if (s.contains('yolda') || s.contains('yola çıktı') || s.contains('on_the_way')) {
      currentStep = 2;
    } else if (s.contains('teslim') || s.contains('delivered') || s.contains('gowşur')) {
      currentStep = 3;
    } else {
      currentStep = 1; 
    }

    final steps = [
      {'title': langProvider.translate('order_received'), 'icon': Icons.check, 'time': _formatDate(orderData['timestamp'])},
      {'title': langProvider.translate('preparing'), 'icon': Icons.soup_kitchen_rounded, 'time': _formatDate(orderData['preparing_time'])},
      {'title': langProvider.translate('on_way'), 'icon': Icons.moped_rounded, 'time': _formatDate(orderData['on_way_time'])},
      {'title': langProvider.translate('delivered'), 'icon': Icons.home_rounded, 'time': _formatDate(orderData['delivered_time'])},
    ];

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(steps.length * 2 - 1, (index) {
            if (index % 2 != 0) {
              int stepIndex = index ~/ 2;
              bool isLineActive = currentStep > stepIndex;
              if (isLineActive) {
                return Expanded(
                  child: Container(
                    height: 2.5,
                    color: const Color(0xFFFFD500), // Solid Yellow line
                  ),
                );
              } else {
                return _buildDottedLine();
              }
            } else {
              int stepIndex = index ~/ 2;
              bool isCompleted = currentStep > stepIndex;
              bool isActive = currentStep == stepIndex;

              return SizedBox(
                width: 54,
                child: Center(
                  child: Builder(
                    builder: (context) {
                      if (isCompleted) {
                        return Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFD500),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(steps[stepIndex]['icon'] as IconData, color: const Color(0xFF2B0F6B), size: 18),
                        );
                      } else if (isActive) {
                        return Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: const Color(0xFF2B0F6B).withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                            ),
                            Container(
                              width: 32,
                              height: 32,
                              decoration: const BoxDecoration(
                                color: Color(0xFF2B0F6B),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(steps[stepIndex]['icon'] as IconData, color: Colors.white, size: 17),
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFFD500),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ],
                        );
                      } else {
                        // Pending
                        return Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.grey.shade300, width: 1.5),
                          ),
                          child: Icon(steps[stepIndex]['icon'] as IconData, color: Colors.grey.shade400, size: 16),
                        );
                      }
                    }
                  ),
                ),
              );
            }
          }),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(steps.length, (index) {
            final isActive = index == currentStep;
            final isCompleted = index < currentStep;
            
            return SizedBox(
              width: 65,
              child: Column(
                children: [
                  Text(
                    steps[index]['title'] as String,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 10.5,
                      fontWeight: (isActive || isCompleted) ? FontWeight.w900 : FontWeight.w700,
                      color: (isActive || isCompleted) ? const Color(0xFF2B0F6B) : const Color(0xFF6B7280),
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 1.5),
                  Text(
                    steps[index]['time'] as String,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 10,
                      color: (isActive || isCompleted) ? const Color(0xFF130A2A) : const Color(0xFF9CA3AF),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'onay bekliyor':
        return "Garaşylýar";
      case 'hazırlanıyor':
        return "Taýýarlanýar";
      case 'yolda':
      case 'yola çıktı':
        return "Yolda";
      default:
        return "Taýýar";
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'yolda':
      case 'yola çıktı':
        return Colors.blueAccent;
      case 'onay bekliyor':
        return AppColors.warning;
      case 'hazırlanıyor':
        return AppColors.primary;
      default:
        return AppColors.textPrimary;
    }
  }
}
