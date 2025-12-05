import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object> get props => [];
}

class RegisterDevice extends AuthEvent {
  final String deviceId;
  final String deviceType;
  final String platform;
  final String publicKey;
  final String signature;
  final Map<String, dynamic>? deviceInfo;

  const RegisterDevice({
    required this.deviceId,
    required this.deviceType,
    required this.platform,
    required this.publicKey,
    required this.signature,
    this.deviceInfo,
  });

  @override
  List<Object> get props => [
        deviceId,
        deviceType,
        platform,
        publicKey,
        signature,
        deviceInfo,
      ];
}

class RefreshToken extends AuthEvent {
  const RefreshToken();

  @override
  List<Object> get props => [];
}

class Logout extends AuthEvent {
  const Logout();

  @override
  List<Object> get props => [];
}

class CheckAuthStatus extends AuthEvent {
  const CheckAuthStatus();

  @override
  List<Object> get props => [];
}