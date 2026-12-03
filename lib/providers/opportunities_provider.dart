import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import '../models/opportunity.dart';

final _dataChangeProvider = StreamProvider<int>((ref) {
  final api = ApiService();
  final controller = StreamController<int>.broadcast();
  void listener() => controller.add(0);
  api.addListener(listener);
  ref.onDispose(() {
    api.removeListener(listener);
    controller.close();
  });
  return controller.stream;
});

final opportunitiesProvider = FutureProvider<List<Opportunity>>((ref) {
  ref.watch(_dataChangeProvider);
  return ApiService().getOpportunities();
});

final opportunitiesByTypeProvider =
    FutureProvider.family<List<Opportunity>, String>((ref, type) {
  ref.watch(_dataChangeProvider);
  return ApiService().getOpportunities(type: type);
});

final searchOpportunitiesProvider =
    FutureProvider.family<List<Opportunity>, String>((ref, query) {
  ref.watch(_dataChangeProvider);
  return ApiService().getOpportunities(search: query);
});
