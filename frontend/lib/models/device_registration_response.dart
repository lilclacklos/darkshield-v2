import 'package:json_annotation/json_annotation.dart';

part 'device_registration_response.g.dart';

@JsonSerializable()
class DeviceRegistrationResponse {
  @JsonKey(name: 'device_id')
  final String deviceId;
  
  @JsonKey(name: 'user_id')
  final String userId;
  
  @JsonKey(name: 'access_token')
  final String accessToken;
  
  @JsonKey(name: 'refresh_token')
  final String refreshToken;
  
  @JsonKey(name: 'expires_in')
  final int expiresIn;
  
  @JsonKey(name: 'server_public_key')
  final String serverPublicKey;

  DeviceRegistrationResponse({
    required this.deviceId,
    required this.userId,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
    required this.serverPublicKey,
  });

  factory DeviceRegistrationResponse.fromJson(Map<String, dynamic> json) =>
      _$DeviceRegistrationResponseFromJson(json);

  Map<String, dynamic> toJson() => _$DeviceRegistrationResponseToJson(this);
}