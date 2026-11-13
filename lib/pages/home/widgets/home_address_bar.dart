import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
        addressText = "$district, $city";
      } else if (district.isNotEmpty) {
        addressText = "$district, $district";
      } else if (city.isNotEmpty) {
        addressText = "$city, $city";
      } else {
        addressText = title.isNotEmpty ? title : (defaultAddress.fullAddress.isNotEmpty ? defaultAddress.fullAddress : "Balkanabat, Balkan");
      }
    } else {
      final region = regionProvider.selectedGuestRegion;
      final district = regionProvider.selectedGuestDistrict;
      if (region != null && district != null && district.isNotEmpty) {
        addressText = "$district, $region";
      } else if (region != null) {
        addressText = "$region, $region";
      } else {
        addressText = "Balkanabat, Balkan";
      }
    }

    final isRu = langProvider.selectedLang == 'RU';
    final subtitleText = isRu ? "Ваш адрес" : (langProvider.selectedLang == 'TR' ? "Sizin adresiniz" : "Siziň salgyňyz");

    return InkWell(
      onTap: () {
        if (authProvider.isLoggedIn) {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (context) => const MyAddressesPage()),
          );
        } else {
          RegionSelectionDialog.show(context);
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          children: [
            // Beyaz Pin İkonu
            const Icon(
              Icons.location_on_rounded,
              color: Colors.white,
              size: 24,
            ),
            const SizedBox(width: 10),
            // Başlık ve Şehir Adı
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subtitleText,
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w500,
                      fontSize: 11.5,
                      color: Colors.white.withValues(alpha: 0.75),
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    addressText,
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.0,
                      color: Colors.white,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // İnce Aşağı Açılır Ok (v)
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Colors.white,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
