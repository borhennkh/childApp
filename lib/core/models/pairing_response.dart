import 'package:json_annotation/json_annotation.dart';
import 'child_profile.dart';

part 'pairing_response.g.dart';

@JsonSerializable()
class PairingResponse {
  final String accessToken;
  final String refreshToken;
  final String deviceId;
  final ChildProfile childProfile; // Assumes backend will include this
  
  const PairingResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.deviceId,
    required this.childProfile,
  });
  
  factory PairingResponse.fromJson(Map<String, dynamic> json) =>
      _$PairingResponseFromJson(json);
  
  Map<String, dynamic> toJson() => _$PairingResponseToJson(this);
}
