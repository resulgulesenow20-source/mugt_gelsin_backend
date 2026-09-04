import 'package:flutter/material.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/models/region_model.dart';
import 'package:provider/provider.dart';

class RegionSelectionDialog extends StatefulWidget {
  const RegionSelectionDialog({super.key});

  @override
  State<RegionSelectionDialog> createState() => _RegionSelectionDialogState();

  static void show(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Region Selection',
      barrierColor: Colors.black.withOpacity(0.5),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return const RegionSelectionDialog();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return Transform.scale(
          scale: Curves.easeOutBack.transform(animation.value),
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        );
      },
    );
  }
}

class _RegionSelectionDialogState extends State<RegionSelectionDialog> {
  Region? _selectedRegion;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RegionProvider>().fetchRegions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final regionProvider = context.watch<RegionProvider>();
    final langProvider = context.watch<LanguageProvider>();

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      elevation: 10,
      child: Padding(
        padding: const EdgeInsets.all(22.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (_selectedRegion != null)
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primary, size: 20),
                    onPressed: () {
                      setState(() {
                        _selectedRegion = null;
                      });
                    },
                  )
                else
                  const SizedBox(width: 40),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 28),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.grey, size: 22),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _selectedRegion == null
                  ? (langProvider.selectedLang == 'TM' ? "Welaýatyňyzy Saýlaň" : (langProvider.selectedLang == 'TR' ? "Bölgenizi Seçin" : "Выберите регион"))
                  : "${_selectedRegion!.name} - ${langProvider.selectedLang == 'TM' ? "Etraby Saýlaň" : (langProvider.selectedLang == 'TR' ? "İlçenizi Seçin" : "Выберите район")}",
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Colors.black,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              _selectedRegion == null
                  ? (langProvider.selectedLang == 'TM' ? "Size golaý restoranlary görmek üçin welaýat saýlaň" : (langProvider.selectedLang == 'TR' ? "Size en yakın restoranları görmek için bölgenizi seçin" : "Выберите регион для отображения ближайших ресторанов"))
                  : (langProvider.selectedLang == 'TM' ? "Diňe bu etraba eltip berýän restoranlar görkeziler" : (langProvider.selectedLang == 'TR' ? "Sadece bu ilçeye teslimat yapan restoranlar listelenecektir" : "Будут показаны рестораны с доставкой в этот район")),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            if (regionProvider.isLoading && regionProvider.regions.isEmpty)
              const Center(child: CircularProgressIndicator(color: AppColors.primary))
            else if (_selectedRegion == null)
              // 1. WELAÝAT SAÝLAW LISTESI
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: regionProvider.regions.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final region = regionProvider.regions[index];
                    return InkWell(
                      onTap: () {
                        if (region.districts.isNotEmpty) {
                          setState(() {
                            _selectedRegion = region;
                          });
                        } else {
                          context.read<RegionProvider>().setGuestRegion(region.name);
                          Navigator.of(context).pop();
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              region.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87,
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.primary),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              )
            else
              // 2. ETRAP (DISTRICT) SAÝLAW LISTESI
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _selectedRegion!.districts.length + 1,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return InkWell(
                        onTap: () {
                          context.read<RegionProvider>().setGuestRegion(_selectedRegion!.name, district: null);
                          Navigator.of(context).pop();
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Ähli ${_selectedRegion!.name} (Tüm Bölge)",
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                              const Icon(Icons.check_circle_outline_rounded, size: 18, color: AppColors.primary),
                            ],
                          ),
                        ),
                      );
                    }

                    final district = _selectedRegion!.districts[index - 1];
                    return InkWell(
                      onTap: () {
                        context.read<RegionProvider>().setGuestRegion(_selectedRegion!.name, district: district);
                        Navigator.of(context).pop();
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              district,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
