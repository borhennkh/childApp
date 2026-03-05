// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pairing_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PairingResponse _$PairingResponseFromJson(Map<String, dynamic> json) =>
    PairingResponse(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      deviceId: json['deviceId'] as String,
      childProfile: ChildProfile.fromJson(
        json['childProfile'] as Map<String, dynamic>,
      ),
    );

Map<String, dynamic> _$PairingResponseToJson(PairingResponse instance) =>
    <String, dynamic>{
      'accessToken': instance.accessToken,
      'refreshToken': instance.refreshToken,
      'deviceId': instance.deviceId,
      'childProfile': instance.childProfile,
    };
