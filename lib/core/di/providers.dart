import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:visualcheckup/features/checkup/data/color_health_analyzer.dart';
import 'package:visualcheckup/features/checkup/data/history_repository.dart';

final analyzerProvider = Provider<ColorHealthAnalyzer>(
  (ref) => ColorHealthAnalyzer(),
);

final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => HistoryRepository(),
);
