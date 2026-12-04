import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../services/api_service.dart';
import '../models/opportunity.dart';
import '../widgets/opportunity_card.dart';
import 'detail_screen.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';

import 'package:geolocator/geolocator.dart';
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

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialSearchQuery);
    _checkLocationPermission();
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
      _mapController.move(LatLng(position.latitude, position.longitude), 13.0);
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.locateFailed)),
      );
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
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: l10n.ngoProjects,
                        isSelected: _selectedFilterType == OpportunityType.ong,
                        onTap: () => setState(() => _selectedFilterType = OpportunityType.ong),
                      ),
                    ],
                  ),
                ),
              ),
              // Map View
              Expanded(
                flex: 3,
                child: Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.grayLightest,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(20),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      children: [
                        FlutterMap(
                          mapController: _mapController,
                          options: MapOptions(
                            initialCenter: const LatLng(12.2383, -1.5616),
                            initialZoom: 7.0,
                            cameraConstraint: CameraConstraint.contain(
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
                            MarkerLayer(
                              markers: filtered
                                  .where(
                                    (o) =>
                                        o.latitude != null &&
                                        o.longitude != null,
                                  )
                                  .map((o) {
                                    return Marker(
                                      point: LatLng(o.latitude!, o.longitude!),
                                      width: 40,
                                      height: 40,
                                      child: GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute<dynamic>(
                                              builder: (context) =>
                                                  DetailScreen(opportunity: o),
                                            ),
                                          );
                                        },
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryDark,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: AppColors.white,
                                              width: 2,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withAlpha(
                                                  50,
                                                ),
                                                blurRadius: 4,
                                              ),
                                            ],
                                          ),
                                          child: Center(
                                            child: Text(
                                              o.icon,
                                              style: const TextStyle(
                                                fontSize: 20,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  })
                                  .toList(),
                            ),
                          ],
                        ),
                        Positioned(
                          bottom: 16,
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
                      ],
                    ),
                  ),
                ),
              ),
              // Opportunities List
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.selectOpportunity, style: AppTextStyles.h3),
                    Text(
                      '${filtered.length}',
                      style: AppTextStyles.h3.copyWith(
                        color: AppColors.primaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 20),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final opp = filtered[index];
                    return OpportunityCard(
                      opportunity: opp,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<dynamic>(
                            builder: (context) =>
                                DetailScreen(opportunity: opp),
                          ),
                        );
                      },
                    );
                  },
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
