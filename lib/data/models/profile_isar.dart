import 'package:isar_community/isar.dart';

import 'package:health_flare/models/profile.dart';

part 'profile_isar.g.dart';

/// Isar-annotated storage representation of a [Profile].
///
/// Uses mutable fields as required by Isar. Converted to/from the immutable
/// [Profile] domain class at the provider boundary: UI code never
/// interacts with this class directly.
@collection
class ProfileIsar {
  /// Auto-increment id assigned by Isar on first [put()].
  /// After [put()], this field holds the assigned id.
  Id id = Isar.autoIncrement;

  late String name;

  DateTime? dateOfBirth;

  String? avatarPath;

  /// Whether the first-log prompt has been shown for this profile.
  /// Set to true the moment the prompt is displayed: never shown again after.
  bool firstLogShown = false;

  /// Whether the user opted in to weather tracking for this profile.
  bool weatherTrackingEnabled = false;

  /// Whether the weather opt-in prompt has been shown for this profile.
  bool weatherOptInShown = false;

  /// Legacy per-profile Material seed color. No longer read anywhere: the
  /// whole-app re-theming it used to drive (via `AppTheme.forSeed`, now
  /// removed) violated the brand's single-colour identity system. Kept only
  /// so existing installs' stored values don't need a migration; never
  /// write a new value here. Profile differentiation uses
  /// [AppColors.profileTagPalette] keyed off profile id instead.
  int? colorSeed;

  /// Whether menstrual cycle tracking is enabled for this profile.
  bool cycleTrackingEnabled = false;

  /// Whether bowel and bladder logging is enabled for this profile.
  /// Off by default so Quick Log does not surface a Bowel chip unasked.
  bool bowelTrackingEnabled = false;

  /// Unit temperatures are shown in: '°C', '°F', or null for "As logged".
  /// Display only: vital readings keep the unit they were saved in.
  String? temperatureUnit;

  /// Unit heights are shown in: 'cm', 'in', or null for "As logged".
  /// Display only; vital readings keep the unit they were saved in.
  String? heightUnit;

  /// Features in use (#137): ids from `navFeatures` turned off for this
  /// profile. Stores what's off, so a feature added later is on, and a row
  /// from before v21 reads as empty: everything on.
  List<String> disabledFeatureIds = [];

  // ── Conversion ────────────────────────────────────────────────────────────

  /// Convert to the immutable domain class used by the UI.
  Profile toDomain() => Profile(
    id: id,
    name: name,
    dateOfBirth: dateOfBirth,
    avatarPath: avatarPath,
    weatherTrackingEnabled: weatherTrackingEnabled,
    colorSeed: colorSeed,
    cycleTrackingEnabled: cycleTrackingEnabled,
    bowelTrackingEnabled: bowelTrackingEnabled,
    temperatureUnit: temperatureUnit,
    heightUnit: heightUnit,
    disabledFeatureIds: List.unmodifiable(disabledFeatureIds),
  );

  /// Construct from a domain [Profile] for writing to Isar.
  ///
  /// Note: internal-only flags ([firstLogShown], [weatherOptInShown]) are NOT
  /// carried on the domain model. Callers that need a safe update should
  /// read the existing row from Isar and mutate it directly (read-modify-write)
  /// rather than calling this method, to avoid clobbering those flags.
  static ProfileIsar fromDomain(Profile p) => ProfileIsar()
    ..id = p.id
    ..name = p.name
    ..dateOfBirth = p.dateOfBirth
    ..avatarPath = p.avatarPath
    ..weatherTrackingEnabled = p.weatherTrackingEnabled
    ..colorSeed = p.colorSeed
    ..cycleTrackingEnabled = p.cycleTrackingEnabled
    ..bowelTrackingEnabled = p.bowelTrackingEnabled
    ..temperatureUnit = p.temperatureUnit
    ..heightUnit = p.heightUnit
    ..disabledFeatureIds = List.of(p.disabledFeatureIds);
}
