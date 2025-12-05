import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import '../config/app_config.dart';

/// NetworkService handles backend communication
/// TODO: Implement QUIC protocol support via dart:ffi
/// TODO: Add fallback TCP/HTTP support
/// TODO: Integrate with Double Ratchet for secure message encryption
class NetworkService {
  late final Dio _dio;
  late final Logger _logger;
  late final http.Client _httpClient;

  NetworkService() {
    _logger = Logger();
    _httpClient = http.Client();
    _setupDio();
  }

  void _setupDio() {
    _dio = Dio(
      BaseOptions(
        baseUrl: 'http://${AppConfig.backendHost}:${AppConfig.backendPort}',
        connectTimeout: AppConfig.networkTimeout,
        receiveTimeout: AppConfig.networkTimeout,
        contentType: 'application/json',
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          _logger.d('Request: ${options.method} ${options.path}');
          return handler.next(options);
        },
        onResponse: (response, handler) {
          _logger.d('Response: ${response.statusCode} from ${response.requestOptions.path}');
          return handler.next(response);
        },
        onError: (error, handler) {
          _logger.e('Error: ${error.message}');
          return handler.next(error);
        },
      ),
    );
  }

  /// Send a message through the backend
  /// TODO: Implement message encryption using Double Ratchet
  Future<Map<String, dynamic>> sendMessage({
    required String conversationId,
    required String content,
    required String senderPublicKey,
  }) async {
    try {
      // TODO: Encrypt content using Double Ratchet state for conversationId
      final response = await _dio.post(
        '/api/messages/send',
        data: {
          'conversationId': conversationId,
          'content': content,
          'senderPublicKey': senderPublicKey,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      _logger.i('Message sent successfully');
      return response.data;
    } catch (e) {
      _logger.e('Failed to send message: $e');
      rethrow;
    }
  }

  /// Retrieve messages for a conversation
  Future<List<Map<String, dynamic>>> getMessages(String conversationId) async {
    try {
      final response = await _dio.get(
        '/api/messages/conversation/$conversationId',
      );

      final messages = (response.data as List)
          .map((msg) => msg as Map<String, dynamic>)
          .toList();

      _logger.i('Retrieved ${messages.length} messages');
      return messages;
    } catch (e) {
      _logger.e('Failed to retrieve messages: $e');
      rethrow;
    }
  }

  /// Create a conversation
  Future<Map<String, dynamic>> createConversation({
    required String name,
    required List<String> participantPublicKeys,
  }) async {
    try {
      final response = await _dio.post(
        '/api/conversations/create',
        data: {
          'name': name,
          'participantPublicKeys': participantPublicKeys,
          'createdAt': DateTime.now().toIso8601String(),
        },
      );

      _logger.i('Conversation created successfully');
      return response.data;
    } catch (e) {
      _logger.e('Failed to create conversation: $e');
      rethrow;
    }
  }

  /// Get user conversations
  Future<List<Map<String, dynamic>>> getConversations(String userPublicKey) async {
    try {
      final response = await _dio.get(
        '/api/conversations',
        queryParameters: {'userPublicKey': userPublicKey},
      );

      final conversations = (response.data as List)
          .map((conv) => conv as Map<String, dynamic>)
          .toList();

      _logger.i('Retrieved ${conversations.length} conversations');
      return conversations;
    } catch (e) {
      _logger.e('Failed to retrieve conversations: $e');
      rethrow;
    }
  }

  /// Register device key with backend
  Future<Map<String, dynamic>> registerDevice({
    required String devicePublicKey,
    required String deviceName,
  }) async {
    try {
      final response = await _dio.post(
        '/api/devices/register',
        data: {
          'devicePublicKey': devicePublicKey,
          'deviceName': deviceName,
          'registeredAt': DateTime.now().toIso8601String(),
        },
      );

      _logger.i('Device registered successfully');
      return response.data;
    } catch (e) {
      _logger.e('Failed to register device: $e');
      rethrow;
    }
  }

  /// Health check for backend connectivity
  Future<bool> healthCheck() async {
    try {
      final response = await _dio.get('/health');
      return response.statusCode == 200;
    } catch (e) {
      _logger.e('Health check failed: $e');
      return false;
    }
  }

  /// Dispose resources
  void dispose() {
    _httpClient.close();
    _dio.close();
  }
}
