import 'package:hive_flutter/hive_flutter.dart';
import '../models/trip.dart';

class TripStorage {
  TripStorage._();
  static final instance = TripStorage._();

  static const _boxName = 'trips_box';
  late Box _box;

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox(_boxName);
  }

  List<Trip> getAll() {
    final trips = _box.values
        .map((m) => Trip.fromMap(Map<dynamic, dynamic>.from(m)))
        .toList();
    trips.sort((a, b) => b.startTime.compareTo(a.startTime));
    return trips;
  }

  Future<void> save(Trip trip) async {
    await _box.put(trip.id, trip.toMap());
  }

  Future<void> delete(String id) async {
    await _box.delete(id);
  }
}