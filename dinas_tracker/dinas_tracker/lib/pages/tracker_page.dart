import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../models/trip.dart';
import '../services/location_service.dart';
import '../services/trip_storage.dart';

class TrackerPage extends StatefulWidget {
  const TrackerPage({super.key});

  @override
  State<TrackerPage> createState() => _TrackerPageState();
}

class _TrackerPageState extends State<TrackerPage> {
  final _mapController = MapController();
  final _titleController = TextEditingController();

  bool _tracking = false;
  bool _loading = false;
  String? _status;

  DateTime? _startTime;
  double _distanceMeters = 0;
  final List<TripPoint> _points = [];
  StreamSubscription<Position>? _sub;
  LatLng _center = const LatLng(-6.200000, 106.816666); // default Jakarta

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _initLocation() async {
    final ok = await LocationService.ensurePermission();
    if (!ok) {
      if (mounted) {
        setState(() => _status = 'Izin lokasi atau GPS belum aktif.');
      }
      return;
    }
    try {
      final pos = await LocationService.currentPosition();
      if (!mounted) return;
      setState(() {
        _center = LatLng(pos.latitude, pos.longitude);
        _status = null;
      });
      _mapController.move(_center, 16);
    } catch (_) {
      if (mounted) setState(() => _status = 'Gagal mendapatkan lokasi awal.');
    }
  }

  Future<void> _startTracking() async {
    final ok = await LocationService.ensurePermission();
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aktifkan GPS dan izinkan lokasi.')),
        );
      }
      return;
    }

    setState(() {
      _loading = true;
      _status = 'Mencari sinyal GPS...';
    });

    try {
      final pos = await LocationService.currentPosition();
      final first = TripPoint(
        lat: pos.latitude,
        lng: pos.longitude,
        timestamp: DateTime.now(),
      );

      setState(() {
        _tracking = true;
        _loading = false;
        _startTime = DateTime.now();
        _distanceMeters = 0;
        _points
          ..clear()
          ..add(first);
        _center = LatLng(pos.latitude, pos.longitude);
        _status = 'Melacak perjalanan...';
      });
      _mapController.move(_center, 17);

      _sub = LocationService.positionStream().listen((p) {
        final next = TripPoint(
          lat: p.latitude,
          lng: p.longitude,
          timestamp: DateTime.now(),
        );
        if (_points.isNotEmpty) {
          final last = _points.last;
          final d = LocationService.distanceBetween(
            last.lat,
            last.lng,
            next.lat,
            next.lng,
          );
          _distanceMeters += d;
        }
        if (mounted) {
          setState(() {
            _points.add(next);
            _center = LatLng(p.latitude, p.longitude);
          });
          _mapController.move(_center, _mapController.camera.zoom);
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _status = 'Gagal memulai pelacakan: $e';
        });
      }
    }
  }

  Future<void> _stopAndSave() async {
    await _sub?.cancel();
    _sub = null;

    if (_points.isEmpty) {
      setState(() {
        _tracking = false;
        _status = null;
      });
      return;
    }

    final title = await _askTitle();
    if (title == null) {
      // tetap anggap berhenti tapi tidak disimpan
      setState(() {
        _tracking = false;
        _points.clear();
        _distanceMeters = 0;
        _startTime = null;
        _status = 'Perjalanan dibatalkan.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _status = 'Mengambil alamat & menyimpan...';
    });

    final startP = _points.first;
    final endP = _points.last;
    final startAddr =
        await LocationService.addressFromCoords(startP.lat, startP.lng);
    final endAddr =
        await LocationService.addressFromCoords(endP.lat, endP.lng);

    final trip = Trip(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      startTime: _startTime ?? DateTime.now(),
      endTime: DateTime.now(),
      distanceMeters: _distanceMeters,
      startAddress: startAddr,
      endAddress: endAddr,
      points: List.from(_points),
    );

    await TripStorage.instance.save(trip);

    if (!mounted) return;
    setState(() {
      _tracking = false;
      _loading = false;
      _points.clear();
      _distanceMeters = 0;
      _startTime = null;
      _status = 'Perjalanan tersimpan!';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Perjalanan "${trip.title}" berhasil disimpan.')),
    );
  }

  Future<String?> _askTitle() async {
    _titleController.text =
        'Dinas ${DateTime.now().day}/${DateTime.now().month}';
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Simpan Perjalanan'),
        content: TextField(
          controller: _titleController,
          decoration: const InputDecoration(
            labelText: 'Nama perjalanan',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Buang'),
          ),
          FilledButton(
            onPressed: () {
              final text = _titleController.text.trim();
              Navigator.pop(ctx, text.isEmpty ? 'Perjalanan Dinas' : text);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final polylinePoints =
        _points.map((p) => LatLng(p.lat, p.lng)).toList();

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _center,
            initialZoom: 15,
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.dinas_tracker',
            ),
            if (polylinePoints.length >= 2)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: polylinePoints,
                    strokeWidth: 4,
                    color: Colors.indigo,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                if (_points.isNotEmpty)
                  Marker(
                    point: LatLng(_points.first.lat, _points.first.lng),
                    width: 40,
                    height: 40,
                    child: const Icon(
                      Icons.play_circle_fill,
                      color: Colors.green,
                      size: 32,
                    ),
                  ),
                Marker(
                  point: _center,
                  width: 40,
                  height: 40,
                  child: const Icon(
                    Icons.my_location,
                    color: Colors.red,
                    size: 30,
                  ),
                ),
              ],
            ),
          ],
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jarak: ${(_distanceMeters / 1000).toStringAsFixed(2)} km',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      if (_status != null)
                        Text(
                          _status!,
                          style: const TextStyle(fontSize: 12),
                        ),
                    ],
                  ),
                  Text('Titik: ${_points.length}'),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 20,
          left: 20,
          right: 20,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: _tracking ? Colors.red : Colors.indigo,
            ),
            onPressed: _loading
                ? null
                : (_tracking ? _stopAndSave : _startTracking),
            icon: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(_tracking ? Icons.stop : Icons.play_arrow),
            label: Text(
              _tracking ? 'Stop & Simpan' : 'Mulai Lacak Dinas',
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
      ],
    );
  }
}