import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

part 'auth_state.dart';
part 'auth_event.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final ApiService _apiService;
  final KeyStorageService _keyStorageService;

  AuthBloc({
    required ApiService apiService,
    required KeyStorageService keyStorageService,
  })  : _apiService = apiService,
        _keyStorageService = keyStorageService,
        super(AuthInitial()) {
    on<RegisterDevice>(_onRegisterDevice);
    on<RefreshToken>(_onRefreshToken);
    on<Logout>(_onLogout);
    on<CheckAuthStatus>(_onCheckAuthStatus);
  }

  Future<void> _onRegisterDevice(
    RegisterDevice event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final response = await _apiService.registerDevice(
        deviceId: event.deviceId,
        deviceType: event.deviceType,
        platform: event.platform,
        publicKey: event.publicKey,
        signature: event.signature,
        deviceInfo: event.deviceInfo,
      );

      await _keyStorageService.storeAuthTokens(
        deviceId: response.deviceId,
        userId: response.userId,
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
      );

      emit(AuthAuthenticated(
        userId: response.userId,
        deviceId: response.deviceId,
        accessToken: response.accessToken,
      ));
    } catch (e) {
      emit(AuthError(message: e.toString()));
    }
  }

  Future<void> _onRefreshToken(
    RefreshToken event,
    Emitter<AuthState> emit,
  ) async {
    try {
      final refreshToken = await _keyStorageService.getRefreshToken();
      if (refreshToken == null) {
        emit(AuthUnauthenticated());
        return;
      }

      final response = await _apiService.refreshToken(refreshToken);

      await _keyStorageService.storeAuthTokens(
        deviceId: response.deviceId,
        userId: response.userId,
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
      );

      emit(AuthAuthenticated(
        userId: response.userId,
        deviceId: response.deviceId,
        accessToken: response.accessToken,
      ));
    } catch (e) {
      emit(AuthError(message: e.toString()));
    }
  }

  Future<void> _onLogout(
    Logout event,
    Emitter<AuthState> emit,
  ) async {
    await _keyStorageService.clearAllData();
    emit(AuthUnauthenticated());
  }

  Future<void> _onCheckAuthStatus(
    CheckAuthStatus event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final accessToken = await _keyStorageService.getAccessToken();
      final userId = await _keyStorageService.getUserId();

      if (accessToken != null && userId != null) {
        emit(AuthAuthenticated(
          userId: userId!,
          deviceId: await _keyStorageService.getDeviceId() ?? '',
          accessToken: accessToken!,
        ));
      } else {
        emit(AuthUnauthenticated());
      }
    } catch (e) {
      emit(AuthUnauthenticated());
    }
  }
}