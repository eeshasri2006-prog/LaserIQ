class HealingAnalysis {
  final String severity; // 'Mild', 'Moderate', 'Severe'
  final String healingRate; // 'Fast', 'Moderate', 'Slow'
  final int estimatedWeeks;
  final int sessions;
  final int healingScore;
  final List<String> riskFactors;

  const HealingAnalysis({
    required this.severity,
    required this.healingRate,
    required this.estimatedWeeks,
    required this.sessions,
    required this.healingScore,
    required this.riskFactors,
  });
}

double _parseNum(dynamic value, double fallback) {
  if (value == null) return fallback;
  final digitsOnly = value.toString().replaceAll(RegExp(r'[^0-9.]'), '');
  return double.tryParse(digitsOnly) ?? fallback;
}

HealingAnalysis analyzePatient(Map<String, dynamic> patient) {
  final pocketDepth = _parseNum(patient['pocketDepth'], 3.0);
  final boneLoss = _parseNum(patient['boneLoss'], 10.0);
  final bleeding = patient['bleedingOnProbing'] ?? 'No';
  final furcation = patient['furcationInvolvement'] ?? 'None';
  final mobility = patient['mobilityGrade'] ?? 'Grade 0';

  int riskScore = 0;
  final List<String> risks = [];

  if (pocketDepth >= 6) {
    riskScore += 2;
    risks.add('Deep periodontal pockets (${pocketDepth.toStringAsFixed(1)} mm)');
  } else if (pocketDepth >= 4) {
    riskScore += 1;
    risks.add('Moderate pocket depth (${pocketDepth.toStringAsFixed(1)} mm)');
  }

  if (boneLoss >= 40) {
    riskScore += 2;
    risks.add('Significant bone loss (${boneLoss.toStringAsFixed(0)}%)');
  } else if (boneLoss >= 20) {
    riskScore += 1;
    risks.add('Moderate bone loss (${boneLoss.toStringAsFixed(0)}%)');
  }

  if (bleeding == 'Yes') {
    riskScore += 1;
    risks.add('Active bleeding on probing');
  }

  if (furcation != 'None') {
    riskScore += 1;
    risks.add('Furcation involvement: $furcation');
  }

  if (mobility != 'Grade 0') {
    riskScore += 1;
    risks.add('Tooth mobility: $mobility');
  }

  String severity;
  String healingRate;
  int weeks;
  int sessions;
  int score;

  if (riskScore >= 5) {
    severity = 'Severe';
    healingRate = 'Slow';
    weeks = 8;
    sessions = 8;
    score = 55;
  } else if (riskScore >= 2) {
    severity = 'Moderate';
    healingRate = 'Moderate';
    weeks = 5;
    sessions = 5;
    score = 72;
  } else {
    severity = 'Mild';
    healingRate = 'Fast';
    weeks = 3;
    sessions = 3;
    score = 90;
  }

  if (risks.isEmpty) {
    risks.add('No significant risk factors identified.');
  }

  return HealingAnalysis(
    severity: severity,
    healingRate: healingRate,
    estimatedWeeks: weeks,
    sessions: sessions,
    healingScore: score,
    riskFactors: risks,
  );
}