import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../models/opportunity.dart';
import '../services/api_service.dart';
import '../widgets/opportunity_card.dart';
import 'detail_screen.dart';
import '../l10n/app_localizations.dart';

/// Liste complète des annonces, avec recherche et filtres par type.
///
/// Ouverte depuis l'Accueil :
///  - « Voir tout » (Tendances)  → toutes les annonces
///  - « Annonces agricoles »      → filtre pré-sélectionné « Emploi »
class OpportunitiesListScreen extends StatefulWidget {
  /// Type pré-sélectionné à l'ouverture (null = tous).
  final OpportunityType? initialType;

  const OpportunitiesListScreen({super.key, this.initialType});

  @override
  State<OpportunitiesListScreen> createState() =>
      _OpportunitiesListScreenState();
}

class _OpportunitiesListScreenState extends State<OpportunitiesListScreen> {
  late Future<List<Opportunity>> _future;
  OpportunityType? _selectedType;
  String _searchQuery = '';
  String? _selectedCity;
  int? _dateDays; // null = toutes dates, sinon 7 ou 30
  List<String> _cities = const [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
    _load();
  }

  void _load() {
    // Une seule requête au serveur : les filtres/la recherche
    // sont appliqués ensuite côté client.
    _future = ApiService().getOpportunities().then((list) {
      _cities = list
          .map((o) => o.location.trim())
          .where((l) => l.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
      return list;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Opportunity> _applyFilters(List<Opportunity> all) {
    final query = _searchQuery.trim().toLowerCase();
    final city = _selectedCity?.toLowerCase();
    final cutoff = _dateDays == null
        ? null
        : DateTime.now().subtract(Duration(days: _dateDays!));
    return all.where((o) {
      final matchesType = _selectedType == null || o.type == _selectedType;
      final matchesSearch =
          query.isEmpty ||
          o.title.toLowerCase().contains(query) ||
          o.organization.toLowerCase().contains(query) ||
          o.location.toLowerCase().contains(query);
      final matchesCity =
          city == null || o.location.toLowerCase().contains(city);
      final matchesDate = cutoff == null ||
          (o.createdAt != null && o.createdAt!.isAfter(cutoff));
      return matchesType && matchesSearch && matchesCity && matchesDate;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            // En-tête : retour + titre + recherche + filtres
            Container(
              color: AppColors.white,
              padding: const EdgeInsets.fromLTRB(4, 6, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        color: AppColors.primaryDark,
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          l10n.opportunities,
                          style: AppTextStyles.h3,
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) =>
                          setState(() => _searchQuery = value),
                      decoration: InputDecoration(
                        hintText: l10n.searchOpportunity,
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: AppColors.grayLight,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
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
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        _FilterChip(
                          label: l10n.all,
                          isSelected: _selectedType == null,
                          onTap: () =>
                              setState(() => _selectedType = null),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: l10n.employment,
                          isSelected:
                              _selectedType == OpportunityType.emploi,
                          onTap: () => setState(
                            () => _selectedType = OpportunityType.emploi,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'Formation',
                          isSelected:
                              _selectedType == OpportunityType.formation,
                          onTap: () => setState(
                            () => _selectedType = OpportunityType.formation,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: l10n.equipment,
                          isSelected:
                              _selectedType == OpportunityType.materiel,
                          onTap: () => setState(
                            () => _selectedType = OpportunityType.materiel,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: l10n.market,
                          isSelected:
                              _selectedType == OpportunityType.marche,
                          onTap: () => setState(
                            () => _selectedType = OpportunityType.marche,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Filtres ville + date de publication
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        if (_cities.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(
                              color: _selectedCity == null
                                  ? AppColors.primaryDark
                                  : AppColors.white,
                              border: Border.all(
                                color: AppColors.primaryDark,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedCity,
                                hint: Text(
                                  l10n.allCities,
                                  style: AppTextStyles.caption.copyWith(
                                    color: _selectedCity == null
                                        ? AppColors.white
                                        : AppColors.primaryDark,
                                  ),
                                ),
                                icon: Icon(
                                  Icons.arrow_drop_down,
                                  color: _selectedCity == null
                                      ? AppColors.white
                                      : AppColors.primaryDark,
                                ),
                                style: AppTextStyles.caption.copyWith(
                                  color: _selectedCity == null
                                      ? AppColors.white
                                      : AppColors.primaryDark,
                                  fontWeight: FontWeight.w600,
                                ),
                                items: _cities
                                    .map(
                                      (city) => DropdownMenuItem(
                                        value: city,
                                        child: Text(city),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) => setState(
                                  () => _selectedCity = value,
                                ),
                              ),
                            ),
                          ),
                        if (_cities.isNotEmpty) const SizedBox(width: 8),
                        _FilterChip(
                          label: l10n.all,
                          isSelected: _dateDays == null,
                          onTap: () => setState(() => _dateDays = null),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: l10n.last7Days,
                          isSelected: _dateDays == 7,
                          onTap: () => setState(() => _dateDays = 7),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: l10n.last30Days,
                          isSelected: _dateDays == 30,
                          onTap: () => setState(() => _dateDays = 30),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Liste des annonces
            Expanded(
              child: FutureBuilder<List<Opportunity>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryDark,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            l10n.noResults,
                            style: AppTextStyles.caption,
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: () => setState(_load),
                            icon: const Icon(Icons.refresh),
                            label: Text(l10n.retry),
                          ),
                        ],
                      ),
                    );
                  }

                  final filtered = _applyFilters(snapshot.data ?? []);

                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(
                        l10n.noResults,
                        style: AppTextStyles.caption,
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primaryDark,
                    onRefresh: () async {
                      setState(_load);
                      await _future;
                    },
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(top: 8, bottom: 24),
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

/// Filtre en pastille (identique à celui de la Carte).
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
