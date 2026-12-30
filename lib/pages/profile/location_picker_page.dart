import 'dart:async';
import 'dart:math' as math;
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
  LatLng? _lastGeocodedPos;

  final ValueNotifier<String> _addressNotifier = ValueNotifier<String>("Salgy ýüklenýär...");
  final ValueNotifier<String> _cityNotifier = ValueNotifier<String>("");
  final ValueNotifier<bool> _isLoadingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isLocatingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isMovingNotifier = ValueNotifier<bool>(false);

  String _currentDistrict = "";
  String _currentStreet = "";
  String _currentBuildingNo = "";
  bool _showGuideModal = false;
  int _mapStyleIndex = 0; // 0: Google Streets, 1: OSM, 2: Google Hybrid Satellite

  final Set<int> _activeMapPointers = <int>{};
  int? _fallbackPanPointer;
  Offset? _fallbackPanStart;
  Offset? _fallbackPanLast;
  bool _flutterMapMovedByGesture = false;
  bool _isFallbackPanning = false;

  Timer? _geocodeDebounce;
  Timer? _searchDebounce;
  String _lastSearchQuery = '';
  List<Map<String, dynamic>> _lastSearchResults = const [];

  late AnimationController _pinAnimController;
  late Animation<double> _pinJumpAnimation;

  static const List<Map<String, dynamic>> _quickCities = [
    {"name": "Aşgabat", "lat": 37.96, "lng": 58.32},
    {"name": "Balkanabat", "lat": 39.51, "lng": 54.36},
    {"name": "Türkmenbaşy", "lat": 40.02, "lng": 52.96},
    {"name": "Mary", "lat": 37.60, "lng": 61.83},
    {"name": "Türkmenabat", "lat": 39.07, "lng": 63.58},
    {"name": "Daşoguz", "lat": 41.83, "lng": 59.96},
    {"name": "Änew", "lat": 37.89, "lng": 58.53},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialLocation != null) {
      _currentPosition = widget.initialLocation!;
      _showGuideModal = false;
    } else {
      _showGuideModal = true;
    }

    _pinAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );

    _pinJumpAnimation = Tween<double>(begin: 0.0, end: -12.0).animate(
      CurvedAnimation(parent: _pinAnimController, curve: Curves.easeOutCubic),
    );

    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (widget.initialLocation != null) {
        _getAddressFromLatLng(_currentPosition);
      } else {
        _determinePosition(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _geocodeDebounce?.cancel();
    _searchDebounce?.cancel();
    _addressNotifier.dispose();
    _cityNotifier.dispose();
    _isLoadingNotifier.dispose();
    _isLocatingNotifier.dispose();
    _isMovingNotifier.dispose();
    _pinAnimController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _determinePosition({bool silent = false}) async {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isRu = langProvider.selectedLang == 'RU';
    bool serviceEnabled;
    LocationPermission permission;

    _isLocatingNotifier.value = true;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _isLocatingNotifier.value = false;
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
        _isLocatingNotifier.value = false;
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
      _isLocatingNotifier.value = false;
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
        desiredAccuracy: silent ? LocationAccuracy.medium : LocationAccuracy.high,
        timeLimit: const Duration(seconds: 6),
      );

      if (!mounted) return;

      _currentPosition = LatLng(position.latitude, position.longitude);
      _mapController.move(_currentPosition, 16.0);
      await _getAddressFromLatLng(_currentPosition);
    } catch (e) {
      debugPrint("Konum alma hatası: $e");
    } finally {
      if (mounted) _isLocatingNotifier.value = false;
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

  void _scheduleReverseGeocode(LatLng position) {
    _geocodeDebounce?.cancel();
    if (_lastGeocodedPos != null) {
      final dLat = (position.latitude - _lastGeocodedPos!.latitude).abs();
      final dLng = (position.longitude - _lastGeocodedPos!.longitude).abs();
      if (dLat < 0.00008 && dLng < 0.00008) {
        return;
      }
    }
    _geocodeDebounce = Timer(const Duration(milliseconds: 350), () {
      _getAddressFromLatLng(position);
    });
  }

  Future<void> _getAddressFromLatLng(LatLng position) async {
    _lastGeocodedPos = position;
    _isLoadingNotifier.value = true;
    final result = await GeocodingHelper.getAddressFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (!mounted) return;
    if (result != null) {
      _addressNotifier.value = result['fullAddress'] ?? 'Balkanabat şäheri';
      _cityNotifier.value = result['city'] ?? 'Balkanabat';
      _currentDistrict = result['district'] ?? '';
      _currentStreet = result['street'] ?? '';
      _currentBuildingNo = result['buildingNo'] ?? '';
    }
    _isLoadingNotifier.value = false;
  }

  Future<List<Map<String, dynamic>>> _debouncedAddressSearch(String rawQuery) async {
    final q = rawQuery.trim();
    if (q.length < 3) return const [];
    if (q == _lastSearchQuery) return _lastSearchResults;

    final completer = Completer<List<Map<String, dynamic>>>();
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 320), () async {
      final results = await GeocodingHelper.searchAddress(q);
      _lastSearchQuery = q;
      _lastSearchResults = results;
      if (!completer.isCompleted) completer.complete(results);
    });
    return completer.future;
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    final targetZoom = (currentZoom + 1.0).clamp(3.0, 19.5);
    _mapController.move(_mapController.camera.center, targetZoom);
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    final targetZoom = (currentZoom - 1.0).clamp(3.0, 19.5);
    _mapController.move(_mapController.camera.center, targetZoom);
  }

  Future<void> _confirmAndProceed() async {
    if (_isLoadingNotifier.value) return;

    final city = _cityNotifier.value.isNotEmpty ? _cityNotifier.value : 'Balkanabat';
    final result = {
      'address': _addressNotifier.value,
      'city': city,
      'district': _currentDistrict,
      'street': _currentStreet,
      'buildingNo': _currentBuildingNo,
      'lat': _currentPosition.latitude,
      'lng': _currentPosition.longitude,
    };

    if (widget.openFormOnSelect) {
      final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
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

  TileLayer _buildActiveTileLayer(BuildContext context) {
    switch (_mapStyleIndex) {
      case 0:
        // Lightweight HTTP/2 CDN street tiles (crisp up to z20, no API key required)
        return TileLayer(
          key: const ValueKey('google_streets'),
          urlTemplate: 'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
          subdomains: const ['0', '1', '2', '3'],
          userAgentPackageName: 'com.mugut.gelsin.app',
          tileDisplay: const TileDisplay.instantaneous(),
          panBuffer: 0,
          keepBuffer: 2,
          maxNativeZoom: 19,
          maxZoom: 20,
        );
      case 1:
        // OpenStreetMap street layer (upscales smoothly past z18 so deep zoom never hangs)
        return TileLayer(
          key: const ValueKey('osm_de'),
          urlTemplate: 'https://tile.openstreetmap.de/{z}/{x}/{y}.png',
          subdomains: const [],
          userAgentPackageName: 'com.mugut.gelsin.app',
          tileDisplay: const TileDisplay.instantaneous(),
          panBuffer: 0,
          keepBuffer: 1,
          maxNativeZoom: 18,
          maxZoom: 20,
        );
      default:
        // Satellite + street labels hybrid layer
        return TileLayer(
          key: const ValueKey('google_hybrid'),
          urlTemplate: 'https://mt{s}.google.com/vt/lyrs=y&x={x}&y={y}&z={z}',
          subdomains: const ['0', '1', '2', '3'],
          userAgentPackageName: 'com.mugut.gelsin.app',
          tileDisplay: const TileDisplay.instantaneous(),
          panBuffer: 0,
          keepBuffer: 1,
          maxNativeZoom: 19,
          maxZoom: 20,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final isRu = langProvider.selectedLang == 'RU';
    final isTr = langProvider.selectedLang == 'TR';

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: SizedBox.expand(
        child: Stack(
          children: [
            // Fullscreen Interactive Map (Positioned.fill + gesture-freeze fallback for iOS Web)
            Positioned.fill(
              child: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (event) {
                  if (_activeMapPointers.length >= 2) {
                    _activeMapPointers.clear();
                  }
                  _activeMapPointers.add(event.pointer);
                  if (_activeMapPointers.length == 1 && !_showGuideModal) {
                    _fallbackPanPointer = event.pointer;
                    _fallbackPanStart = event.localPosition;
                    _fallbackPanLast = event.localPosition;
                    _flutterMapMovedByGesture = false;
                    _isFallbackPanning = false;
                  } else {
                    _fallbackPanPointer = null;
                    _isFallbackPanning = false;
                  }
                },
                onPointerMove: (event) {
                  if (_fallbackPanPointer != event.pointer || _activeMapPointers.length != 1) return;
                  if (_flutterMapMovedByGesture) return;

                  final start = _fallbackPanStart;
                  final last = _fallbackPanLast;
                  if (start == null || last == null) return;

                  if (!_isFallbackPanning && (event.localPosition - start).distance < 6.0) {
                    return;
                  }

                  if (!_isFallbackPanning) {
                    _isFallbackPanning = true;
                    if (!_isMovingNotifier.value) {
                      _isMovingNotifier.value = true;
                      _pinAnimController.forward();
                    }
                  }

                  final delta = last - event.localPosition;
                  _fallbackPanLast = event.localPosition;
                  final camera = _mapController.camera;
                  final oldCenterPt = camera.project(camera.center);
                  final newCenterPt = oldCenterPt + math.Point<double>(delta.dx, delta.dy);
                  final newCenter = camera.unproject(newCenterPt);
                  _currentPosition = newCenter;
                  _mapController.move(newCenter, camera.zoom);
                },
                onPointerUp: (event) {
                  _activeMapPointers.remove(event.pointer);
                  if (_fallbackPanPointer == event.pointer) {
                    if (_isFallbackPanning) {
                      _isMovingNotifier.value = false;
                      _pinAnimController.reverse();
                      _scheduleReverseGeocode(_currentPosition);
                    }
                    _fallbackPanPointer = null;
                    _fallbackPanStart = null;
                    _fallbackPanLast = null;
                    _isFallbackPanning = false;
                  }
                },
                onPointerCancel: (event) {
                  _activeMapPointers.remove(event.pointer);
                  if (_fallbackPanPointer == event.pointer) {
                    if (_isFallbackPanning) {
                      _isMovingNotifier.value = false;
                      _pinAnimController.reverse();
                      _scheduleReverseGeocode(_currentPosition);
                    }
                    _fallbackPanPointer = null;
                    _fallbackPanStart = null;
                    _fallbackPanLast = null;
                    _isFallbackPanning = false;
                  }
                },
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentPosition,
                    initialZoom: 16.0,
                    minZoom: 3.0,
                    maxZoom: 19.5,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.drag |
                          InteractiveFlag.pinchZoom |
                          InteractiveFlag.doubleTapZoom |
                          InteractiveFlag.scrollWheelZoom,
                    ),
                    onPositionChanged: (position, hasGesture) {
                      _currentPosition = position.center;
                      if (hasGesture) {
                        _flutterMapMovedByGesture = true;
                        if (!_isMovingNotifier.value) {
                          _isMovingNotifier.value = true;
                          _pinAnimController.forward();
                          if (_showGuideModal) {
                            setState(() => _showGuideModal = false);
                          }
                        }
                      }
                    },
                    onMapEvent: (event) {
                      if (event is MapEventMoveEnd) {
                        if (_isMovingNotifier.value && !_isFallbackPanning) {
                          _isMovingNotifier.value = false;
                          _pinAnimController.reverse();
                        }
                        _currentPosition = event.camera.center;
                        _scheduleReverseGeocode(_currentPosition);
                      }
                    },
                  ),
                  children: [
                    _buildActiveTileLayer(context),
                  ],
                ),
              ),
            ),

            // Animated 3D Floating Pin in Center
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
                              child: ValueListenableBuilder<bool>(
                                valueListenable: _isLoadingNotifier,
                                builder: (context, isLoading, _) {
                                  return Text(
                                    isLoading
                                        ? (isRu ? "Загрузка..." : "Ýüklenýär...")
                                        : (isRu ? "📍 Это ваш адрес?" : "📍 Salgyňyz şu ýermi?"),
                                    style: const TextStyle(
                                      fontFamily: 'Nunito',
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  );
                                },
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
                            ValueListenableBuilder<bool>(
                              valueListenable: _isMovingNotifier,
                              builder: (context, isMoving, _) {
                                return Container(
                                  width: isMoving ? 14 : 20,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: isMoving ? 0.15 : 0.25),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Top Clean White Header + Quick City Chips (no purple block, no overlap)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 6,
                      left: 14,
                      right: 14,
                      bottom: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: const Border(
                        bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            InkWell(
                              onTap: () => Navigator.pop(context),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: Color(0xFF1E0A45),
                                  size: 18,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                isRu
                                    ? "Выберите место доставки"
                                    : (isTr ? "Teslimat Konumu Seç" : "Eltip bermek ýerini saýlaň"),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  color: Color(0xFF1E0A45),
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 38),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Debounced Search input
                        Autocomplete<Map<String, dynamic>>(
                          optionsBuilder: (TextEditingValue textEditingValue) =>
                              _debouncedAddressSearch(textEditingValue.text),
                          displayStringForOption: (option) => option['displayName'] ?? '',
                          onSelected: (option) {
                            FocusScope.of(context).unfocus();
                            final lat = option['lat'] as double;
                            final lon = option['lon'] as double;
                            _currentPosition = LatLng(lat, lon);
                            _mapController.move(_currentPosition, 16.0);
                            _getAddressFromLatLng(_currentPosition);
                          },
                          fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                            return Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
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
                                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                                    valueListenable: controller,
                                    builder: (context, value, _) {
                                      if (value.text.isEmpty) return const SizedBox.shrink();
                                      return IconButton(
                                        icon: const Icon(Icons.close_rounded, size: 18, color: Colors.grey),
                                        onPressed: () {
                                          controller.clear();
                                          FocusScope.of(context).unfocus();
                                        },
                                      );
                                    },
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
                                  width: MediaQuery.of(context).size.width - 28,
                                  constraints: const BoxConstraints(maxHeight: 220),
                                  child: ListView.separated(
                                    padding: const EdgeInsets.all(8),
                                    shrinkWrap: true,
                                    itemCount: options.length,
                                    separatorBuilder: (context, index) =>
                                        const Divider(height: 1, color: Color(0xFFF3F4F6)),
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

                        const SizedBox(height: 9),

                        Align(
                          alignment: Alignment.centerLeft,
                          child: InkWell(
                            onTap: () => _determinePosition(silent: false),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F3FF),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFDDD6FE)),
                              ),
                              child: ValueListenableBuilder<bool>(
                                valueListenable: _isLocatingNotifier,
                                builder: (context, isLocating, _) {
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      isLocating
                                          ? const SizedBox(
                                              width: 15,
                                              height: 15,
                                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF531ABF)),
                                            )
                                          : const Icon(Icons.my_location_rounded, color: Color(0xFF531ABF), size: 16),
                                      const SizedBox(width: 7),
                                      Text(
                                        isRu
                                            ? "Показать текущее местоположение"
                                            : (isTr ? "Bulunduğum konumu Göster" : "Häzirki ýerleşýän ýerimi görkez"),
                                        style: const TextStyle(
                                          fontFamily: 'Nunito',
                                          color: Color(0xFF531ABF),
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Quick City Selector Chips cleanly positioned right below the white header
                  SizedBox(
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
                            shadowColor: Colors.black12,
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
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
                              _currentPosition = newPos;
                              _mapController.move(newPos, 15.5);
                              _getAddressFromLatLng(newPos);
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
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
                            ? Icons.layers_rounded
                            : (_mapStyleIndex == 1 ? Icons.map_rounded : Icons.satellite_alt_rounded),
                        color: const Color(0xFF5D24C6),
                        size: 22,
                      ),
                      tooltip: isRu ? "Вид карты" : "Karta görnüşi",
                      onPressed: () {
                        setState(() {
                          _mapStyleIndex = (_mapStyleIndex + 1) % 3;
                        });
                        final names = isRu
                            ? [
                                '✨ Четкая городская карта',
                                '🗺️ Стандартная карта (OSM)',
                                '🛰️ Спутниковая карта'
                              ]
                            : [
                                '✨ Dury Şäher Kartasy',
                                '🗺️ Adaty Karta (OSM)',
                                '🛰️ Hemra Kartasy'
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

            // Guide Modal (only if no initial location was passed)
            if (_showGuideModal) ...[
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _showGuideModal = false),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.14),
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
                                child: ValueListenableBuilder<String>(
                                  valueListenable: _cityNotifier,
                                  builder: (context, city, _) {
                                    return Text(
                                      city.isNotEmpty ? city : "Aşgabat, Türkmenistan",
                                      style: const TextStyle(
                                        fontFamily: 'Nunito',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF2B0F6B),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            const Positioned(
                              top: 36,
                              child: Icon(
                                Icons.location_on_rounded,
                                size: 44,
                                color: Color(0xFF5D24C6),
                              ),
                            ),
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
                              isRu ? "Продолжить" : (isTr ? "Devam et" : "Dowam et"),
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

            // Bottom Area: Warning box + Address preview + "Şu ýeri ulan" Action
            if (!_showGuideModal)
              Positioned(
                left: 14,
                right: 14,
                bottom: () {
                  final mq = MediaQuery.of(context);
                  final sysBottom = math.max(mq.padding.bottom, mq.viewPadding.bottom);
                  return sysBottom > 0 ? sysBottom + 14.0 : 28.0;
                }(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFFDF5), Color(0xFFFEF3C7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFCD34D), width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(
                        isRu
                            ? "Пожалуйста, укажите ваш адрес на карте для доставки заказа."
                            : (isTr
                                ? "Lütfen siparişinizi teslim edebilmemiz için haritadan adresinizi girin."
                                : "Haýyş, sargydy eltip bermegimiz üçin kartadan salgyňyzy giriň."),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF78350F),
                          height: 1.35,
                        ),
                      ),
                    ),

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
                                    ValueListenableBuilder<String>(
                                      valueListenable: _cityNotifier,
                                      builder: (context, city, _) {
                                        return Text(
                                          city.isNotEmpty ? city : "Balkanabat",
                                          style: const TextStyle(
                                            fontFamily: 'Nunito',
                                            color: Color(0xFF5D24C6),
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        );
                                      },
                                    ),
                                    ValueListenableBuilder<String>(
                                      valueListenable: _addressNotifier,
                                      builder: (context, address, _) {
                                        return Text(
                                          address,
                                          style: const TextStyle(
                                            fontFamily: 'Nunito',
                                            color: Color(0xFF1E0A45),
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.5,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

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
