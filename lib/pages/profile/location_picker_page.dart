import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../utils/geocoding_helper.dart';
import '../../providers/language_provider.dart';
import 'add_address_page.dart';

class LocationPickerPage extends StatefulWidget {
  final LatLng? initialLocation;
  final bool openFormOnSelect;

  const LocationPickerPage({
    super.key,
    this.initialLocation,
    this.openFormOnSelect = false,
  });

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  LatLng _currentPosition = const LatLng(37.96, 58.32); // Default to Ashgabat
  String _currentAddress = "Salgy ýüklenýär...";
  String _currentCity = "";
  String _currentDistrict = "";
  String _currentStreet = "";
  String _currentBuildingNo = "";
  bool _isLoading = false;
  bool _isLocating = false;
  bool _isMoving = false;
  bool _showGuideModal = true;
  int _mapStyleIndex = 0; // 0: Modern Vector / ArcGIS, 1: OSM HOT, 2: Topo, 3: OSM

  late AnimationController _pinAnimController;
  late Animation<double> _pinJumpAnimation;

  final List<Map<String, dynamic>> _quickCities = [
    {"name": "Aşgabat", "lat": 37.96, "lng": 58.32},
    {"name": "Balkanabat", "lat": 39.51, "lng": 54.36},
    {"name": "Türkmenbaşy", "lat": 40.02, "lng": 52.96},
    {"name": "Mary", "lat": 37.60, "lng": 61.83},
    {"name": "Türkmenabat", "lat": 39.07, "lng": 63.58},
    {"name": "Daşoguz", "lat": 41.83, "lng": 59.96},
    {"name": "Änew", "lat": 37.89, "lng": 58.53},
  ];

  // Map Tile Sources
  final List<String> _tileUrls = [
    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}', // 0: ArcGIS HD Uydu
    'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png', // 1: OSM HOT
    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Topo_Map/MapServer/tile/{z}/{y}/{x}', // 2: Esri Topo
    'https://tile.openstreetmap.org/{z}/{x}/{y}.png', // 3: Standart OSM
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialLocation != null) {
      _currentPosition = widget.initialLocation!;
    }

    _pinAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    _pinJumpAnimation = Tween<double>(begin: 0.0, end: -14.0).animate(
      CurvedAnimation(parent: _pinAnimController, curve: Curves.easeOutCubic),
    );

    SchedulerBinding.instance.addPostFrameCallback((_) {
      _determinePosition(silent: true);
    });
  }

  @override
  void dispose() {
    _pinAnimController.dispose();
    super.dispose();
  }

  Future<void> _determinePosition({bool silent = false}) async {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isRu = langProvider.selectedLang == 'RU';
    bool serviceEnabled;
    LocationPermission permission;

    setState(() => _isLocating = true);

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _isLocating = false);
      if (!silent) {
        _showErrorSnackBar(
          isRu ? 'Службы геолокации отключены. Включите геолокацию.' : 'Ýerleşiş hyzmatlary öçük. Ýerleşişi açyň.',
          isRu ? 'НАСТРОЙКИ' : 'SAZLAMALAR',
          () {
            Geolocator.openLocationSettings();
          },
        );
      }
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _isLocating = false);
        if (!silent) {
          _showErrorSnackBar(
            isRu ? 'В разрешении на определение местоположения отказано.' : 'Ýerleşiş rugsady berilmedi.',
            isRu ? 'РАЗРЕШИТЬ' : 'RUGSAT BER',
            () {
              Geolocator.requestPermission();
            },
          );
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() => _isLocating = false);
      if (!silent) {
        _showErrorSnackBar(
          isRu ? 'В доступе к геолокации отказано навсегда.' : 'Ýerleşiş rugsady hemişelik ýapyk.',
          isRu ? 'НАСТРОЙКИ' : 'SAZLAMALAR',
          () {
            Geolocator.openAppSettings();
          },
        );
      }
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (!mounted) return;

      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _mapController.move(_currentPosition, 16);
      });

      await _getAddressFromLatLng(_currentPosition);
    } catch (e) {
      debugPrint("Konum alma hatası: $e");
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _showErrorSnackBar(String message, String? actionLabel, VoidCallback? onAction) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 4),
        action: actionLabel != null ? SnackBarAction(label: actionLabel, textColor: Colors.white, onPressed: onAction!) : null,
      ),
    );
  }

  Future<void> _getAddressFromLatLng(LatLng position) async {
    setState(() => _isLoading = true);
    final result = await GeocodingHelper.getAddressFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (result != null && mounted) {
      setState(() {
        _currentAddress = result['fullAddress'] ?? 'Balkanabat şäheri';
        _currentCity = result['city'] ?? 'Balkanabat';
        _currentDistrict = result['district'] ?? '';
        _currentStreet = result['street'] ?? '';
        _currentBuildingNo = result['buildingNo'] ?? '';
        _isLoading = false;
      });
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_currentPosition, (currentZoom + 1).clamp(3.0, 18.0));
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_currentPosition, (currentZoom - 1).clamp(3.0, 18.0));
  }

  Future<void> _confirmAndProceed() async {
    if (_isLoading) return;

    final result = {
      'address': _currentAddress,
      'city': _currentCity.isNotEmpty ? _currentCity : 'Balkanabat',
      'district': _currentDistrict,
      'street': _currentStreet,
      'buildingNo': _currentBuildingNo,
      'lat': _currentPosition.latitude,
      'lng': _currentPosition.longitude,
    };

    if (widget.openFormOnSelect) {
      // Transition smoothly to AddAddressPage pre-filled with selected map data
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) => AddAddressPage(
            initialMapData: result,
          ),
        ),
      );

      if (saved == true && mounted) {
        Navigator.pop(context, true);
      }
    } else {
      Navigator.pop(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final isRu = langProvider.selectedLang == 'RU';
    final isTr = langProvider.selectedLang == 'TR';

    final topHeaderHeight = MediaQuery.of(context).padding.top + 146;

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: SizedBox.expand(
        child: Stack(
          children: [
            // 🗺️ Fullscreen Interactive Map
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentPosition,
                initialZoom: 15.5,
                onPositionChanged: (position, hasGesture) {
                  if (hasGesture) {
                    if (!_isMoving) {
                      setState(() {
                        _isMoving = true;
                        if (_showGuideModal) _showGuideModal = false; // Auto dismiss guide on map pan
                      });
                      _pinAnimController.forward();
                    }
                    _currentPosition = position.center;
                  }
                },
                onMapEvent: (event) {
                  if (event is MapEventMoveEnd) {
                    setState(() => _isMoving = false);
                    _pinAnimController.reverse();
                    _getAddressFromLatLng(_currentPosition);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: _tileUrls[_mapStyleIndex],
                  userAgentPackageName: 'com.mugut.gelsin.app',
                  tileDisplay: const TileDisplay.fadeIn(),
                  maxZoom: 19,
                ),
                if (_mapStyleIndex == 0) ...[
                  TileLayer(
                    urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Transportation/MapServer/tile/{z}/{y}/{x}',
                    userAgentPackageName: 'com.mugut.gelsin.app',
                    tileDisplay: const TileDisplay.fadeIn(),
                    maxZoom: 19,
                  ),
                  TileLayer(
                    urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Boundaries_and_Places/MapServer/tile/{z}/{y}/{x}',
                    userAgentPackageName: 'com.mugut.gelsin.app',
                    tileDisplay: const TileDisplay.fadeIn(),
                    maxZoom: 19,
                  ),
                ],
              ],
            ),

            // 📍 Animated 3D Floating Pin in Center
            IgnorePointer(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 38),
                  child: AnimatedBuilder(
                    animation: _pinJumpAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _pinJumpAnimation.value),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Speech Bubble
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF2B0F6B), Color(0xFF5D24C6)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF5D24C6).withValues(alpha: 0.35),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Text(
                                _isLoading
                                    ? (isRu ? "Загрузка..." : "Ýüklenýär...")
                                    : (isRu ? "📍 Это ваш адрес?" : "📍 Salgyňyz şu ýermi?"),
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),

                            // 3D Teardrop Pin
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  size: 54,
                                  color: Color(0xFF5D24C6),
                                ),
                                Positioned(
                                  top: 14,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Ground Shadow
                            Container(
                              width: _isMoving ? 14 : 20,
                              height: 6,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: _isMoving ? 0.15 : 0.25),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // 🟣 Top Purple Header (Getir style: Back button, Title, Search bar, and Current Location trigger)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 6,
                  left: 12,
                  right: 12,
                  bottom: 12,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2B0F6B), Color(0xFF4C1D95)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top Bar Title Row
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Text(
                            isRu
                                ? "Выберите место доставки"
                                : (isTr ? "Teslimat Konumu Seç" : "Eltip bermek ýerini saýlaň"),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 44),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Search input
                    Autocomplete<Map<String, dynamic>>(
                      optionsBuilder: (TextEditingValue textEditingValue) async {
                        if (textEditingValue.text.isEmpty || textEditingValue.text.length < 3) {
                          return const Iterable<Map<String, dynamic>>.empty();
                        }
                        return await GeocodingHelper.searchAddress(textEditingValue.text);
                      },
                      displayStringForOption: (option) => option['displayName'] ?? '',
                      onSelected: (option) {
                        FocusScope.of(context).unfocus();
                        final lat = option['lat'] as double;
                        final lon = option['lon'] as double;
                        setState(() {
                          _currentPosition = LatLng(lat, lon);
                          _mapController.move(_currentPosition, 16);
                        });
                        _getAddressFromLatLng(_currentPosition);
                      },
                      fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                        return Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F3FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: TextField(
                            controller: controller,
                            focusNode: focusNode,
                            onEditingComplete: onEditingComplete,
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E0A45),
                            ),
                            decoration: InputDecoration(
                              hintText: isRu
                                  ? "Поиск улицы, квартала или места..."
                                  : (isTr ? "Mahalle, sokak veya cadde ara" : "Köçe, kwartal ýa-da ýer gözläň..."),
                              hintStyle: const TextStyle(fontFamily: 'Nunito', color: Color(0xFF6B7280), fontSize: 13),
                              prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF5D24C6), size: 21),
                              suffixIcon: controller.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close_rounded, size: 18, color: Colors.grey),
                                      onPressed: () {
                                        controller.clear();
                                        FocusScope.of(context).unfocus();
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                          ),
                        );
                      },
                      optionsViewBuilder: (context, onSelected, options) {
                        return Align(
                          alignment: Alignment.topLeft,
                          child: Material(
                            elevation: 8,
                            borderRadius: BorderRadius.circular(16),
                            color: Colors.white,
                            child: Container(
                              width: MediaQuery.of(context).size.width - 24,
                              constraints: const BoxConstraints(maxHeight: 220),
                              child: ListView.separated(
                                padding: const EdgeInsets.all(8),
                                shrinkWrap: true,
                                itemCount: options.length,
                                separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF3F4F6)),
                                itemBuilder: (context, index) {
                                  final option = options.elementAt(index);
                                  return ListTile(
                                    leading: const Icon(Icons.location_on_rounded, color: Color(0xFF5D24C6), size: 18),
                                    title: Text(
                                      option['displayName'] ?? '',
                                      style: const TextStyle(fontFamily: 'Nunito', fontSize: 13, fontWeight: FontWeight.w600),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onTap: () => onSelected(option),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 8),

                    // "Bulunduğum konumu Göster" GPS quick action row - Dahada belirgin hale getirildi
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        onTap: () => _determinePosition(silent: false),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD500),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.18),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _isLocating
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2B0F6B)),
                                    )
                                  : const Icon(Icons.my_location_rounded, color: Color(0xFF2B0F6B), size: 17),
                              const SizedBox(width: 7),
                              Text(
                                isRu
                                    ? "Показать текущее местоположение"
                                    : (isTr ? "Bulunduğum konumu Göster" : "Häzirki ýerleşýän ýerimi görkez"),
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  color: Color(0xFF2B0F6B),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Quick City Selector Chips
            Positioned(
              top: topHeaderHeight + 6,
              left: 0,
              right: 0,
              child: SizedBox(
                height: 36,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  itemCount: _quickCities.length,
                  itemBuilder: (context, index) {
                    final city = _quickCities[index];
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        elevation: 2,
                        shadowColor: Colors.black26,
                        backgroundColor: Colors.white.withValues(alpha: 0.95),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFEDE9FE), width: 1),
                        ),
                        avatar: const Icon(Icons.location_city_rounded, size: 15, color: Color(0xFF5D24C6)),
                        label: Text(
                          city['name'],
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: Color(0xFF1E0A45),
                          ),
                        ),
                        onPressed: () {
                          final LatLng newPos = LatLng(city['lat'], city['lng']);
                          setState(() {
                            _currentPosition = newPos;
                            _mapController.move(newPos, 15.5);
                          });
                          _getAddressFromLatLng(newPos);
                        },
                      ),
                    );
                  },
                ),
              ),
            ),

            // Map Style Layer Toggle and Zoom controls on right
            Positioned(
              right: 16,
              bottom: MediaQuery.of(context).padding.bottom + 230,
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: Icon(
                        _mapStyleIndex == 0
                            ? Icons.satellite_alt_rounded
                            : (_mapStyleIndex == 1
                                ? Icons.apartment_rounded
                                : (_mapStyleIndex == 2 ? Icons.terrain_rounded : Icons.map_rounded)),
                        color: const Color(0xFF5D24C6),
                        size: 22,
                      ),
                      tooltip: isRu ? "Вид карты" : "Karta görnüşi",
                      onPressed: () {
                        setState(() {
                          _mapStyleIndex = (_mapStyleIndex + 1) % _tileUrls.length;
                        });
                        final names = isRu
                            ? [
                                '🛰️ ArcGIS HD Спутник + Здания',
                                '🏢 Городская карта (OSM)',
                                '⛰️ Esri Топографическая',
                                '🗺️ Стандартная карта'
                              ]
                            : [
                                '🛰️ ArcGIS HD Hemra + Jaýlar',
                                '🏢 Döwrebap Şäher (OSM)',
                                '⛰️ Esri Topo Karta',
                                '🗺️ Standart Karta'
                              ];
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              names[_mapStyleIndex],
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            duration: const Duration(milliseconds: 1400),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: const Color(0xFF1E0A45),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.add_rounded, color: Color(0xFF1E0A45), size: 22),
                      onPressed: _zoomIn,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.remove_rounded, color: Color(0xFF1E0A45), size: 22),
                      onPressed: _zoomOut,
                    ),
                  ),
                ],
              ),
            ),

            // 🎯 Getir-Style Floating Explanatory Modal (Turkmen / Russian / Turkish)
            if (_showGuideModal) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _showGuideModal = false),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.45),
                  ),
                ),
              ),
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Close (X) icon in top right
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _showGuideModal = false),
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close_rounded, color: Colors.black54, size: 20),
                            ),
                          ),
                        ],
                      ),

                      // Title
                      Text(
                        isRu
                            ? "Перемещайте карту для выбора адреса."
                            : (isTr
                                ? "Haritayı kaydırarak konumunuzu düzenleyebilirsiniz."
                                : "Kartany süýşürip ýeriňizi kesgitläp bilersiňiz."),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w900,
                          fontSize: 15.5,
                          color: Color(0xFF1E0A45),
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Illustration Graphic (Map rings, Pin, Swipe Hand)
                      Container(
                        width: double.infinity,
                        height: 124,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F5FD),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFEDE9FE), width: 1.2),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              size: const Size(double.infinity, 124),
                              painter: _MapGridDecorationPainter(),
                            ),
                            // City tag pill
                            Positioned(
                              top: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.08),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  _currentCity.isNotEmpty ? "$_currentCity, Türkmenistan" : "Aşgabat, Türkmenistan",
                                  style: const TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF2B0F6B),
                                  ),
                                ),
                              ),
                            ),
                            // Center Pin
                            const Positioned(
                              top: 36,
                              child: Icon(
                                Icons.location_on_rounded,
                                size: 44,
                                color: Color(0xFF5D24C6),
                              ),
                            ),
                            // Swipe Hand Indicator
                            Positioned(
                              top: 64,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF5D24C6).withValues(alpha: 0.25),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.swipe_rounded,
                                  size: 26,
                                  color: Color(0xFF5D24C6),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Subtitle
                      Text(
                        isRu
                            ? "Доставка будет выполнена по адресу, выбранному на карте."
                            : (isTr
                                ? "Teslimatınız haritada seçtiğiniz konuma yapılacaktır."
                                : "Sargydyňyz kartada saýlan ýeriňize eltilip berler."),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Color(0xFF4B5563),
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Dismiss Button
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () => setState(() => _showGuideModal = false),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2B0F6B),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: Center(
                            child: Text(
                              isRu ? "Понятно" : (isTr ? "Anladım" : "Düşnükli"),
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // ⚠️ Bottom Area: Getir-style Warning box + Address preview + "Şu ýeri ulan" Action
            if (!_showGuideModal)
              Positioned(
              left: 14,
              right: 14,
              bottom: MediaQuery.of(context).padding.bottom + 12,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ⚠️ Warning Box (Getir exact replica)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFE8DA), // Beige match to Getir screenshot
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFD4C8B5), width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: Color(0xFF92671A), size: 24),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isRu
                                ? "Убедитесь, что выбрали вход в здание на карте. Неправильный выбор может задержать доставку заказа."
                                : (isTr
                                    ? "Harita üzerinde bina girişini seçtiğinden emin ol. Bina girişini doğru seçmediğin durumlarda siparişinin teslimatıyla ilgili sorun yaşayabilirsin."
                                    : "Kartada jaýyň girelgesini saýlanyňyza göz ýetiriň. Dogry saýlamadyk ýagdaýyňyzda sargydyňyz gijigip biler."),
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2E2619),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Bottom Card with Address Preview & Confirm CTA Button
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFFF3F4F6), width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Address text preview row
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                color: Color(0xFFEDE9FE),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.location_on_rounded, color: Color(0xFF5D24C6), size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _currentCity.isNotEmpty ? _currentCity : "Balkanabat",
                                    style: const TextStyle(
                                      fontFamily: 'Nunito',
                                      color: Color(0xFF5D24C6),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    _currentAddress,
                                    style: const TextStyle(
                                      fontFamily: 'Nunito',
                                      color: Color(0xFF1E0A45),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Big Action Button ("Bu Konumu Kullan" / "Şu ýeri ulan")
                        GestureDetector(
                          onTap: _confirmAndProceed,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF2B0F6B), Color(0xFF5D24C6)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF5D24C6).withValues(alpha: 0.35),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  isRu
                                      ? "Использовать это место"
                                      : (isTr ? "Bu Konumu Kullan" : "Şu ýeri ulan"),
                                  style: const TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapGridDecorationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFDDD6FE).withValues(alpha: 0.5)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height / 2 + 10);
    canvas.drawCircle(center, 26, paint);
    canvas.drawCircle(center, 46, paint);
    canvas.drawCircle(center, 66, paint);

    paint.strokeWidth = 1.8;
    paint.color = const Color(0xFFEDE9FE).withValues(alpha: 0.8);
    canvas.drawLine(Offset(0, size.height * 0.35), Offset(size.width, size.height * 0.75), paint);
    canvas.drawLine(Offset(size.width * 0.25, 0), Offset(size.width * 0.75, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
