import 'package:dio/dio.dart';
import 'package:json_annotation/json_annotation.dart';

import '../models/device_registration_response.dart';
import '../models/token_refresh_request.dart';
import '../models/token_refresh_response.dart';
import '../models/message_send_request.dart';
import '../models/message_send_response.dart';
import '../models/message_list_response.dart';
import '../models/key_exchange_request.dart';
import '../models/key_exchange_response.dart';
import 'crypto_service.dart';
import 'key_storage_service.dart';

part 'api_service.g.dart';

class ApiService {
  final Dio _dio;
  final CryptoService _cryptoService;
  final KeyStorageService _keyStorageService;

  ApiService({
    required Dio dio,
    required CryptoService cryptoService,
    required KeyStorageService keyStorageService,
  })  : _dio = dio,
        _cryptoService = cryptoService,
        _keyStorageService = keyStorageService;

  Future<DeviceRegistrationResponse> registerDevice({
    required String deviceId,
    required String deviceType,
    required String platform,
    required String publicKey,
    required String signature,
    Map<String, dynamic>? deviceInfo,
  }) async {
    try {
      final response = await _dio.post(
        '/v1/auth/register',
        data: {
          'device_id': deviceId,
          'device_type': deviceType,
          'platform': platform,
          'public_key': publicKey,
          'signature': signature,
          if (deviceInfo != null) 'device_info': deviceInfo,
        },
      );

      return DeviceRegistrationResponse.fromJson(response.data);
    } catch (e) {
      throw Exception('Failed to register device: $e');
    }
  }

  Future<TokenRefreshResponse> refreshToken(String refreshToken) async {
    try {
      final response = await _dio.post(
        '/v1/auth/refresh',
        data: {
          'refresh_token': refreshToken,
        },
      );

      return TokenRefreshResponse.fromJson(response.data);
    } catch (e) {
      throw Exception('Failed to refresh token: $e');
    }
  }

  Future<MessageSendResponse> sendMessage({
    required String recipientId,
    required String encryptedPayload,
    required String messageType,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final accessToken = await _keyStorageService.getAccessToken();
      if (accessToken == null) {
        throw Exception('No access token available');
      }

      final response = await _dio.post(
        '/v1/messages/send',
        data: {
          'recipient_id': recipientId,
          'encrypted_payload': encryptedPayload,
          'message_type': messageType,
          if (metadata != null) 'metadata': metadata,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $accessToken',
          },
        ),
      );

      return MessageSendResponse.fromJson(response.data);
    } catch (e) {
      throw Exception('Failed to send message: $e');
    }
  }

  Future<MessageListResponse> getMessages({
    int? limit,
    String? before,
    String? after,
  }) async {
    try {
      final accessToken = await _keyStorageService.getAccessToken();
      if (accessToken == null) {
        throw Exception('No access token available');
      }

      final queryParams = <String, dynamic>{
        if (limit != null) 'limit': limit,
        if (before != null) 'before': before,
        if (after != null) 'after': after,
      };

      final response = await _dio.get(
        '/v1/messages',
        queryParameters: queryParams,
        options: Options(
          headers: {
            'Authorization': 'Bearer $accessToken',
          },
        ),
      );

      return MessageListResponse.fromJson(response.data);
    } catch (e) {
      throw Exception('Failed to get messages: $e');
    }
  }

  Future<KeyExchangeResponse> performKeyExchange({
    required String targetUserId,
    required String identityKey,
    required String signedPreKey,
    required String oneTimePreKey,
  }) async {
    try {
      final accessToken = await _keyStorageService.getAccessToken();
      if (accessToken == null) {
        throw Exception('No access token available');
      }

      final response = await _dio.post(
        '/v1/crypto/key-exchange',
        data: {
          'target_user_id': targetUserId,
          'identity_key': identityKey,
          'signed_pre_key': signedPreKey,
          'one_time_pre_key': oneTimePreKey,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $accessToken',
          },
        ),
      );

      return KeyExchangeResponse.fromJson(response.data);
    } catch (e) {
      throw Exception('Failed to perform key exchange: $e');
    }
  }
}