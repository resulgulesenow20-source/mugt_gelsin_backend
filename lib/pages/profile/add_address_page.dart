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

  const AddAddressPage({super.key, this.existingAddress});

  @override
  State<AddAddressPage> createState() => _AddAddressPageState();
}

class _AddAddressPageState extends State<AddAddressPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _streetController;
  late TextEditingController _buildingNoController;
  late TextEditingController _floorController;
  late TextEditingController _doorNoController;
  late TextEditingController _detailsController;

  String? _selectedCity;
  String? _selectedDistrict;
  bool _isRegionsLoaded = false;
  String _selectedType = 'home';
  bool _isLoading = false;
  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    _streetController = TextEditingController(text: widget.existingAddress?.street ?? '');
    _buildingNoController = TextEditingController(text: widget.existingAddress?.buildingNo ?? '');
    _floorController = TextEditingController(text: widget.existingAddress?.floor ?? '');
    _doorNoController = TextEditingController(text: widget.existingAddress?.doorNo ?? '');
    _detailsController = TextEditingController(text: widget.existingAddress?.fullAddress ?? '');

    _selectedCity = widget.existingAddress?.city;
    _selectedDistrict = widget.existingAddress?.district;
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RegionProvider>().fetchRegions().then((_) {
        if (mounted) setState(() => _isRegionsLoaded = true);
      });
    });

    _selectedType = widget.existingAddress?.type ?? 'home';
    _latitude = widget.existingAddress?.latitude;
    _longitude = widget.existingAddress?.longitude;
  }

  @override
  void dispose() {
    _streetController.dispose();
    _buildingNoController.dispose();
    _floorController.dispose();
    _doorNoController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      final addressProvider = Provider.of<AddressProvider>(context, listen: false);
      final langProvider = Provider.of<LanguageProvider>(context, listen: false);
      final isRu = langProvider.isRu;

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
        latitude: _latitude,
        longitude: _longitude,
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
          Navigator.pop(context);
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

    return Scaffold(
      backgroundColor: const Color(0xFFF3EDFA),
      appBar: AppBar(
        title: Text(
          widget.existingAddress == null ? lang.translate('add_address_title') : lang.translate('edit_address'),
          style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w900, color: Colors.white, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF2B0F6B),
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
          // Dark purple background extension for the top
          Container(
            height: 100,
            color: const Color(0xFF2B0F6B),
          ),
          SingleChildScrollView(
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
                                        _selectedDistrict = null;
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

                        _buildInput(_detailsController, lang.translate('address_detail_hint'), Icons.description_outlined),
                        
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
                              : Text(lang.translate('save_address'), style: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w900)),
                          ),
                        ),
                        
                        const SizedBox(height: 16),
                        Center(
                          child: Text(
                            lang.translate('delivery_ready_note'),
                            style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w500),
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4, top: 12),
      child: Text(
        title,
        style: const TextStyle(fontFamily: 'Inter', fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF2B0F6B), letterSpacing: 1.0),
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
                  fontFamily: 'Inter',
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

  Widget _buildInput(TextEditingController controller, String label, IconData icon, {double height = 56}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF2B0F6B)),
        maxLines: height > 60 ? 3 : 1,
        decoration: InputDecoration(
          hintText: label,
          hintStyle: TextStyle(fontFamily: 'Inter', color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 14),
          prefixIcon: Icon(icon, color: const Color(0xFF2B0F6B), size: 20),
          border: InputBorder.none,
          contentPadding: EdgeInsets.only(left: 16, right: 16, top: height > 60 ? 16 : 18, bottom: height > 60 ? 16 : 18),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButtonFormField<String>(
          value: value,
          icon: const Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFFFFD500)),
          ),
          style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF2B0F6B)),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFF2B0F6B), size: 20),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.only(top: 14),
          ),
          hint: Text(label, style: TextStyle(fontFamily: 'Inter', color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 14)),
          items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
          onChanged: onChanged,
          validator: validator,
        ),
      ),
    );
  }

  Widget _buildMapSelector(LanguageProvider lang) {
    final bool hasLocation = _latitude != null && _longitude != null;
    final LatLng mapCenter = hasLocation
        ? LatLng(_latitude!, _longitude!)
        : const LatLng(37.96, 58.32); // Default: Aşgabat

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
              if (result['city'] != null) _selectedCity = result['city'];
              if (result['district'] != null) _selectedDistrict = result['district'];
              if (result['street'] != null) _streetController.text = result['street'];
              if (result['address'] != null) _detailsController.text = result['address'];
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
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.mugut.gelsin.app',
                        tileDisplay: const TileDisplay.fadeIn(),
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
                            fontFamily: 'Inter',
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
                              fontFamily: 'Inter',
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

