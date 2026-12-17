class LaserParameters {
  final double wavelengthNm;
  final double powerWatts;
  final String beamType; // "Continuous" or "Pulsed"
  final double spotSizeMicrons;

  const LaserParameters({
    required this.wavelengthNm,
    required this.powerWatts,
    required this.beamType,
    required this.spotSizeMicrons,
  });
}

double _severityFactor(String severity) {
  switch (severity) {
    case 'Severe':
      return 1.15;
    case 'Moderate':
    default:
      return 1.0;
  }
}

LaserParameters predictLaserParameters({
  required String procedure,
  required String laser,
  required String severity,
}) {
  final wavelength = switch (laser) {
    'Diode' => 980.0,
    'Er:YAG' => 2940.0,
    'CO2' => 10600.0,
    'Nd:YAG' => 1064.0,
    _ => 980.0,
  };

  final isErYag = laser == 'Er:YAG';
  final isDiode = laser == 'Diode';

  double basePower;
  String beamType;
  double spotSize;

  switch (procedure) {
    case 'Gingivectomy':
      basePower = isErYag ? 2.5 : 1.5;
      beamType = 'Pulsed';
      spotSize = 300;
      break;
    case 'Pocket Debridement':
      basePower = isDiode ? 1.0 : 1.8;
      beamType = 'Pulsed';
      spotSize = 400;
      break;
    case 'Frenectomy':
      basePower = 1.2;
      beamType = 'Continuous';
      spotSize = 300;
      break;
    case 'Implant Exposure':
      basePower = isErYag ? 2.0 : 1.4;
      beamType = 'Pulsed';
      spotSize = 400;
      break;
    case 'Biopsy':
      basePower = 1.0;
      beamType = 'Continuous';
      spotSize = 250;
      break;
    case 'Crown Lengthening':
      basePower = isErYag ? 2.2 : 1.6;
      beamType = 'Pulsed';
      spotSize = 350;
      break;
    case 'Flap Surgery':
      basePower = isErYag ? 2.8 : 2.0;
      beamType = 'Pulsed';
      spotSize = 400;
      break;
    default:
      basePower = 1.5;
      beamType = 'Pulsed';
      spotSize = 300;
      break;
  }

  final adjustedPower = basePower * _severityFactor(severity);

  return LaserParameters(
    wavelengthNm: wavelength,
    powerWatts: double.parse(adjustedPower.toStringAsFixed(2)),
    beamType: beamType,
    spotSizeMicrons: spotSize,
  );
}