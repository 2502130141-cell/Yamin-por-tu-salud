import 'dart:async';
import 'dart:math';
import 'package:pedometer/pedometer.dart';
import 'package:sensors_plus/sensors_plus.dart';

class SensorsService {
  StreamSubscription<StepCount>? _stepSub;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  StreamSubscription<GyroscopeEvent>? _gyroSub;
  Timer? _gyroCheckTimer;

  int _baseSteps = -1;
  bool _hardwareGyroWorking = false;
  int _sessionSteps = 0;
  DateTime _lastStepTime = DateTime.fromMillisecondsSinceEpoch(0);

  void startSensors({
    required Function(int steps) onSteps,
    required Function(double force, String intensity) onAccel,
    required Function(String coords, String posture) onGyro,
    required Function(String error) onError,
  }) {
    // Limpia suscripciones previas antes de iniciar
    dispose();

    _baseSteps = -1;
    _hardwareGyroWorking = false;
    _sessionSteps = 0;
    _lastStepTime = DateTime.fromMillisecondsSinceEpoch(0);

    // 1. Podómetro nativo (sincroniza si reporta aumentos reales en lote)
    _stepSub = Pedometer.stepCountStream.listen(
          (event) {
        if (_baseSteps == -1) {
          _baseSteps = event.steps;
          return;
        }
        final int hwDelta = event.steps - _baseSteps;
        if (hwDelta > _sessionSteps) {
          _sessionSteps = hwDelta;
          onSteps(_sessionSteps);
        }
      },
      onError: (_) {},
    );

    // 2. Giroscopio nativo
    _gyroSub = gyroscopeEventStream().listen(
          (event) {
        _hardwareGyroWorking = true;
        String posture = (event.x.abs() > 1.2 || event.y.abs() > 1.2)
            ? "Giro / Inclinación"
            : "Postura Alineada";
        onGyro(
          "X:${event.x.toStringAsFixed(1)} Y:${event.y.toStringAsFixed(1)} Z:${event.z.toStringAsFixed(1)}",
          posture,
        );
      },
      onError: (_) {
        _hardwareGyroWorking = false;
      },
    );

    _gyroCheckTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!_hardwareGyroWorking) {
        onGyro("0°, 0°", "Postura Alineada");
      }
    });

    // 3. Acelerómetro (conteo de pasos en tiempo real + intensidad + respaldo de postura)
    _accelSub = accelerometerEventStream().listen(
          (event) {
        double mag = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
        double net = (mag - 9.8).abs();

        String state = net < 1.2
            ? "Calma / Reposo"
            : (net < 4.5 ? "Caminata Suave" : "Cardio Intenso");
        onAccel(net, state);

        // Detecta cada paso en tiempo real (umbral calibrado para caminata normal)
        if (net > 1.45) {
          final now = DateTime.now();
          if (now.difference(_lastStepTime).inMilliseconds >= 320) {
            _lastStepTime = now;
            _sessionSteps++;
            onSteps(_sessionSteps);
          }
        }

        if (!_hardwareGyroWorking && mag > 0) {
          double pitch = asin((event.y / mag).clamp(-1.0, 1.0)) * (180 / pi);
          double roll = asin((event.x / mag).clamp(-1.0, 1.0)) * (180 / pi);
          String posture = (roll.abs() > 28 || pitch < 15)
              ? "Inclinado"
              : "Postura Alineada";
          onGyro(
            "Inc: ${pitch.toStringAsFixed(0)}° | Lat: ${roll.toStringAsFixed(0)}°",
            posture,
          );
        }
      },
      onError: (_) => onError("Acelerómetro no disponible"),
    );
  }

  void dispose() {
    _stepSub?.cancel();
    _accelSub?.cancel();
    _gyroSub?.cancel();
    _gyroCheckTimer?.cancel();
    _stepSub = null;
    _accelSub = null;
    _gyroSub = null;
    _baseSteps = -1;
  }
}