import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/factor_scores.dart';
import '../services/factor_analysis_service.dart';

final factorScoresProvider = FutureProvider.family<FactorScores, String>((ref, symbol) async {
  return FactorAnalysisService.analyze(symbol);
});
