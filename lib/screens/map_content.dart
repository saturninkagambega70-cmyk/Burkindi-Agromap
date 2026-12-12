import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../services/api_service.dart';
import '../models/opportunity.dart';
import 'detail_screen.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';

import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';

class MapScreenContent extends StatefulWidget {
  final String? initialSearchQuery;
  const MapScreenContent({super.key, this.initialSearchQuery});

  @override
  State<MapScreenContent> createState() => _MapScreenContentState();
}

class _MapScreenContentState extends State<MapScreenContent> {
  OpportunityType? _selectedFilterType;
  late final TextEditingController _searchController;
  final MapController _mapController = MapController();
  LatLng? _userPos;
  Opportunity? _selected;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialSearchQuery);
    _checkLocationPermission();
  }

  @override
  void didUpdateWidget(covariant MapScreenContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    final q = widget.initialSearchQuery;
    if (q != null && q != oldWidget.initialSearchQuery) {
      _searchController.text = q;
      _selected = null;
      setState(() {});
    }
  }

  Future<void> _checkLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
  }

  Future<void> _locateUser() async {
    try {
      final position = await Geolocator.getCurrentPosition();
      final pos = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() => _userPos = pos);
      _mapController.move(pos, 13.0);
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.locateFailed)),
      );
    }
  }

  Future<void> _openItinerary(Opportunity o) async {
    if (o.latitude == null || o.longitude == null) return;

    // Tente de récupérer la position si elle n'est pas encore connue,
    // pour que l'itinéraire parte bien de la position de l'utilisateur.
    LatLng? originPos = _userPos;
    if (originPos == null) {
      try {
        final permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.always ||
            permission == LocationPermission.whileInUse) {
          final position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 5),
            ),
          );
          originPos = LatLng(position.latitude, position.longitude);
          if (mounted) setState(() => _userPos = originPos);
        }
      } catch (_) {
        // On continue sans origine : Google Maps utilisera la position actuelle.
      }
    }

    final origin = originPos != null
        ? '&origin=${originPos.latitude},${originPos.longitude}'
        : '';
    final destination = '${o.latitude},${o.longitude}';
    final googleUri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1$origin&destination=$destination&travelmode=driving',
    );
    final geoUri = Uri.parse('geo:$destination?q=$destination(${Uri.encodeComponent(o.title)})');

    try {
      var ok = await launchUrl(googleUri, mode: LaunchMode.externalApplication);
      if (!ok) {
        ok = await launchUrl(googleUri, mode: LaunchMode.platformDefault);
      }
      if (!ok) {
        ok = await launchUrl(geoUri, mode: LaunchMode.externalApplication);
      }
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impossible d'ouvrir l'itinéraire.")),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impossible d'ouvrir l'itinéraire.")),
        );
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: FutureBuilder<List<Opportunity>>(
        future: ApiService().getOpportunities(),
        builder: (context, snapshot) {
          final all = snapshot.data ?? [];

          // Apply filters and search
          final filtered = all.where((o) {
            final matchesSearch =
                o.title.toLowerCase().contains(
                  _searchController.text.toLowerCase(),
                ) ||
                o.organization.toLowerCase().contains(
                  _searchController.text.toLowerCase(),
                );

            final matchesType = _selectedFilterType == null || o.type == _selectedFilterType;

            return matchesSearch && matchesType;
          }).toList();

          return Column(
            children: [
              // Header
              Container(
                color: AppColors.white,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.map,
                          color: AppColors.primaryLight,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Text(l10n.opportunityMap, style: AppTextStyles.h3),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: l10n.search,
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: AppColors.grayLight,
                          ),
                        ),
                        filled: true,
                        fillColor: AppColors.grayLightest,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Filter Chips
              Container(
                color: AppColors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _FilterChip(
                        label: l10n.all,
                        isSelected: _selectedFilterType == null,
                        onTap: () => setState(() => _selectedFilterType = null),
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: l10n.market,
                        isSelected: _selectedFilterType == OpportunityType.marche,
                        onTap: () => setState(() => _selectedFilterType = OpportunityType.marche),
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: l10n.offers,
                        isSelected: _selectedFilterType == OpportunityType.emploi,
                        onTap: () => setState(() => _selectedFilterType = OpportunityType.emploi),
                      ),
                    ],
                  ),
                ),
              ),
              // Map View — plein écran, occupe tout l'espace disponible
              Expanded(
                child: Stack(
                      children: [
                        FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            // Centre géographique du Burkina Faso
                            initialCenter: const LatLng(12.3, -1.5),
                            // Affiche tout le Burkina Faso à l'ouverture,
                            // quel que soit l'écran (zoom adapté automatiquement)
                            initialCameraFit: CameraFit.bounds(
                              bounds: LatLngBounds(
                                const LatLng(9.3, -5.6),
                                const LatLng(15.1, 2.5),
                              ),
                              padding: const EdgeInsets.all(16),
                              minZoom: 6,
                            ),
                            // Interdit de zoomer au-delà de la vue "pays entier"
                            minZoom: 6,
                            // Verrouille la caméra : le centre ne peut jamais
                            // quitter le Burkina Faso (impossible de s'égarer)
                            cameraConstraint: CameraConstraint.containCenter(
                              bounds: LatLngBounds(
                                const LatLng(9.3, -5.6),
                                const LatLng(15.1, 2.5),
                              ),
                            ),
                          ),
                          children: [
                            TileLayer(
                              urlTemplate:
                                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.betsaleel.agromap',
                              tileProvider: CancellableNetworkTileProvider(),
                            ),
                            if (_userPos != null && _selected?.latitude != null && _selected?.longitude != null)
                              PolylineLayer(
                                polylines: [
                                  Polyline(
                                    points: [_userPos!, LatLng(_selected!.latitude!, _selected!.longitude!)],
                                    color: AppColors.accentOrange,
                                    strokeWidth: 4,
                                  ),
                                ],
                              ),
                            MarkerLayer(
                              markers: [
                                if (_userPos != null)
                                  Marker(
                                    point: _userPos!,
                                    width: 36,
                                    height: 36,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.blue,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: AppColors.white, width: 3),
                                        boxShadow: [BoxShadow(color: Colors.black.withAlpha(40), blurRadius: 4)],
                                      ),
                                      child: const Icon(Icons.person_pin_circle, color: Colors.white, size: 20),
                                    ),
                                  ),
                                ...filtered
                                  .where((o) => o.latitude != null && o.longitude != null)
                                  .map((o) {
                                    final selected = _selected?.id == o.id;
                                    return Marker(
                                      point: LatLng(o.latitude!, o.longitude!),
                                      width: selected ? 48 : 40,
                                      height: selected ? 48 : 40,
                                      child: GestureDetector(
                                        onTap: () => setState(() => _selected = o),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: selected ? AppColors.accentOrange : AppColors.primaryDark,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: AppColors.white, width: 2),
                                            boxShadow: [BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 4)],
                                          ),
                                          child: Center(child: Text(o.icon, style: TextStyle(fontSize: selected ? 22 : 20))),
                                        ),
                                      ),
                                    );
                                  }),
                              ],
                            ),
                          ],
                        ),
                        Positioned(
                          bottom: _selected != null ? 170 : 16,
                          right: 16,
                          child: FloatingActionButton.small(
                            heroTag: 'locate_me',
                            onPressed: _locateUser,
                            backgroundColor: AppColors.white,
                            child: const Icon(
                              Icons.my_location,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        if (_selected != null)
                          Positioned(
                            left: 12,
                            right: 12,
                            bottom: 16,
                            child: Material(
                              elevation: 6,
                              borderRadius: BorderRadius.circular(14),
                              color: AppColors.white,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(_selected!.icon, style: const TextStyle(fontSize: 24)),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                            Text(_selected!.title, style: AppTextStyles.bodyBold, maxLines: 1, overflow: TextOverflow.ellipsis),
                                            Text(_selected!.location, style: AppTextStyles.small.copyWith(color: AppColors.grayMedium), maxLines: 1, overflow: TextOverflow.ellipsis),
                                          ]),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.close),
                                          onPressed: () => setState(() => _selected = null),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            onPressed: (_selected!.latitude != null && _selected!.longitude != null)
                                                ? () => _openItinerary(_selected!)
                                                : null,
                                            icon: const Icon(Icons.directions_outlined),
                                            label: const Text('Itinéraire'),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: () => Navigator.push(
                                              context,
                                              MaterialPageRoute<dynamic>(builder: (_) => DetailScreen(opportunity: _selected!)),
                                            ),
                                            icon: const Icon(Icons.visibility_outlined),
                                            label: const Text('Détails'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryDark : AppColors.white,
          border: Border.all(color: AppColors.primaryDark, width: 2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: isSelected ? AppColors.white : AppColors.primaryDark,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
