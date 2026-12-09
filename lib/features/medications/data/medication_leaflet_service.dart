import 'package:cloud_functions/cloud_functions.dart';

class MedicationLeafletCandidate {
  const MedicationLeafletCandidate({
    required this.setId,
    required this.title,
    required this.publishedDate,
    required this.sourceUrl,
  });

  final String setId;
  final String title;
  final String publishedDate;
  final String sourceUrl;

  factory MedicationLeafletCandidate.fromJson(Map<String, dynamic> json) {
    return MedicationLeafletCandidate(
      setId: json['setId'] as String,
      title: json['title'] as String,
      publishedDate: json['publishedDate'] as String? ?? '',
      sourceUrl: json['sourceUrl'] as String,
    );
  }
}

class MedicationLeafletReview {
  const MedicationLeafletReview({
    required this.title,
    required this.publishedDate,
    required this.sourceUrl,
    required this.summary,
  });

  final String title;
  final String publishedDate;
  final String sourceUrl;
  final String summary;
}

class MedicationLeafletService {
  MedicationLeafletService({FirebaseFunctions? functions})
    : _functions =
          functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  final FirebaseFunctions _functions;

  Future<List<MedicationLeafletCandidate>> search(String medicationName) async {
    final response = await _functions
        .httpsCallable('reviewMedicationLeaflet')
        .call<Map<dynamic, dynamic>>({'medicationName': medicationName});
    final data = response.data['candidates'];
    if (data is! List) {
      throw const FormatException('Invalid medication leaflet search result.');
    }
    return data
        .whereType<Map>()
        .map(
          (item) => MedicationLeafletCandidate.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  Future<MedicationLeafletReview> review(
    MedicationLeafletCandidate candidate, {
    required String languageCode,
  }) async {
    final response = await _functions
        .httpsCallable('reviewMedicationLeaflet')
        .call<Map<dynamic, dynamic>>({
          'setId': candidate.setId,
          'languageCode': languageCode,
        });
    return MedicationLeafletReview(
      title: response.data['title'] as String? ?? candidate.title,
      publishedDate:
          response.data['publishedDate'] as String? ?? candidate.publishedDate,
      sourceUrl: response.data['sourceUrl'] as String? ?? candidate.sourceUrl,
      summary: response.data['summary'] as String,
    );
  }
}
