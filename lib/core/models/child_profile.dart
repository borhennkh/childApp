import 'package:json_annotation/json_annotation.dart';

part 'child_profile.g.dart';

@JsonSerializable()
class ChildProfile {
  final String id;
  final String name;
  final int age;
  final String avatarId;
  final String status;
  final String createdAt;
  final String parentId;
  
  const ChildProfile({
    required this.id,
    required this.name,
    required this.age,
    required this.avatarId,
    required this.status,
    required this.createdAt,
    required this.parentId,
  });
  
  factory ChildProfile.fromJson(Map<String, dynamic> json) =>
      _$ChildProfileFromJson(json);
  
  Map<String, dynamic> toJson() => _$ChildProfileToJson(this);
}
