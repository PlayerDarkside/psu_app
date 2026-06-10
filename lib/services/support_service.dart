import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/support_message.dart';
import '../models/support_ticket.dart';
import 'api_service.dart';

class SupportService {
  static const Duration _requestTimeout = Duration(seconds: 10);
  static const Duration _uploadTimeout = Duration(seconds: 30);

  static Future<List<SupportTicket>> fetchTickets({required int userId}) async {
    final response = await http
        .get(
          Uri.parse('${ApiService.baseUrl}/support/tickets').replace(
            queryParameters: {'userId': userId.toString()},
          ),
        )
        .timeout(_requestTimeout);

    if (response.statusCode != 200) {
      throw Exception('Support tickets failed: ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as List;
    return decoded
        .map((item) => SupportTicket.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<SupportTicket> createTicket({
    required int userId,
    required String userName,
    required String subject,
    required String targetType,
    required String targetId,
    required String content,
    List<String> attachmentUrls = const [],
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiService.baseUrl}/support/tickets'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'userId': userId,
            'userName': userName,
            'subject': subject,
            'targetType': targetType,
            'targetId': targetId,
            'content': content,
            'attachmentUrls': attachmentUrls,
          }),
        )
        .timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Support ticket create failed: ${response.statusCode}');
    }

    return SupportTicket.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<List<SupportMessage>> fetchMessages({
    required int ticketId,
    required int requesterId,
  }) async {
    final response = await http
        .get(
          Uri.parse(
            '${ApiService.baseUrl}/support/tickets/$ticketId/messages',
          ).replace(queryParameters: {'requesterId': requesterId.toString()}),
        )
        .timeout(_requestTimeout);

    if (response.statusCode != 200) {
      throw Exception('Support messages failed: ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as List;
    return decoded
        .map((item) => SupportMessage.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<SupportMessage> sendMessage({
    required int ticketId,
    required int senderId,
    required String senderName,
    required String content,
    List<String> attachmentUrls = const [],
  }) async {
    final response = await http
        .post(
          Uri.parse('${ApiService.baseUrl}/support/tickets/$ticketId/messages'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'senderId': senderId,
            'senderName': senderName,
            'content': content,
            'attachmentUrls': attachmentUrls,
          }),
        )
        .timeout(_requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Support message failed: ${response.statusCode}');
    }

    return SupportMessage.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  static Future<String> uploadAttachment({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiService.baseUrl}/support/attachments'),
    );
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: fileName),
    );

    final streamedResponse = await request.send().timeout(_uploadTimeout);
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Support attachment failed: ${response.statusCode}');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is Map && decoded['url'] != null) {
      return decoded['url'].toString();
    }
    throw Exception('Support attachment response has no url');
  }
}
