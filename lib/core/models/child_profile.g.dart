// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'child_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChildProfile _$ChildProfileFromJson(Map<String, dynamic> json) => ChildProfile(
  id: json['id'] as String,
  name: json['name'] as String,
  age: (json['age'] as num).toInt(),
  avatarId: json['avatarId'] as String,
  status: json['status'] as String,
  createdAt: json['createdAt'] as String,
  parentId: json['parentId'] as String,
);

Map<String, dynamic> _$ChildProfileToJson(ChildProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'age': instance.age,
      'avatarId': instance.avatarId,
      'status': instance.status,
      'createdAt': instance.createdAt,
      'parentId': instance.parentId,
    };
