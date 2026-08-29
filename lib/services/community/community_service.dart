import 'dart:async';
import 'dart:math';

/// Cache status for offline data
enum CacheStatus {
  live,
  cached_recently,
  cached_offline,
}

/// Emergency helpline contact
class EmergencyHelpline {
  final String id;
  final String name;
  final String phoneNumber;
  final String category;
  final String? description;
  final bool isAvailable24_7;
  final String? state;

  EmergencyHelpline({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.category,
    this.description,
    this.isAvailable24_7 = true,
    this.state,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone_number': phoneNumber,
        'category': category,
        'description': description,
        'is_available_24_7': isAvailable24_7,
        'state': state,
      };

  factory EmergencyHelpline.fromJson(Map<String, dynamic> json) => EmergencyHelpline(
        id: json['id'] as String,
        name: json['name'] as String,
        phoneNumber: json['phone_number'] as String,
        category: json['category'] as String,
        description: json['description'] as String?,
        isAvailable24_7: json['is_available_24_7'] as bool? ?? true,
        state: json['state'] as String?,
      );
}

/// Disaster shelter location
class ShelterLocation {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final String address;
  final int capacity;
  final int currentOccupancy;
  final bool hasFood;
  final bool hasWater;
  final bool hasMedical;
  final String shelterType;
  final CacheStatus cacheStatus;
  final DateTime? lastUpdated;

  ShelterLocation({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.capacity,
    required this.currentOccupancy,
    this.hasFood = true,
    this.hasWater = true,
    this.hasMedical = false,
    this.shelterType = 'General',
    this.cacheStatus = CacheStatus.live,
    this.lastUpdated,
  });

  int get availableSpots => capacity - currentOccupancy;
  double get occupancyRate => currentOccupancy / capacity;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'capacity': capacity,
        'current_occupancy': currentOccupancy,
        'has_food': hasFood,
        'has_water': hasWater,
        'has_medical': hasMedical,
        'shelter_type': shelterType,
        'cache_status': cacheStatus.name,
        'last_updated': lastUpdated?.toIso8601String(),
      };

  factory ShelterLocation.fromJson(Map<String, dynamic> json) => ShelterLocation(
        id: json['id'] as String,
        name: json['name'] as String,
        latitude: json['latitude'] as double,
        longitude: json['longitude'] as double,
        address: json['address'] as String,
        capacity: json['capacity'] as int,
        currentOccupancy: json['current_occupancy'] as int,
        hasFood: json['has_food'] as bool? ?? true,
        hasWater: json['has_water'] as bool? ?? true,
        hasMedical: json['has_medical'] as bool? ?? false,
        shelterType: json['shelter_type'] as String? ?? 'General',
        cacheStatus: CacheStatus.values.firstWhere(
          (e) => e.name == json['cache_status'],
          orElse: () => CacheStatus.cached_offline,
        ),
        lastUpdated: json['last_updated'] != null
            ? DateTime.parse(json['last_updated'] as String)
            : null,
      );
}

/// Disaster safety guide
class DisasterGuide {
  final String id;
  final String title;
  final String disasterType;
  final String content;
  final List<String> keyPoints;
  final String language;
  final int estimatedReadTimeMinutes;
  final CacheStatus cacheStatus;
  final DateTime? lastUpdated;

  DisasterGuide({
    required this.id,
    required this.title,
    required this.disasterType,
    required this.content,
    required this.keyPoints,
    this.language = 'en',
    this.estimatedReadTimeMinutes = 5,
    this.cacheStatus = CacheStatus.live,
    this.lastUpdated,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'disaster_type': disasterType,
        'content': content,
        'key_points': keyPoints,
        'language': language,
        'estimated_read_time_minutes': estimatedReadTimeMinutes,
        'cache_status': cacheStatus.name,
        'last_updated': lastUpdated?.toIso8601String(),
      };

  factory DisasterGuide.fromJson(Map<String, dynamic> json) => DisasterGuide(
        id: json['id'] as String,
        title: json['title'] as String,
        disasterType: json['disaster_type'] as String,
        content: json['content'] as String,
        keyPoints: (json['key_points'] as List).cast<String>(),
        language: json['language'] as String? ?? 'en',
        estimatedReadTimeMinutes: json['estimated_read_time_minutes'] as int? ?? 5,
        cacheStatus: CacheStatus.values.firstWhere(
          (e) => e.name == json['cache_status'],
          orElse: () => CacheStatus.cached_offline,
        ),
        lastUpdated: json['last_updated'] != null
            ? DateTime.parse(json['last_updated'] as String)
            : null,
      );
}

/// Phone call service abstraction
abstract class PhoneCallService {
  Future<bool> makeCall(String phoneNumber);
}

/// Community service for disaster resources
class CommunityService {
  final PhoneCallService _phoneCallService;
  final StreamController<List<EmergencyHelpline>> _helplinesController =
      StreamController<List<EmergencyHelpline>>.broadcast();
  final StreamController<List<ShelterLocation>> _sheltersController =
      StreamController<List<ShelterLocation>>.broadcast();
  final StreamController<List<DisasterGuide>> _guidesController =
      StreamController<List<DisasterGuide>>.broadcast();

  final List<EmergencyHelpline> _helplines = [];
  final List<ShelterLocation> _shelters = [];
  final List<DisasterGuide> _guides = [];

  CommunityService({
    required PhoneCallService phoneCallService,
  }) : _phoneCallService = phoneCallService {
    _initializeDefaultData();
  }

  /// Stream of emergency helplines
  Stream<List<EmergencyHelpline>> get helplinesStream => _helplinesController.stream;

  /// Stream of shelter locations
  Stream<List<ShelterLocation>> get sheltersStream => _sheltersController.stream;

  /// Stream of disaster guides
  Stream<List<DisasterGuide>> get guidesStream => _guidesController.stream;

  /// Current helplines
  List<EmergencyHelpline> get helplines => List.unmodifiable(_helplines);

  /// Current shelters
  List<ShelterLocation> get shelters => List.unmodifiable(_shelters);

  /// Current guides
  List<DisasterGuide> get guides => List.unmodifiable(_guides);

  /// Initialize default offline data
  void _initializeDefaultData() {
    // Default emergency helplines
    _helplines.addAll([
      EmergencyHelpline(
        id: 'ndrf',
        name: 'National Disaster Response Force',
        phoneNumber: '112',
        category: 'National Emergency',
        description: '24/7 national emergency response for disasters',
        isAvailable24_7: true,
      ),
      EmergencyHelpline(
        id: 'police',
        name: 'Police Emergency',
        phoneNumber: '100',
        category: 'Law Enforcement',
        description: 'Police emergency services',
        isAvailable24_7: true,
      ),
      EmergencyHelpline(
        id: 'fire',
        name: 'Fire Emergency',
        phoneNumber: '101',
        category: 'Fire Rescue',
        description: 'Fire and rescue services',
        isAvailable24_7: true,
      ),
      EmergencyHelpline(
        id: 'ambulance',
        name: 'Ambulance',
        phoneNumber: '102',
        category: 'Medical Emergency',
        description: 'Emergency medical services',
        isAvailable24_7: true,
      ),
      EmergencyHelpline(
        id: 'women-helpline',
        name: 'Women Helpline',
        phoneNumber: '1091',
        category: 'Women Safety',
        description: '24/7 women safety helpline',
        isAvailable24_7: true,
      ),
      EmergencyHelpline(
        id: 'child-helpline',
        name: 'Child Helpline',
        phoneNumber: '1098',
        category: 'Child Protection',
        description: '24/7 child protection helpline',
        isAvailable24_7: true,
      ),
    ]);

    // Default shelter locations (sample data)
    _shelters.addAll([
      ShelterLocation(
        id: 'shelter-1',
        name: 'Community Center Shelter',
        latitude: 28.6139,
        longitude: 77.2090,
        address: 'Connaught Place, New Delhi',
        capacity: 500,
        currentOccupancy: 120,
        hasFood: true,
        hasWater: true,
        hasMedical: true,
        shelterType: 'Community Center',
        cacheStatus: CacheStatus.cached_offline,
      ),
      ShelterLocation(
        id: 'shelter-2',
        name: 'School Emergency Shelter',
        latitude: 28.6315,
        longitude: 77.2167,
        address: 'Civil Lines, New Delhi',
        capacity: 300,
        currentOccupancy: 45,
        hasFood: true,
        hasWater: true,
        hasMedical: false,
        shelterType: 'School',
        cacheStatus: CacheStatus.cached_offline,
      ),
    ]);

    // Default disaster guides
    _guides.addAll([
      DisasterGuide(
        id: 'cyclone-guide',
        title: 'Cyclone Safety Guide',
        disasterType: 'Cyclone',
        content: '''# Cyclone Safety Guide

## Before a Cyclone
- Stay informed through weather updates
- Secure your home and belongings
- Prepare an emergency kit with essentials
- Know your evacuation route

## During a Cyclone
- Stay indoors and away from windows
- If outside, seek shelter immediately
- Avoid flooded areas and downed power lines
- Follow official evacuation orders

## After a Cyclone
- Wait for official all-clear before returning
- Check for damage and hazards
- Use safe water sources
- Help neighbors if possible''',
        keyPoints: [
          'Stay informed through weather updates',
          'Secure your home before cyclone',
          'Stay indoors during the cyclone',
          'Avoid flooded areas',
          'Wait for official all-clear',
        ],
        language: 'en',
        estimatedReadTimeMinutes: 3,
        cacheStatus: CacheStatus.cached_offline,
      ),
      DisasterGuide(
        id: 'heatwave-guide',
        title: 'Heatwave Safety Guide',
        disasterType: 'Heatwave',
        content: '''# Heatwave Safety Guide

## Prevention
- Stay hydrated, drink plenty of water
- Avoid direct sunlight during peak hours (10 AM - 4 PM)
- Wear light, loose-fitting clothing
- Use fans or air conditioning if available

## During Heatwave
- Recognize heat exhaustion symptoms
- Move to cooler locations if possible
- Avoid strenuous activities
- Check on elderly neighbors

## Emergency Response
- Call emergency services if someone collapses
- Cool the person with water and fanning
- Seek medical attention for severe symptoms''',
        keyPoints: [
          'Stay hydrated at all times',
          'Avoid sunlight during peak hours',
          'Recognize heat exhaustion symptoms',
          'Check on vulnerable neighbors',
          'Seek medical help for severe cases',
        ],
        language: 'en',
        estimatedReadTimeMinutes: 2,
        cacheStatus: CacheStatus.cached_offline,
      ),
      DisasterGuide(
        id: 'earthquake-guide',
        title: 'Earthquake Safety Guide',
        disasterType: 'Earthquake',
        content: '''# Earthquake Safety Guide

## During an Earthquake
- DROP to the ground
- Take COVER under sturdy furniture or against walls
- HOLD ON until shaking stops
- Stay away from windows and heavy objects
- If outdoors, move to open area away from buildings

## After an Earthquake
- Check for injuries and provide first aid
- Be prepared for aftershocks
- Check building for damage
- Use stairs, not elevators
- Follow official instructions

## Emergency Preparation
- Keep emergency kit accessible
- Know emergency exits
- Practice DROP, COVER, HOLD ON''',
        keyPoints: [
          'DROP, COVER, HOLD ON during shaking',
          'Stay away from windows and heavy objects',
          'Be prepared for aftershocks',
          'Use stairs instead of elevators',
          'Keep emergency kit accessible',
        ],
        language: 'en',
        estimatedReadTimeMinutes: 2,
        cacheStatus: CacheStatus.cached_offline,
      ),
      DisasterGuide(
        id: 'flood-guide',
        title: 'Flood Safety Guide',
        disasterType: 'Flood',
        content: '''# Flood Safety Guide

## Before Flood
- Know your flood risk zone
- Prepare emergency kit and important documents
- Know evacuation routes
- Monitor weather forecasts

## During Flood
- Move to higher ground immediately
- Never walk or drive through flood waters
- Avoid contact with flood water (contamination risk)
- Follow evacuation orders promptly

## After Flood
- Wait for official all-clear before returning
- Check for structural damage
- Use safe water for drinking and cooking
- Clean and disinfect everything that got wet''',
        keyPoints: [
          'Move to higher ground immediately',
          'Never walk or drive through flood waters',
          'Avoid contact with flood water',
          'Follow evacuation orders',
          'Use safe water after flood',
        ],
        language: 'en',
        estimatedReadTimeMinutes: 3,
        cacheStatus: CacheStatus.cached_offline,
      ),
      DisasterGuide(
        id: 'chemical-spill-guide',
        title: 'Chemical Spill Safety Guide',
        disasterType: 'Chemical Spill',
        content: '''# Chemical Spill Safety Guide

## Immediate Action
- Move away from the spill area immediately
- Move upwind if possible
- Do not touch or inhale any substances
- Alert authorities and others nearby

## If Exposed
- Remove contaminated clothing
- Rinse skin with plenty of water
- Seek fresh air immediately
- Call emergency services
- Follow medical advice

## Prevention
- Know chemical storage locations
- Keep safety equipment accessible
- Follow proper handling procedures
- Report suspicious activities''',
        keyPoints: [
          'Move away from spill area immediately',
          'Move upwind if possible',
          'Do not touch or inhale substances',
          'Remove contaminated clothing if exposed',
          'Call emergency services',
        ],
        language: 'en',
        estimatedReadTimeMinutes: 2,
        cacheStatus: CacheStatus.cached_offline,
      ),
    ]);

    _notifyUpdates();
  }

  /// Make phone call to helpline
  Future<bool> callHelpline(String helplineId) async {
    final helpline = _helplines.firstWhere(
      (h) => h.id == helplineId,
      orElse: () => throw Exception('Helpline not found'),
    );

    return await _phoneCallService.makeCall(helpline.phoneNumber);
  }

  /// Get helplines by category
  List<EmergencyHelpline> getHelplinesByCategory(String category) {
    return _helplines.where((h) => h.category == category).toList();
  }

  /// Get shelters by type
  List<ShelterLocation> getSheltersByType(String shelterType) {
    return _shelters.where((s) => s.shelterType == shelterType).toList();
  }

  /// Get shelters with availability
  List<ShelterLocation> getAvailableShelters() {
    return _shelters.where((s) => s.availableSpots > 0).toList();
  }

  /// Get guides by disaster type
  List<DisasterGuide> getGuidesByDisasterType(String disasterType) {
    return _guides.where((g) => g.disasterType == disasterType).toList();
  }

  /// Search shelters by proximity
  List<ShelterLocation> findNearbyShelters(double latitude, double longitude, double radiusKm) {
    return _shelters.where((shelter) {
      final distance = _calculateDistance(
        latitude,
        longitude,
        shelter.latitude,
        shelter.longitude,
      );
      return distance <= radiusKm;
    }).toList();
  }

  /// Calculate distance between two coordinates in km
  double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const double earthRadius = 6371; // km
    
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    
    final a = (sin(dLat / 2) * sin(dLat / 2)) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            (sin(dLng / 2) * sin(dLng / 2));
    
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    
    return earthRadius * c;
  }

  double _toRadians(double degrees) {
    return degrees * (pi / 180);
  }

  /// Update shelter cache status
  void updateShelterCacheStatus(String shelterId, CacheStatus status) {
    final index = _shelters.indexWhere((s) => s.id == shelterId);
    if (index != -1) {
      _shelters[index] = ShelterLocation(
        id: _shelters[index].id,
        name: _shelters[index].name,
        latitude: _shelters[index].latitude,
        longitude: _shelters[index].longitude,
        address: _shelters[index].address,
        capacity: _shelters[index].capacity,
        currentOccupancy: _shelters[index].currentOccupancy,
        hasFood: _shelters[index].hasFood,
        hasWater: _shelters[index].hasWater,
        hasMedical: _shelters[index].hasMedical,
        shelterType: _shelters[index].shelterType,
        cacheStatus: status,
        lastUpdated: DateTime.now(),
      );
      _sheltersController.add(List.unmodifiable(_shelters));
    }
  }

  /// Update guide cache status
  void updateGuideCacheStatus(String guideId, CacheStatus status) {
    final index = _guides.indexWhere((g) => g.id == guideId);
    if (index != -1) {
      _guides[index] = DisasterGuide(
        id: _guides[index].id,
        title: _guides[index].title,
        disasterType: _guides[index].disasterType,
        content: _guides[index].content,
        keyPoints: _guides[index].keyPoints,
        language: _guides[index].language,
        estimatedReadTimeMinutes: _guides[index].estimatedReadTimeMinutes,
        cacheStatus: status,
        lastUpdated: DateTime.now(),
      );
      _guidesController.add(List.unmodifiable(_guides));
    }
  }

  /// Add custom helpline
  void addCustomHelpline(EmergencyHelpline helpline) {
    _helplines.add(helpline);
    _helplinesController.add(List.unmodifiable(_helplines));
  }

  /// Add custom shelter
  void addCustomShelter(ShelterLocation shelter) {
    _shelters.add(shelter);
    _sheltersController.add(List.unmodifiable(_shelters));
  }

  /// Add custom guide
  void addCustomGuide(DisasterGuide guide) {
    _guides.add(guide);
    _guidesController.add(List.unmodifiable(_guides));
  }

  /// Notify all stream listeners
  void _notifyUpdates() {
    _helplinesController.add(List.unmodifiable(_helplines));
    _sheltersController.add(List.unmodifiable(_shelters));
    _guidesController.add(List.unmodifiable(_guides));
  }

  /// Dispose resources
  void dispose() {
    _helplinesController.close();
    _sheltersController.close();
    _guidesController.close();
  }
}

/// Mock phone call service for testing
class MockPhoneCallService implements PhoneCallService {
  final List<String> calledNumbers = [];
  bool _shouldSucceed = true;

  MockPhoneCallService({bool shouldSucceed = true})
      : _shouldSucceed = shouldSucceed;

  @override
  Future<bool> makeCall(String phoneNumber) async {
    calledNumbers.add(phoneNumber);
    return _shouldSucceed;
  }

  /// Set call success behavior for testing
  void setCallSuccess(bool success) {
    _shouldSucceed = success;
  }

  /// Clear call history for testing
  void clear() {
    calledNumbers.clear();
  }
}
