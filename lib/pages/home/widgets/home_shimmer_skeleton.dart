import 'package:flutter/material.dart';
import 'package:mugut_gelsin/presentation/common/widgets/shimmer_loading.dart';

/// A sleek, high-fidelity skeleton loading screen that mirrors the Home Page.
/// Renders crisp white cards with an animated shimmer wave ("tolkun") passing across them.
class HomeShimmerSkeleton extends StatelessWidget {
  const HomeShimmerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 14, bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Kampanya Afiş Banner Skeleton
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Container(
                height: 135,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          SkeletonBox(width: 130, height: 15, borderRadius: 4),
                          SizedBox(height: 8),
                          SkeletonBox(width: 170, height: 11, borderRadius: 4),
                          SizedBox(height: 6),
                          SkeletonBox(width: 90, height: 9, borderRadius: 3),
                          SizedBox(height: 12),
                          SkeletonBox(width: 75, height: 22, borderRadius: 11),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    const SkeletonBox(width: 90, height: 90, borderRadius: 16),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 4. Hızlı Kategoriler Skeleton
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(5, (index) {
                  return Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withValues(alpha: 0.02),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: SkeletonBox(width: 26, height: 26, borderRadius: 8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const SkeletonBox(width: 40, height: 8, borderRadius: 3),
                    ],
                  );
                }),
              ),
            ),

            const SizedBox(height: 18),

            // 5. "Günüň arzanlaşyklary" (İndirimli Lezzetler) Skeleton Bölümü
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  SkeletonBox(width: 145, height: 15, borderRadius: 4),
                  SkeletonBox(width: 55, height: 12, borderRadius: 4),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 205,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 4,
                itemBuilder: (context, index) {
                  return Container(
                    width: 148,
                    height: 199,
                    margin: const EdgeInsets.only(right: 10, bottom: 4, top: 2),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Yemek resmi alanı + İndirim rozeti
                        Stack(
                          children: [
                            const SkeletonBox(
                              width: 148,
                              height: 112,
                              borderRadius: 0,
                            ),
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                width: 34,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Kart detayları
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SkeletonBox(width: 100, height: 11, borderRadius: 3),
                                const SizedBox(height: 4),
                                const SkeletonBox(width: 65, height: 8, borderRadius: 3),
                                const Spacer(),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: const [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        SkeletonBox(width: 32, height: 7, borderRadius: 2),
                                        SizedBox(height: 3),
                                        SkeletonBox(width: 48, height: 12, borderRadius: 3),
                                      ],
                                    ),
                                    SkeletonBox(width: 26, height: 26, shape: BoxShape.circle),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 18),

            // 6. "Restoranlar" Skeleton Bölümü
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  SkeletonBox(width: 110, height: 15, borderRadius: 4),
                  SkeletonBox(width: 60, height: 12, borderRadius: 4),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const SkeletonBox(
                      width: double.infinity,
                      height: 125,
                      borderRadius: 0,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        children: [
                          const SkeletonBox(width: 38, height: 38, borderRadius: 10),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                SkeletonBox(width: 130, height: 12, borderRadius: 3),
                                SizedBox(height: 5),
                                SkeletonBox(width: 80, height: 9, borderRadius: 3),
                              ],
                            ),
                          ),
                          const SkeletonBox(width: 44, height: 20, borderRadius: 6),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
