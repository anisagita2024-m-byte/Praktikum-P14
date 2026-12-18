class TripPoint {
  final double lat;
  final double lng;
  final DateTime timestamp;

  const TripPoint({
    required this.lat,
    required this.lng,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
        'lat': lat,
        'lng': lng,
        'timestamp': timestamp.toIso8601String(),
      };

  factory TripPoint.fromMap(Map<dynamic, dynamic> map) => TripPoint(
        lat: (map['lat'] as num).toDouble(),
        lng: (map['lng'] as num).toDouble(),
        timestamp: DateTime.parse(map['timestamp'] as String),
      );
}

class Trip {
  final String id;
  final String title;
  final DateTime startTime;
  final DateTime? endTime;
  final double distanceMeters;
  final String? startAddress;
  final String? endAddress;
  final List<TripPoint> points;

  const Trip({
    required this.id,
    required this.title,
    required this.startTime,
    this.endTime,
    required this.distanceMeters,
    this.startAddress,
    this.endAddress,
    required this.points,
  });

  Duration? get duration => endTime?.difference(startTime);

  double get distanceKm => distanceMeters / 1000.0;

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime?.toIso8601String(),
        'distanceMeters': distanceMeters,
        'startAddress': startAddress,
        'endAddress': endAddress,
        'points': points.map((p) => p.toMap()).toList(),
      };

  factory Trip.fromMap(Map<dynamic, dynamic> map) => Trip(
        id: map['id'] as String,
        title: map['title'] as String,
        startTime: DateTime.parse(map['startTime'] as String),
        endTime: map['endTime'] == null
            ? null
            : DateTime.parse(map['endTime'] as String),
        distanceMeters: (map['distanceMeters'] as num).toDouble(),
        startAddress: map['startAddress'] as String?,
        endAddress: map['endAddress'] as String?,
        points: ((map['points'] as List?) ?? [])
            .map((p) => TripPoint.fromMap(p as Map<dynamic, dynamic>))
            .toList(),
      );
}