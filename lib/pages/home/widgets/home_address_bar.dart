import 'package:flutter/material.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/address_provider.dart';
import 'package:mugut_gelsin/providers/auth_provider.dart';
import 'package:mugut_gelsin/providers/region_provider.dart';
import 'package:mugut_gelsin/pages/profile/my_addresses_page.dart';
import 'package:mugut_gelsin/pages/home/widgets/region_selection_dialog.dart';

class HomeAddressBar extends StatelessWidget {
  const HomeAddressBar({super.key});

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();
    final addressProvider = context.watch<AddressProvider>();
    final authProvider = context.watch<AuthProvider>();
    final regionProvider = context.watch<RegionProvider>();
    final defaultAddress = addressProvider.defaultAddress;

    String addressText = '';
    if (authProvider.isLoggedIn && defaultAddress != null) {
      final district = defaultAddress.district.trim();
      final city = defaultAddress.city.trim();
      final title = defaultAddress.title.trim();
      
      if (district.isNotEmpty && city.isNotEmpty && district.toLowerCase() != city.toLowerCase()) {
        addressText = "$title • $city, $district";
      } else if (district.isNotEmpty) {
        addressText = "$title • $district";
      } else if (city.isNotEmpty) {
        addressText = "$title • $city";
      } else {
        addressText = title.isNotEmpty ? title : (defaultAddress.fullAddress.isNotEmpty ? defaultAddress.fullAddress : langProvider.translate('address_select'));
      }
    } else {
      final region = regionProvider.selectedGuestRegion;
      final district = regionProvider.selectedGuestDistrict;
      if (region != null && district != null && district.isNotEmpty) {
        addressText = "$region • $district";
      } else if (region != null) {
        addressText = region;
      } else {
        addressText = langProvider.translate('address_select');
      }
    }

    return InkWell(
      onTap: () {
        if (authProvider.isLoggedIn) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const MyAddressesPage()),
          );
        } else {
          RegionSelectionDialog.show(context);
        }
      },
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF2B0F6B).withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.location_on_rounded, color: Color(0xFF2B0F6B), size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    langProvider.selectedLang == 'TM' ? "Gowşuryş Salgysy" : (langProvider.selectedLang == 'TR' ? "Teslimat Adresi" : "Адрес доставки"),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 10.5,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    addressText,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: Color(0xFF130A2A),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.black87, size: 22),
          ],
        ),
      ),
    );
  }
}
