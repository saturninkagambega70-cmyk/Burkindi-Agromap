import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/text_styles.dart';
import '../services/api_service.dart';
import '../models/opportunity.dart';
import '../widgets/opportunity_card.dart';
import 'detail_screen.dart';
import '../l10n/app_localizations.dart';

class EquipmentScreenContent extends StatefulWidget {
  final String? initialSearchQuery;
  const EquipmentScreenContent({super.key, this.initialSearchQuery});

  @override
  State<EquipmentScreenContent> createState() => _EquipmentScreenContentState();
}

class _EquipmentScreenContentState extends State<EquipmentScreenContent> {
  late final TextEditingController _searchController;
  
  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialSearchQuery);
  }

  @override
  void didUpdateWidget(covariant EquipmentScreenContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    final q = widget.initialSearchQuery;
    if (q != null && q != oldWidget.initialSearchQuery) {
      _searchController.text = q;
      setState(() {});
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
          final equipment = all.where((o) => o.type == OpportunityType.materiel).toList();
          
          final query = _searchController.text.toLowerCase();
          final filtered = query.isEmpty 
              ? equipment 
              : equipment.where((e) => 
                  e.title.toLowerCase().contains(query) || 
                  e.description.toLowerCase().contains(query)).toList();

          return Column(
            children: [
              // Header
              Container(
                color: AppColors.white,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('🚜', style: TextStyle(fontSize: 32)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Matériel agricole', style: AppTextStyles.h2),
                              const Text('Acheter du matériel agricole', style: AppTextStyles.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: l10n.searchEquipment,
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(color: AppColors.grayLight),
                        ),
                        filled: true,
                        fillColor: AppColors.grayLightest,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
              // Stats Banner
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.info, Color(0xFF2980B9)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatItem(icon: Icons.agriculture, value: '${equipment.length}', label: l10n.statsBannerTools),
                    _StatItem(icon: Icons.location_on, value: '${equipment.map((e) => e.location).toSet().length}', label: l10n.statsBannerZones),
                    _StatItem(icon: Icons.shopping_cart, value: '${equipment.where((e) => e.isPayable).length}', label: l10n.buy),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.equipmentAvailable, style: AppTextStyles.h3),
                    Text('${filtered.length}', style: AppTextStyles.h3.copyWith(color: AppColors.info)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 20),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final e = filtered[index];
                    return OpportunityCard(
                      opportunity: e,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute<dynamic>(
                            builder: (context) => DetailScreen(opportunity: e),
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

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _StatItem({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.white, size: 24),
        const SizedBox(height: 4),
        Text(value, style: AppTextStyles.bodyBold.copyWith(color: AppColors.white)),
        Text(label, style: AppTextStyles.small.copyWith(color: AppColors.white)),
      ],
    );
  }
}
