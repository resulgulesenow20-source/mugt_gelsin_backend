import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../providers/address_provider.dart';
import '../../providers/region_provider.dart';
import '../../models/address_model.dart';
import '../../models/region_model.dart';
import '../../providers/language_provider.dart';
import 'location_picker_page.dart';

class AddAddressPage extends StatefulWidget {
  final Address? existingAddress;
  final bool isBottomSheet;
  final Map<String, dynamic>? initialMapData;

  const AddAddressPage({
    super.key,
    this.existingAddress,
    this.isBottomSheet = false,
    this.initialMapData,
  });

  static Future<bool?> showAsBottomSheet(BuildContext context, {Map<String, dynamic>? initialMapData}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      isDismissible: true,
      builder: (context) => AddAddressPage(isBottomSheet: true, initialMapData: initialMapData),
    );
  }

  @override
  State<AddAddressPage> createState() => _AddAddressPageState();
}

class _AddAddressPageState extends State<AddAddressPage> {
  final _formKey = GlobalKey<FormState>();
  final FocusNode _detailsFocusNode = FocusNode();
  late TextEditingController _streetController;
  late TextEditingController _buildingNoController;
  late TextEditingController _floorController;
  late TextEditingController _doorNoController;
  late TextEditingController _detailsController;

  String? _selectedCity;
  String? _selectedDistrict;
  String _selectedType = 'home';
  bool _isLoading = false;
  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    final map = widget.initialMapData;

    _streetController = TextEditingController(
      text: widget.existingAddress?.street ?? (map?['street'] as String? ?? ''),
    );
    _buildingNoController = TextEditingController(
      text: widget.existingAddress?.buildingNo ?? (map?['buildingNo'] as String? ?? ''),
    );
    _floorController = TextEditingController(text: widget.existingAddress?.floor ?? '');
    _doorNoController = TextEditingController(text: widget.existingAddress?.doorNo ?? '');
    _detailsController = TextEditingController(
      text: widget.existingAddress?.fullAddress ?? (map?['address'] as String? ?? ''),
    );

    _selectedCity = widget.existingAddress?.city ?? (map?['city'] as String?);
    _selectedDistrict = widget.existingAddress?.district ?? (map?['district'] as String?);
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RegionProvider>().fetchRegions().then((_) {
        if (mounted) {
          final regions = context.read<RegionProvider>().regions;
          _autoResolveRegionAndDistrict(regions, map);
          setState(() {});
        }
      });
    });

    _selectedType = widget.existingAddress?.type ?? 'home';
    _latitude = widget.existingAddress?.latitude ?? (map?['lat'] as double?);
    _longitude = widget.existingAddress?.longitude ?? (map?['lng'] as double?);
  }

  void _autoResolveRegionAndDistrict(List<Region> regions, Map<String, dynamic>? map) {
    if (regions.isEmpty) return;

    final fullText = [
      map?['address'] ?? '',
      map?['city'] ?? '',
      map?['district'] ?? '',
      _detailsController.text,
      widget.existingAddress?.city ?? '',
      widget.existingAddress?.district ?? '',
      _selectedCity ?? '',
      _selectedDistrict ?? '',
    ].join(' ').toLowerCase();

    Region? matchedRegion;
    String? matchedDistrict;

    // 1. Check if any district name from all regions is mentioned
    for (final region in regions) {
      for (final dist in region.districts) {
        if (fullText.contains(dist.toLowerCase())) {
          matchedRegion = region;
          matchedDistrict = dist;
          break;
        }
      }
      if (matchedDistrict != null) break;
    }

    // 2. Check region name
    if (matchedRegion == null) {
      for (final region in regions) {
        if (fullText.contains(region.name.toLowerCase())) {
          matchedRegion = region;
          break;
        }
      }
    }

    // 3. Known Turkmenistan aliases
    if (matchedRegion == null) {
      if (fullText.contains('balkanabat') || fullText.contains('arlan') || fullText.contains('nebikdag') || fullText.contains('balkan')) {
        matchedRegion = regions.where((r) => r.name.toLowerCase().contains('balkan')).firstOrNull;
        matchedDistrict = 'Balkanabat';
      } else if (fullText.contains('aşgabat') || fullText.contains('asgabat') || fullText.contains('ashgabat') || fullText.contains('aşkabat')) {
        matchedRegion = regions.where((r) => r.name.toLowerCase().contains('aşgabat') || r.name.toLowerCase().contains('asgabat')).firstOrNull;
        matchedDistrict = matchedRegion?.districts.firstOrNull ?? 'Berkararlyk';
      } else if (fullText.contains('türkmenbaşy') || fullText.contains('turkmenbasy') || fullText.contains('awaza')) {
        matchedRegion = regions.where((r) => r.name.toLowerCase().contains('balkan') || r.name.toLowerCase().contains('türkmenbaş')).firstOrNull;
        matchedDistrict = matchedRegion?.districts.where((d) => d.toLowerCase().contains('türkmenbaş')).firstOrNull ?? 'Türkmenbaşy';
      } else if (fullText.contains('mary') || fullText.contains('baýramaly')) {
        matchedRegion = regions.where((r) => r.name.toLowerCase().contains('mary')).firstOrNull;
        matchedDistrict = 'Mary';
      } else if (fullText.contains('türkmenabat') || fullText.contains('turkmenabat') || fullText.contains('lebap')) {
        matchedRegion = regions.where((r) => r.name.toLowerCase().contains('lebap')).firstOrNull;
        matchedDistrict = 'Türkmenabat';
      } else if (fullText.contains('daşoguz') || fullText.contains('dasoguz')) {
        matchedRegion = regions.where((r) => r.name.toLowerCase().contains('daşoguz')).firstOrNull;
        matchedDistrict = 'Daşoguz';
      }
    }

    if (matchedRegion != null) {
      _selectedCity = matchedRegion.name;
      if (matchedDistrict == null && matchedRegion.districts.isNotEmpty) {
        matchedDistrict = matchedRegion.districts.where((d) =>
          fullText.contains(d.toLowerCase())
        ).firstOrNull ?? matchedRegion.districts.first;
      }
      _selectedDistrict = matchedDistrict;
    } else {
      _selectedCity = regions.first.name;
      _selectedDistrict = regions.first.districts.isNotEmpty ? regions.first.districts.first : null;
    }
  }

  @override
  void dispose() {
    _detailsFocusNode.dispose();
    _streetController.dispose();
    _buildingNoController.dispose();
    _floorController.dispose();
    _doorNoController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  void _showAddressDescriptionDialog(LanguageProvider lang) {
    final noteController = TextEditingController(text: _detailsController.text);
    final isRu = lang.selectedLang == 'RU';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.edit_note_rounded, color: Color(0xFF5D24C6), size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lang.translate('please_describe_address'),
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1E0A45),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                lang.translate('describe_address_subtitle'),
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFEDE9FE), width: 1.5),
                ),
                child: TextField(
                  controller: noteController,
                  maxLines: 4,
                  autofocus: true,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E0A45),
                  ),
                  decoration: InputDecoration(
                    hintText: isRu
                        ? "Например: 2-й подъезд, домофон 14, рядом с магазином 'Gül'..."
                        : "Mysal üçin: 2-nji podyezd, gapy kody 14, 'Gül' dükanynyň ýany...",
                    hintStyle: TextStyle(fontFamily: 'Nunito', color: Colors.grey[400], fontSize: 13),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _detailsController.text = noteController.text.trim();
                    });
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD500),
                    foregroundColor: const Color(0xFF2B0F6B),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: Text(
                    isRu ? "Сохранить описание" : "Düşündirişi goş",
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      final addressProvider = Provider.of<AddressProvider>(context, listen: false);
      final langProvider = Provider.of<LanguageProvider>(context, listen: false);
      final isRu = langProvider.isRu;

      double? lat = _latitude;
      double? lng = _longitude;
      if (lat == null || lng == null || lat == 0.0) {
        final def = _getDefaultCityCoords(_selectedCity ?? '');
        lat = def.latitude;
        lng = def.longitude;
      }

      final newAddress = Address(
        id: widget.existingAddress?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        title: _selectedType == 'home' ? (isRu ? 'Дом' : 'Öý') : _selectedType == 'work' ? (isRu ? 'Работа' : 'Iş') : (isRu ? 'Другое' : 'Başga'),
        city: _selectedCity ?? '',
        district: _selectedDistrict ?? '',
        street: _streetController.text.trim(),
        buildingNo: _buildingNoController.text.trim(),
        floor: _floorController.text.trim(),
        fullAddress: _detailsController.text.trim().isNotEmpty
            ? _detailsController.text.trim()
            : [
                _selectedCity,
                _selectedDistrict,
                _streetController.text.trim(),
                if (_buildingNoController.text.trim().isNotEmpty) "Jaý: ${_buildingNoController.text.trim()}",
              ].where((s) => s != null && s.isNotEmpty).join(', '),
        type: _selectedType,
        isDefault: widget.existingAddress?.isDefault ?? false,
        latitude: lat,
        longitude: lng,
      );

      setState(() => _isLoading = true);
      try {
        if (widget.existingAddress == null) {
          await addressProvider.addAddress(newAddress);
          if (addressProvider.addresses.length == 1) {
             await addressProvider.setDefaultAddress(newAddress.id);
          }
        } else {
          await addressProvider.updateAddress(widget.existingAddress!.id, newAddress);
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isRu ? "Адрес успешно сохранен!" : "Salgy üstünlikli ýatda saklandy!"),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        }
      } catch (e) {
        if (mounted) {
          debugPrint("SUBMIT HATASI: $e");
          _showErrorDialog(e.toString());
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  void _showErrorDialog(String message) {
    final isRu = Provider.of<LanguageProvider>(context, listen: false).isRu;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isRu ? "⚠️ Ошибка" : "⚠️ Ýalňyşlyk"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(isRu ? "ХОРОШО" : "BOLÝAR"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();

    final formContent = SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  _buildMapSelector(lang),
                  const SizedBox(height: 8),
                  
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSectionTitle(lang.translate('address_info')),
                        
                        Consumer<RegionProvider>(
                          builder: (context, regionProvider, child) {
                            if (regionProvider.isLoading) {
                              return const Center(child: CircularProgressIndicator(color: Color(0xFF2B0F6B)));
                            }
                            
                            final regions = regionProvider.regions;
                            Region? currentRegion;
                            try {
                              currentRegion = regions.firstWhere((r) => r.name == _selectedCity);
                            } catch (e) {
                              currentRegion = null;
                            }

                            return Row(
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: _buildDropdown(
                                    value: _selectedCity,
                                    label: lang.selectedLang == 'RU' ? "Велаят" : "Welaýat",
                                    icon: Icons.grid_view_rounded,
                                    items: regions.map((r) => r.name).toList(),
                                    onChanged: (val) {
                                      setState(() {
                                        _selectedCity = val;
                                        final reg = regions.where((r) => r.name == val).firstOrNull;
                                        _selectedDistrict = reg != null && reg.districts.isNotEmpty ? reg.districts.first : null;
                                      });
                                    },
                                    validator: (val) => val == null || val.isEmpty ? (lang.selectedLang == 'RU' ? "Выберите велаят" : "Welaýat saýlaň") : null,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 4,
                                  child: _buildDropdown(
                                    value: _selectedDistrict,
                                    label: lang.selectedLang == 'RU' ? "Этрап" : "Etrap",
                                    icon: Icons.view_column_rounded,
                                    items: currentRegion?.districts ?? [],
                                    onChanged: (val) {
                                      setState(() {
                                        _selectedDistrict = val;
                                      });
                                    },
                                    validator: (val) => val == null || val.isEmpty ? (lang.selectedLang == 'RU' ? "Выберите этрап" : "Etrap saýlaň") : null,
                                  ),
                                ),
                              ],
                            );
                          }
                        ),
                        
                        _buildInput(_streetController, lang.translate('street_hint'), Icons.add_road_rounded),
                        
                        Row(
                          children: [
                            Expanded(flex: 3, child: _buildInput(_buildingNoController, lang.translate('building_hint'), Icons.business_rounded)),
                            const SizedBox(width: 10),
                            Expanded(flex: 3, child: _buildInput(_floorController, lang.translate('floor_hint'), Icons.layers_outlined)),
                            const SizedBox(width: 10),
                            Expanded(flex: 3, child: _buildInput(_doorNoController, lang.translate('door_hint'), Icons.door_front_door_outlined)),
                          ],
                        ),

                        _buildInput(
                          _detailsController,
                          lang.translate('address_detail_hint'),
                          Icons.description_outlined,
                          maxLines: 2,
                          height: 72,
                          focusNode: _detailsFocusNode,
                        ),

                        // 🌟 "Hayyş, salgyňyzy doly ýazyň ýa-da düşündiriň" Button
                        InkWell(
                          onTap: () => _showAddressDescriptionDialog(lang),
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB), // Soft warm amber / yellow
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0xFFFFD500), width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFFD500).withValues(alpha: 0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFD500).withValues(alpha: 0.35),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.edit_note_rounded, color: Color(0xFF2B0F6B), size: 22),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        lang.translate('please_describe_address'),
                                        style: const TextStyle(
                                          fontFamily: 'Nunito',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF2B0F6B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        lang.translate('describe_address_subtitle'),
                                        style: TextStyle(
                                          fontFamily: 'Nunito',
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF2B0F6B)),
                              ],
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 4),
                        _buildSectionTitle(lang.translate('address_type')),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildTypeChip(lang.translate('home'), Icons.home_rounded, "home"),
                            _buildTypeChip(lang.translate('work'), Icons.work_rounded, "work"),
                            _buildTypeChip(lang.translate('other'), Icons.place_rounded, "other"),
                          ],
                        ),
                        
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _submitForm,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFFD500),
                              foregroundColor: const Color(0xFF2B0F6B),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 0,
                            ),
                            child: _isLoading 
                              ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 3, color: Color(0xFF2B0F6B)))
                              : Text(lang.translate('save_address'), style: const TextStyle(fontFamily: 'Nunito', fontSize: 16, fontWeight: FontWeight.w900)),
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        Center(
                          child: Text(
                            lang.translate('delivery_ready_note'),
                            style: TextStyle(fontFamily: 'Nunito', fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w500),
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );

    if (widget.isBottomSheet) {
      return Container(
        height: MediaQuery.of(context).size.height * 0.90,
        decoration: const BoxDecoration(
          color: Color(0xFFF3EDFA),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: Column(
            children: [
              Container(
                color: const Color(0xFF2B0F6B),
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
                child: Column(
                  children: [
                    Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          widget.existingAddress == null ? lang.translate('add_address_title') : lang.translate('edit_address'),
                          style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900, color: Colors.white, fontSize: 18),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white, size: 24),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(child: formContent),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF3EDFA),
      appBar: AppBar(
        title: Text(
          widget.existingAddress == null ? lang.translate('add_address_title') : lang.translate('edit_address'),
          style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900, color: Colors.white, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF3D1B87),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onPressed: () {},
          )
        ],
      ),
      body: Stack(
        children: [
          Container(
            height: 100,
            color: const Color(0xFF2B0F6B),
          ),
          formContent,
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4, top: 12),
      child: Text(
        title,
        style: const TextStyle(fontFamily: 'Nunito', fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF2B0F6B), letterSpacing: 1.0),
      ),
    );
  }

  Widget _buildTypeChip(String label, IconData icon, String value) {
    bool isSelected = _selectedType == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedType = value),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFD500) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? const Color(0xFF2B0F6B) : const Color(0xFF2B0F6B), size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  color: const Color(0xFF2B0F6B),
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInput(
    TextEditingController controller,
    String label,
    IconData icon, {
    double? height,
    int maxLines = 1,
    FocusNode? focusNode,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      constraints: BoxConstraints(minHeight: height ?? 56),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        style: const TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w700,
          fontSize: 14,
          color: Color(0xFF2B0F6B),
        ),
        maxLines: maxLines,
        textAlignVertical: maxLines > 1 ? TextAlignVertical.top : TextAlignVertical.center,
        cursorColor: const Color(0xFF2B0F6B),
        decoration: InputDecoration(
          isDense: true,
          hintText: label,
          hintStyle: const TextStyle(
            fontFamily: 'Nunito',
            color: Colors.black54,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
          prefixIcon: Padding(
            padding: EdgeInsets.only(bottom: maxLines > 1 ? 24 : 0),
            child: Icon(icon, color: const Color(0xFF2B0F6B), size: 20),
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: maxLines > 1 ? 14 : 16,
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String? value,
    required String label,
    required IconData icon,
    required List<String> items,
    required Function(String?) onChanged,
    required String? Function(String?) validator,
  }) {
    final String? safeValue = items.contains(value) ? value : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButtonFormField<String>(
          isExpanded: true,
          value: safeValue,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFFFFD500), size: 22),
          style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 13.5, color: Color(0xFF2B0F6B)),
          decoration: InputDecoration(
            isDense: true,
            prefixIcon: Icon(icon, color: const Color(0xFF2B0F6B), size: 19),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
          hint: Text(
            label,
            style: const TextStyle(fontFamily: 'Nunito', color: Colors.black54, fontWeight: FontWeight.w600, fontSize: 13.5),
            overflow: TextOverflow.ellipsis,
          ),
          items: items.map((i) => DropdownMenuItem(
            value: i,
            child: Text(
              i,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, fontSize: 13.5, color: Color(0xFF2B0F6B)),
            ),
          )).toList(),
          onChanged: onChanged,
          validator: validator,
        ),
      ),
    );
  }

  LatLng _getDefaultCityCoords(String city) {
    final c = city.toLowerCase();
    if (c.contains('aşgabat') || c.contains('asgabat')) {
      return const LatLng(37.96, 58.32);
    } else if (c.contains('türkmenbaşy') || c.contains('turkmenbasy') || c.contains('awaza')) {
      return const LatLng(40.02, 52.96);
    } else if (c.contains('mary')) {
      return const LatLng(37.60, 61.83);
    } else if (c.contains('türkmenabat') || c.contains('turkmenabat')) {
      return const LatLng(39.07, 63.58);
    } else if (c.contains('daşoguz') || c.contains('dasoguz')) {
      return const LatLng(41.83, 59.96);
    } else if (c.contains('änew') || c.contains('anew')) {
      return const LatLng(37.89, 58.53);
    }
    return const LatLng(39.51, 54.36); // Default: Balkanabat
  }

  Widget _buildMapSelector(LanguageProvider lang) {
    final bool hasLocation = _latitude != null && _longitude != null;
    final LatLng mapCenter = hasLocation
        ? LatLng(_latitude!, _longitude!)
        : _getDefaultCityCoords(_selectedCity ?? '');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GestureDetector(
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => LocationPickerPage(
                initialLocation: hasLocation ? mapCenter : null,
              ),
            ),
          );

          if (result != null && result is Map<String, dynamic>) {
            setState(() {
              _latitude = result['lat'];
              _longitude = result['lng'];
              if (result['street'] != null) _streetController.text = result['street'];
              if (result['buildingNo'] != null && (result['buildingNo'] as String).isNotEmpty) {
                _buildingNoController.text = result['buildingNo'];
              }
              if (result['address'] != null) _detailsController.text = result['address'];
              _autoResolveRegionAndDistrict(context.read<RegionProvider>().regions, result);
            });
          }
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            height: 180,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: [
                // 🗺️ Live Mini Map
                IgnorePointer(
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: mapCenter,
                      initialZoom: hasLocation ? 16.0 : 13.0,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none, // Harita kilitli, sadece gösterim
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.mugut.gelsin.app',
                        tileDisplay: const TileDisplay.fadeIn(),
                        maxZoom: 19,
                      ),
                      if (hasLocation)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: mapCenter,
                              width: 48,
                              height: 56,
                              child: const Icon(
                                Icons.location_on_rounded,
                                color: Color(0xFF5D24C6),
                                size: 48,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),

                // Gradient overlay so badge stays readable
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.10),
                        ],
                      ),
                    ),
                  ),
                ),

                // Floating action badge
                Positioned(
                  bottom: 14,
                  right: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: hasLocation ? const Color(0xFF2B0F6B) : const Color(0xFFFFD500),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.20),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          hasLocation ? Icons.edit_location_alt_rounded : Icons.add_location_alt_rounded,
                          size: 16,
                          color: hasLocation ? Colors.white : const Color(0xFF2B0F6B),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          hasLocation
                              ? lang.translate('location_selected')
                              : lang.translate('select_on_map'),
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                            color: hasLocation ? Colors.white : const Color(0xFF2B0F6B),
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // If no location yet, show center tap prompt
                if (!hasLocation)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFDDD6FE), width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.touch_app_rounded, color: Color(0xFF5D24C6), size: 18),
                          const SizedBox(width: 6),
                          Text(
                            lang.translate('select_on_map'),
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: Color(0xFF2B0F6B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

