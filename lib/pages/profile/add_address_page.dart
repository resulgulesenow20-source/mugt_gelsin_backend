import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../../providers/address_provider.dart';
import '../../providers/region_provider.dart';
import '../../models/address_model.dart';
import '../../models/region_model.dart';
import '../../providers/language_provider.dart';
import '../../providers/navigation_provider.dart';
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
  final FocusNode _buildingFocusNode = FocusNode();
  final FocusNode _floorFocusNode = FocusNode();
  final FocusNode _doorFocusNode = FocusNode();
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
    _buildingNoController.addListener(_onDetailFieldChanged);
    _floorController.addListener(_onDetailFieldChanged);
    _doorNoController.addListener(_onDetailFieldChanged);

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

  void _onDetailFieldChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  int get _activeDetailHighlightIndex {
    if (_buildingNoController.text.trim().isEmpty) return 0;
    if (_floorController.text.trim().isEmpty) return 1;
    if (_doorNoController.text.trim().isEmpty) return 2;
    return -1;
  }

  @override
  void dispose() {
    _buildingNoController.removeListener(_onDetailFieldChanged);
    _floorController.removeListener(_onDetailFieldChanged);
    _doorNoController.removeListener(_onDetailFieldChanged);
    _buildingFocusNode.dispose();
    _floorFocusNode.dispose();
    _doorFocusNode.dispose();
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
        final def = _getDefaultCityCoords(
          (_selectedDistrict ?? '').isNotEmpty ? _selectedDistrict! : (_selectedCity ?? ''),
          fallbackRegion: _selectedCity ?? '',
        );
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
          await addressProvider.setDefaultAddress(newAddress.id);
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
          if (widget.existingAddress == null) {
            context.read<NavigationProvider>().triggerHomeReset();
            Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
          } else {
            Navigator.pop(context, true);
          }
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
      physics: const ClampingScrollPhysics(),
      child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildMapSelector(lang),
                  const SizedBox(height: 4),
                  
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
                        
                        _buildInput(
                          _detailsController,
                          lang.translate('address_detail_hint'),
                          Icons.description_outlined,
                          maxLines: 2,
                          height: 64,
                          focusNode: _detailsFocusNode,
                          textInputAction: TextInputAction.next,
                          onFieldSubmitted: (_) => _buildingFocusNode.requestFocus(),
                        ),
                        
                        Builder(
                          builder: (context) {
                            final activeIdx = _activeDetailHighlightIndex;
                            return Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _buildInput(
                                    _buildingNoController,
                                    lang.translate('building_hint'),
                                    Icons.business_rounded,
                                    focusNode: _buildingFocusNode,
                                    highlightRed: activeIdx == 0,
                                    textInputAction: TextInputAction.next,
                                    onFieldSubmitted: (_) => _floorFocusNode.requestFocus(),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: _buildInput(
                                    _floorController,
                                    lang.translate('floor_hint'),
                                    Icons.layers_outlined,
                                    focusNode: _floorFocusNode,
                                    highlightRed: activeIdx == 1,
                                    textInputAction: TextInputAction.next,
                                    onFieldSubmitted: (_) => _doorFocusNode.requestFocus(),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: _buildInput(
                                    _doorNoController,
                                    lang.translate('door_hint'),
                                    Icons.door_front_door_outlined,
                                    focusNode: _doorFocusNode,
                                    highlightRed: activeIdx == 2,
                                    textInputAction: TextInputAction.done,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),

                        // "Haýyş, salgyňyzy doly ýazyň ýa-da düşündiriň" White Card Button
                        InkWell(
                          onTap: () => _showAddressDescriptionDialog(lang),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF5F3FF),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.edit_note_rounded, color: Color(0xFF531ABF), size: 21),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        lang.translate('please_describe_address'),
                                        style: const TextStyle(
                                          fontFamily: 'Nunito',
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF2B0F6B),
                                          height: 1.25,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        lang.translate('describe_address_subtitle'),
                                        style: const TextStyle(
                                          fontFamily: 'Nunito',
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF64748B),
                                          height: 1.25,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF531ABF)),
                              ],
                            ),
                          ),
                        ),
                        
                        _buildSectionTitle(lang.translate('address_type')),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildTypeChip(lang.translate('home'), Icons.home_rounded, "home"),
                            _buildTypeChip(lang.translate('work'), Icons.work_rounded, "work"),
                            _buildTypeChip(lang.translate('other'), Icons.place_rounded, "other"),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );

    final bottomSaveSection = Container(
      color: const Color(0xFFF3EDFA),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 54,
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
              const SizedBox(height: 10),
              Center(
                child: Text(
                  lang.translate('delivery_ready_note'),
                  style: TextStyle(fontFamily: 'Nunito', fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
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
                color: const Color(0xFF531ABF),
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
              bottomSaveSection,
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
        backgroundColor: const Color(0xFF531ABF),
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Color(0xFF531ABF),
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onPressed: () {},
          )
        ],
      ),
      body: formContent,
      bottomNavigationBar: bottomSaveSection,
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4, top: 8),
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
          padding: const EdgeInsets.symmetric(vertical: 10),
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
    bool highlightRed = false,
    TextInputAction? textInputAction,
    ValueChanged<String>? onFieldSubmitted,
  }) {
    const redHighlight = Color(0xFFEF4444);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(bottom: 10),
      constraints: BoxConstraints(minHeight: height ?? 50),
      decoration: BoxDecoration(
        color: highlightRed ? const Color(0xFFFEF2F2) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlightRed ? redHighlight : Colors.transparent,
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: highlightRed
                ? redHighlight.withValues(alpha: 0.16)
                : Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        textInputAction: textInputAction,
        onFieldSubmitted: onFieldSubmitted,
        style: const TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w700,
          fontSize: 14,
          color: Color(0xFF2B0F6B),
        ),
        maxLines: maxLines,
        textAlignVertical: maxLines > 1 ? TextAlignVertical.top : TextAlignVertical.center,
        cursorColor: highlightRed ? redHighlight : const Color(0xFF2B0F6B),
        decoration: InputDecoration(
          isDense: true,
          hintText: label,
          hintStyle: TextStyle(
            fontFamily: 'Nunito',
            color: highlightRed ? const Color(0xFFDC2626).withValues(alpha: 0.85) : Colors.black54,
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
          prefixIcon: Padding(
            padding: EdgeInsets.only(bottom: maxLines > 1 ? 24 : 0),
            child: Icon(
              icon,
              color: highlightRed ? redHighlight : const Color(0xFF2B0F6B),
              size: 20,
            ),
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
      margin: const EdgeInsets.only(bottom: 10),
      constraints: const BoxConstraints(minHeight: 50),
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

  LatLng _getDefaultCityCoords(String primary, {String fallbackRegion = ''}) {
    final c = '${primary.toLowerCase()} ${fallbackRegion.toLowerCase()}'
        .replaceAll('ş', 's')
        .replaceAll('ý', 'y')
        .replaceAll('ı', 'i')
        .replaceAll('ö', 'o')
        .replaceAll('ü', 'u')
        .replaceAll('ç', 'c')
        .replaceAll('ä', 'a')
        .replaceAll('ň', 'n')
        .replaceAll('ž', 'z');
    if (c.contains('turkmenbasy') || c.contains('turkmenbasi') || c.contains('awaza') || c.contains('hazar') || c.contains('kenar') || c.contains('sagadam')) {
      return const LatLng(40.02, 52.96);
    } else if (c.contains('serdar') || c.contains('gyzylarbat')) {
      return const LatLng(38.97, 56.27);
    } else if (c.contains('bereket') || c.contains('gazanjyk')) {
      return const LatLng(39.24, 55.51);
    } else if (c.contains('etrek') || c.contains('gyzyletrek')) {
      return const LatLng(37.65, 54.76);
    } else if (c.contains('magtymguly') || c.contains('garagala')) {
      return const LatLng(38.43, 56.28);
    } else if (c.contains('balkanabat') || c.contains('nebitdag') || c.contains('balkan')) {
      return const LatLng(39.51, 54.36);
    } else if (c.contains('anew') || c.contains('ak bugday') || c.contains('gokdepe') || c.contains('baherden') || c.contains('tejen') || c.contains('kaka') || c.contains('sarahs') || c.contains('ahal')) {
      return const LatLng(37.89, 58.53);
    } else if (c.contains('asgabat') || c.contains('askabat') || c.contains('ashgabat') || c.contains('bagtyyarlyk') || c.contains('berkararlyk') || c.contains('buzmeyin') || c.contains('kopetdag')) {
      return const LatLng(37.96, 58.32);
    } else if (c.contains('mary') || c.contains('bayramaly') || c.contains('murgap') || c.contains('yoloten') || c.contains('sakarcage')) {
      return const LatLng(37.60, 61.83);
    } else if (c.contains('turkmenabat') || c.contains('lebap') || c.contains('carjew') || c.contains('kerki') || c.contains('sayat') || c.contains('halac') || c.contains('danew')) {
      return const LatLng(39.07, 63.58);
    } else if (c.contains('dasoguz') || c.contains('boldumsaz') || c.contains('gubadag') || c.contains('akdepe') || c.contains('koneurgenc')) {
      return const LatLng(41.83, 59.96);
    }
    return const LatLng(39.51, 54.36);
  }

  Widget _buildMapSelector(LanguageProvider lang) {
    final bool hasLocation = _latitude != null && _longitude != null;
    final LatLng mapCenter = hasLocation
        ? LatLng(_latitude!, _longitude!)
        : _getDefaultCityCoords(
            (_selectedDistrict ?? '').isNotEmpty ? _selectedDistrict! : (_selectedCity ?? ''),
            fallbackRegion: _selectedCity ?? '',
          );

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(
            builder: (context) => LocationPickerPage(
              initialLocation: (hasLocation || (_selectedCity != null && _selectedCity!.isNotEmpty))
                  ? mapCenter
                  : null,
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
      child: Container(
        height: 196,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF531ABF).withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
          child: Stack(
            children: [
              // 🗺️ Live Mini Map
              Positioned.fill(
                child: IgnorePointer(
                  child: FlutterMap(
                    key: ValueKey('mini_map_${mapCenter.latitude.toStringAsFixed(5)}_${mapCenter.longitude.toStringAsFixed(5)}'),
                    options: MapOptions(
                      initialCenter: mapCenter,
                      initialZoom: hasLocation ? 16.0 : 13.0,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none, // Harita kilitli, sadece gösterim
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                        subdomains: const ['0', '1', '2', '3'],
                        userAgentPackageName: 'com.mugut.gelsin.app',
                        tileDisplay: const TileDisplay.instantaneous(),
                        panBuffer: 0,
                        keepBuffer: 2,
                        maxNativeZoom: 19,
                        maxZoom: 20,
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
      );
  }
}

