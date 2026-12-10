enum RecommendationStatus { canTurnOn, wait, keepOff, insufficientInformation }

class ApplianceRecommendation {
  final String applianceId;
  final String applianceName;
  final RecommendationStatus status;
  final String title;
  final String message;
  final String reason;

  const ApplianceRecommendation({
    required this.applianceId,
    required this.applianceName,
    required this.status,
    required this.title,
    required this.message,
    required this.reason,
  });
}
