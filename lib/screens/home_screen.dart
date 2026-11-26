import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/sensors_service.dart';
import '../services/auth_storage.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SensorsService _sensorsService = SensorsService();
  final MapController _mapController = MapController();
  StreamSubscription<Position>? _gpsSub;
  Timer? _workoutTimer;

  String _username = "Bella";
  bool _isRunning = false;
  int _elapsedSeconds = 0;
  int _steps = 0;
  double _accelForce = 0.0;
  String _intensity = "Calma / Reposo";
  String _gyroCoords = "0°, 0°";
  String _posture = "Postura Alineada";
  double _distanceMeters = 0.0;

  final List<LatLng> _route = [];
  LatLng _center = const LatLng(20.2244, -99.0897);

  @override
  void initState() {
    super.initState();
    _loadUser();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initLocation();
    });
  }

  void _loadUser() async {
    try {
      final name = await AuthStorage.getUsername();
      if (mounted) setState(() => _username = name);
    } catch (_) {}
  }

  String _formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return "${hours.toString().padLeft(2, '0')}:$mm:$ss";
    }
    return "$mm:$ss";
  }

  Future<void> _initLocation() async {
    try {
      final locStatus = await Permission.location.request();
      await Permission.activityRecognition.request();

      if (!locStatus.isGranted) return;

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Por favor enciende la ubicación (GPS) de tu teléfono"),
              backgroundColor: Color(0xFFA8385B),
            ),
          );
        }
        return;
      }

      Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );

      if (mounted) {
        setState(() {
          _center = LatLng(pos.latitude, pos.longitude);
        });
        _mapController.move(_center, 17.5);
      }
    } catch (_) {
      // Mantiene coordenadas por defecto sin cerrar la app si el GPS tarda
    }
  }

  void _toggleSession() async {
    if (_isRunning) {
      _sensorsService.dispose();
      _gpsSub?.cancel();
      _workoutTimer?.cancel();

      final distText = _distanceMeters >= 1000
          ? "${(_distanceMeters / 1000).toStringAsFixed(2)} km"
          : "${_distanceMeters.toStringAsFixed(0)} m";
      final timeText = _formatDuration(_elapsedSeconds);
      final summary = "${DateTime.now().toString().substring(0, 16)}  •  $timeText  •  $_steps pasos  •  $distText";

      await AuthStorage.saveWorkout(summary);
      setState(() => _isRunning = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("¡Rutina guardada en tu diario! ✨"),
            backgroundColor: Color(0xFF4F8A5B),
          ),
        );
      }
    } else {
      final locStatus = await Permission.location.request();
      await Permission.activityRecognition.request();

      setState(() {
        _isRunning = true;
        _elapsedSeconds = 0;
        _steps = 0;
        _distanceMeters = 0.0;
        _route.clear();
        _route.add(_center);
      });

      _workoutTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() => _elapsedSeconds++);
        }
      });

      _sensorsService.startSensors(
        onSteps: (s) {
          if (mounted) setState(() => _steps = s);
        },
        onAccel: (f, i) {
          if (mounted) {
            setState(() {
              _accelForce = f;
              _intensity = i;
            });
          }
        },
        onGyro: (c, p) {
          if (mounted) {
            setState(() {
              _gyroCoords = c;
              _posture = p;
            });
          }
        },
        onError: (err) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
          }
        },
      );

      if (locStatus.isGranted) {
        _gpsSub = Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 1,
          ),
        ).listen(
              (pos) {
            final pt = LatLng(pos.latitude, pos.longitude);
            if (mounted) {
              setState(() {
                if (_route.isNotEmpty) {
                  double moved = Geolocator.distanceBetween(
                    _route.last.latitude,
                    _route.last.longitude,
                    pt.latitude,
                    pt.longitude,
                  );
                  if (moved >= 0.8) {
                    _distanceMeters += moved;
                    _route.add(pt);
                  }
                } else {
                  _route.add(pt);
                }
                _center = pt;
              });
              _mapController.move(pt, 18.0);
            }
          },
          onError: (_) {},
        );
      }
    }
  }

  void _showHistoryModal() async {
    final items = await AuthStorage.getWorkouts();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFF7ECEF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(color: const Color(0xFFA8385B), borderRadius: BorderRadius.circular(10)),
            ),
            const Text(
              "DIARIO DE ACTIVIDAD",
              style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF6B1D38), fontSize: 16, letterSpacing: 1.2),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text("Aún no tienes sesiones guardadas ✨", style: TextStyle(color: Color(0xFF854D5E))))
                  : ListView.builder(
                itemCount: items.length,
                itemBuilder: (_, i) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFDFB6C2)),
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFEFD6DE),
                      child: Icon(Icons.directions_walk_rounded, color: Color(0xFFA8385B), size: 20),
                    ),
                    title: Text(items[i], style: const TextStyle(fontSize: 13, color: Color(0xFF4A1527), fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _sensorsService.dispose();
    _gpsSub?.cancel();
    _workoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String distanceFormatted = _distanceMeters >= 1000
        ? "${(_distanceMeters / 1000).toStringAsFixed(2)} km"
        : "${_distanceMeters.toStringAsFixed(1)} m";

    return Scaffold(
      appBar: AppBar(
        title: Text("HOLA, ${_username.toUpperCase()} ✨"),
        actions: [
          IconButton(icon: const Icon(Icons.my_location_rounded, color: Color(0xFF6B1D38)), onPressed: _initLocation),
          IconButton(icon: const Icon(Icons.auto_stories_rounded, color: Color(0xFFA8385B)), onPressed: _showHistoryModal),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF854D5E)),
            onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 4,
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFA8385B), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFA8385B).withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(initialCenter: _center, initialZoom: 17),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.fitnes',
                  ),
                  PolylineLayer(
                    polylines: [Polyline(points: _route, color: const Color(0xFFA8385B), strokeWidth: 5.5)],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _center,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            boxShadow: [BoxShadow(color: const Color(0xFFA8385B).withValues(alpha: 0.55), blurRadius: 8)],
                          ),
                          child: const Icon(Icons.navigation_rounded, color: Color(0xFFA8385B), size: 26),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _isRunning
                    ? [const Color(0xFFEFD6DE), const Color(0xFFE2B4C3)]
                    : [Colors.white, Colors.white],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isRunning ? const Color(0xFFA8385B) : const Color(0xFFDFB6C2),
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFA8385B).withValues(alpha: 0.10),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.timer_outlined, color: Color(0xFFA8385B), size: 22),
                    SizedBox(width: 8),
                    Text(
                      "TIEMPO DE RUTINA",
                      style: TextStyle(fontSize: 12, color: Color(0xFF6B1D38), fontWeight: FontWeight.w800, letterSpacing: 0.8),
                    ),
                  ],
                ),
                Text(
                  _formatDuration(_elapsedSeconds),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF4A1527),
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 5,
            child: GridView.count(
              crossAxisCount: 2,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.42,
              children: [
                _metricCard("PASOS", "$_steps", Icons.directions_walk_rounded, const Color(0xFFEFD6DE)),
                _metricCard("DISTANCIA", distanceFormatted, Icons.route_rounded, const Color(0xFFE9DFF2)),
                _metricCard("MOVIMIENTO", "${_accelForce.toStringAsFixed(1)} m/s²\n$_intensity", Icons.bolt_rounded, const Color(0xFFF6E2E8)),
                _metricCard("POSTURA", "$_posture\n$_gyroCoords", Icons.accessibility_new_rounded, const Color(0xFFE2EFE7)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isRunning ? const Color(0xFF6B1D38) : const Color(0xFFA8385B),
                  elevation: 4,
                  shadowColor: const Color(0xFFA8385B).withValues(alpha: 0.45),
                ),
                onPressed: _toggleSession,
                icon: Icon(_isRunning ? Icons.stop_rounded : Icons.play_arrow_rounded, size: 24),
                label: Text(_isRunning ? "FINALIZAR Y GUARDAR" : "COMENZAR RUTINA"),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricCard(String title, String value, IconData icon, Color badgeBg) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFDFB6C2), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFA8385B).withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 11, color: Color(0xFF854D5E), fontWeight: FontWeight.w700, letterSpacing: 0.8),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: badgeBg, shape: BoxShape.circle),
                child: Icon(icon, color: const Color(0xFFA8385B), size: 18),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF4A1527), height: 1.25),
          ),
        ],
      ),
    );
  }
}