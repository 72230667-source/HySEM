import '../models/energy_system_config.dart';
import '../screens/appliance.dart';
import '../screens/appliance_store.dart';
import '../screens/scenario.dart';
import '../screens/scenario_store.dart';
import 'weather_service.dart';

class EnergyPlanningService {
  // Hourly solar radiation is measured in W/m².
  // Missing readings are excluded from the assessment.

  static bool hasGoodSolarForecast(List<HourlyWeatherForecast> hourly) {
    final daytimeHours = hourly.where((hour) {
      return hour.time.hour >= 9 &&
          hour.time.hour <= 16 &&
          hour.shortwaveRadiation != null;
    }).toList();

    if (daytimeHours.isEmpty) return false;

    final goodHours = daytimeHours
        .where((hour) => hour.shortwaveRadiation! >= 500)
        .length;

    return goodHours >= 2;
  }

  static bool hasPoorSolarForecast(List<HourlyWeatherForecast> hourly) {
    final daytimeHours = hourly.where((hour) {
      return hour.time.hour >= 9 &&
          hour.time.hour <= 16 &&
          hour.shortwaveRadiation != null;
    }).toList();

    if (daytimeHours.isEmpty) return false;

    final poorHours = daytimeHours
        .where((hour) => hour.shortwaveRadiation! < 200)
        .length;

    return poorHours >= daytimeHours.length / 2;
  }

  // Compare saved scenarios with current planning conditions.
  static EnergyPlanRecommendation recommendScenario({
    required bool hasGoodSolarForecast,
    required bool hasPoorSolarForecast,
    required bool gridAvailable,
    List<Appliance>? appliances,
    EnergySystemConfig? config,
  }) {
    final scenarios = ScenarioStore.instance.scenarios;

    if (scenarios.isEmpty) {
      return const EnergyPlanRecommendation(
        recommendedScenario: null,
        title: 'Create an energy scenario',
        reason: 'No saved scenarios are available yet.',
        suggestNewScenario: true,
      );
    }

    final householdAppliances =
        appliances ?? ApplianceStore.instance.appliances;

    if (householdAppliances.isEmpty) {
      return const EnergyPlanRecommendation(
        recommendedScenario: null,
        title: 'Add your appliances first',
        reason:
            'Add your household appliances and assign their priorities '
            'before HySEM can compare energy scenarios.',
        suggestNewScenario: false,
      );
    }

    final solarApplicable = config?.hasSolar ?? true;

    final rankedScenarios = scenarios.map((scenario) {
      final reasons = <String>[];

      final score = _evaluateScenario(
        scenario: scenario,
        appliances: householdAppliances,
        gridAvailable: gridAvailable,
        hasGoodSolarForecast: solarApplicable && hasGoodSolarForecast,
        hasPoorSolarForecast: solarApplicable && hasPoorSolarForecast,
        reasons: reasons,
      );

      return _RankedScenario(
        scenario: scenario,
        score: score,
        reasons: reasons,
      );
    }).toList();

    rankedScenarios.sort((a, b) {
      final comparison = b.score.compareTo(a.score);

      if (comparison != 0) return comparison;

      return a.scenario.name.compareTo(b.scenario.name);
    });

    final best = rankedScenarios.first;

    if (best.score <= 0) {
      return const EnergyPlanRecommendation(
        recommendedScenario: null,
        title: 'A new scenario may be needed',
        reason:
            'None of the saved scenarios sufficiently matches the current '
            'planning conditions. Review your appliance priorities, '
            'grid rules, and battery reserve.',
        suggestNewScenario: true,
      );
    }

    return EnergyPlanRecommendation(
      recommendedScenario: best.scenario,
      title: 'Recommended: ${best.scenario.name}',
      reason: best.reasons.isEmpty
          ? 'This scenario has the best compatibility with the current '
                'planning conditions.'
          : best.reasons.join(' '),
      suggestNewScenario: false,
    );
  }

  static int _evaluateScenario({
    required EnergyScenario scenario,
    required List<Appliance> appliances,
    required bool gridAvailable,
    required bool hasGoodSolarForecast,
    required bool hasPoorSolarForecast,
    required List<String> reasons,
  }) {
    int score = 0;

    final priorityCounts = <AppliancePriority, int>{
      AppliancePriority.critical: 0,
      AppliancePriority.medium: 0,
      AppliancePriority.low: 0,
    };

    for (final appliance in appliances) {
      final priority =
          scenario.appliancePriorities[appliance.id] ?? appliance.priority;

      priorityCounts[priority] = priorityCounts[priority]! + 1;
    }

    // Critical appliances carry the greatest weight.
    // The grid availability determines which rule set is evaluated.
    final rules = gridAvailable
        ? scenario.gridAvailableRules
        : scenario.gridUnavailableRules;

    final criticalAction = rules[AppliancePriority.critical];

    final mediumAction = rules[AppliancePriority.medium];

    final lowAction = rules[AppliancePriority.low];

    final criticalCount = priorityCounts[AppliancePriority.critical]!;

    final mediumCount = priorityCounts[AppliancePriority.medium]!;

    final lowCount = priorityCounts[AppliancePriority.low]!;

    if (criticalCount > 0) {
      switch (criticalAction) {
        case ScenarioApplianceAction.operate:
          score += 6;
          reasons.add('Critical appliances are allowed to operate.');
          break;
        case ScenarioApplianceAction.delay:
          score += 1;
          reasons.add('Critical appliances are delayed.');
          break;
        case ScenarioApplianceAction.keepOff:
          score -= 8;
          reasons.add(
            'Critical appliances are kept OFF, which may not '
            'suit household needs.',
          );
          break;
        case null:
          score -= 4;
          reasons.add('A rule for critical appliances is missing.');
          break;
      }
    }

    if (mediumCount > 0) {
      switch (mediumAction) {
        case ScenarioApplianceAction.operate:
          score += 2;
          break;
        case ScenarioApplianceAction.delay:
          score += 3;
          reasons.add(
            'Medium-priority appliances can be delayed to '
            'manage energy demand.',
          );
          break;
        case ScenarioApplianceAction.keepOff:
          score += 1;
          break;
        case null:
          score -= 2;
          break;
      }
    }

    if (lowCount > 0) {
      switch (lowAction) {
        case ScenarioApplianceAction.operate:
          score += 0;
          break;
        case ScenarioApplianceAction.delay:
          score += 2;
          break;
        case ScenarioApplianceAction.keepOff:
          score += 3;
          reasons.add(
            'Low-priority appliances are restricted to '
            'help conserve energy.',
          );
          break;
        case null:
          score -= 1;
          break;
      }
    }

    // Favor weather-aware scenarios when solar conditions are favorable.
    if (hasGoodSolarForecast) {
      if (scenario.useWeatherForecast) {
        score += 3;
        reasons.add('The scenario considers favorable solar conditions.');
      } else {
        score -= 1;
      }
    }

    // Favor a higher reserve when solar conditions are poor.
    if (hasPoorSolarForecast) {
      if (scenario.batteryReservePercent >= 30) {
        score += 3;
        reasons.add(
          'Its higher battery reserve provides additional '
          'protection during limited solar conditions.',
        );
      } else if (scenario.batteryReservePercent >= 20) {
        score += 1;
        reasons.add(
          'It maintains a battery reserve during limited '
          'solar conditions.',
        );
      } else {
        score -= 2;
        reasons.add(
          'Its battery reserve is relatively low for '
          'limited solar conditions.',
        );
      }
    }

    return score;
  }
}

class EnergyPlanRecommendation {
  final EnergyScenario? recommendedScenario;
  final String title;
  final String reason;
  final bool suggestNewScenario;

  const EnergyPlanRecommendation({
    required this.recommendedScenario,
    required this.title,
    required this.reason,
    required this.suggestNewScenario,
  });
}

class _RankedScenario {
  final EnergyScenario scenario;
  final int score;
  final List<String> reasons;

  const _RankedScenario({
    required this.scenario,
    required this.score,
    required this.reasons,
  });
}
