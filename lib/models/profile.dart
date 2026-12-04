import 'package:flutter/foundation.dart' show listEquals;

/// Represents a tracked person in Health Flare.
///
/// MVP: plain Dart class, held in memory via [ProfileListNotifier].
/// When the Isar data layer is added this will gain `@Collection()`,
/// `@Id()`, and generated code: the field names and types are chosen
/// to be Isar-compatible from the start so the migration is minimal.
///
/// Future intent (per requirements §2): profiles are designed to become
/// standalone accounts. The [id] field will map to the Isar document id
/// and later to a remote user id: keep it stable.
class Profile {
  Profile({
    required this.id,
    required this.name,
    this.dateOfBirth,
    this.avatarPath,
    this.weatherTrackingEnabled = false,
    this.colorSeed,
    this.cycleTrackingEnabled = false,
    this.bowelTrackingEnabled = false,
    this.temperatureUnit,
    this.heightUnit,
    this.disabledFeatureIds = const [],
  });

  /// Stable local identifier. In the in-memory MVP this is a simple
  /// incrementing int. Isar will manage this automatically later.
  final int id;

  /// Display name: always present.
  final String name;

  /// Optional date of birth. Used in reports.
  final DateTime? dateOfBirth;

  /// Filesystem path to the chosen avatar image, or null for the default
  /// generated avatar. Set by image_picker when that layer is wired up.
  final String? avatarPath;

  /// Whether weather context is captured at the time of each log entry.
  final bool weatherTrackingEnabled;

  /// Legacy field, no longer used for theming (see `ProfileIsar.colorSeed`
  /// for why). Kept only for backward compatibility with existing installs.
  final int? colorSeed;

  /// Whether menstrual cycle tracking is enabled for this profile.
  /// When true, cycle phase field appears in daily check-in and Quick Log
  /// may suggest a Cycle chip.
  final bool cycleTrackingEnabled;

  /// Whether bowel and bladder logging is enabled for this profile.
  /// Off by default so the Bowel chip is not an ambient exposure.
  final bool bowelTrackingEnabled;

  /// Unit temperatures are shown in for this profile: '°C', '°F', or null
  /// for "As logged". Display only: readings keep the unit they were saved in.
  final String? temperatureUnit;

  /// Unit heights are shown in for this profile: 'cm', 'in', or null for
  /// "As logged". Display only: readings keep the unit they were saved in.
  final String? heightUnit;

  /// Features in use (#137): ids from `navFeatures` turned off for this
  /// profile. Stores what's off, so a feature added later is on.
  final List<String> disabledFeatureIds;

  /// Returns true if this profile has a real photo rather than a generated one.
  bool get hasAvatar => avatarPath != null;

  /// Produces initials from the display name (up to two characters).
  /// Used as the avatar placeholder when no photo is set.
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length.clamp(1, 2))
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// Returns a human-readable age string if [dateOfBirth] is set.
  String? get ageLabel {
    final dob = dateOfBirth;
    if (dob == null) return null;
    final now = DateTime.now();
    int age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return '$age years old';
  }

  Profile copyWith({
    String? name,
    DateTime? dateOfBirth,
    String? avatarPath,
    bool? weatherTrackingEnabled,
    int? colorSeed,
    bool? cycleTrackingEnabled,
    bool? bowelTrackingEnabled,
    String? temperatureUnit,
    String? heightUnit,
    List<String>? disabledFeatureIds,
    bool clearTemperatureUnit = false,
    bool clearHeightUnit = false,
    bool clearDateOfBirth = false,
    bool clearAvatar = false,
  }) {
    return Profile(
      id: id,
      name: name ?? this.name,
      dateOfBirth: clearDateOfBirth ? null : (dateOfBirth ?? this.dateOfBirth),
      avatarPath: clearAvatar ? null : (avatarPath ?? this.avatarPath),
      weatherTrackingEnabled:
          weatherTrackingEnabled ?? this.weatherTrackingEnabled,
      colorSeed: colorSeed ?? this.colorSeed,
      cycleTrackingEnabled: cycleTrackingEnabled ?? this.cycleTrackingEnabled,
      bowelTrackingEnabled: bowelTrackingEnabled ?? this.bowelTrackingEnabled,
      temperatureUnit: clearTemperatureUnit
          ? null
          : (temperatureUnit ?? this.temperatureUnit),
      heightUnit: clearHeightUnit ? null : (heightUnit ?? this.heightUnit),
      disabledFeatureIds: disabledFeatureIds ?? this.disabledFeatureIds,
    );
  }

  @override
  String toString() => 'Profile(id: $id, name: $name)';

  /// Every field, so a changed setting is a change: Riverpod 3 drops an
  /// update that == the old value, and screens watching the active profile
  /// were never told about a new unit or switch (#160). hashCode stays on
  /// the id, which equal profiles always share.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Profile &&
          other.id == id &&
          other.name == name &&
          other.dateOfBirth == dateOfBirth &&
          other.avatarPath == avatarPath &&
          other.weatherTrackingEnabled == weatherTrackingEnabled &&
          other.colorSeed == colorSeed &&
          other.cycleTrackingEnabled == cycleTrackingEnabled &&
          other.bowelTrackingEnabled == bowelTrackingEnabled &&
          other.temperatureUnit == temperatureUnit &&
          other.heightUnit == heightUnit &&
          listEquals(other.disabledFeatureIds, disabledFeatureIds));

  @override
  int get hashCode => id.hashCode;
}

/// Simple counter for generating unique in-memory ids.
/// Replaced by Isar auto-increment when the DB layer is added.
class ProfileIdGenerator {
  ProfileIdGenerator._();
  static int _next = 1;
  static int next() => _next++;
}
