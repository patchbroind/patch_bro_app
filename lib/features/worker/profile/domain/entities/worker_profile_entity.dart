import 'package:flutter/foundation.dart';

@immutable
class WorkerProfileEntity {
  const WorkerProfileEntity({
    required this.id,
    required this.profession,
    required this.skills,
    required this.about,
    required this.experienceYears,
    required this.availabilityDays,
    required this.availableToday,
    required this.availableTomorrow,
    this.categoryId,
    this.skillIds = const [],
    this.availabilitySchedule = const {},
    this.avatarUrl,
  });

  final String id;

  // Legacy display and compatibility fields.
  final String profession;
  final List<String> skills;

  // UUID-based category and skill selections.
  final String? categoryId;
  final List<String> skillIds;

  final String about;
  final int experienceYears;
  final List<String> availabilityDays;
  final bool availableToday;
  final bool availableTomorrow;
  final Map<String, Map<String, String>> availabilitySchedule;
  final String? avatarUrl;

  WorkerProfileEntity copyWith({
    String? id,
    String? profession,
    List<String>? skills,
    String? categoryId,
    bool clearCategoryId = false,
    List<String>? skillIds,
    String? about,
    int? experienceYears,
    List<String>? availabilityDays,
    bool? availableToday,
    bool? availableTomorrow,
    Map<String, Map<String, String>>? availabilitySchedule,
    String? avatarUrl,
  }) {
    return WorkerProfileEntity(
      id: id ?? this.id,
      profession: profession ?? this.profession,
      skills: skills ?? this.skills,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      skillIds: skillIds ?? this.skillIds,
      about: about ?? this.about,
      experienceYears: experienceYears ?? this.experienceYears,
      availabilityDays: availabilityDays ?? this.availabilityDays,
      availableToday: availableToday ?? this.availableToday,
      availableTomorrow: availableTomorrow ?? this.availableTomorrow,
      availabilitySchedule: availabilitySchedule ?? this.availabilitySchedule,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }
}
