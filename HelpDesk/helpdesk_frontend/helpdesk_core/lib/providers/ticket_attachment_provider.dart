import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/ticket_attachment.dart';
import '../models/downloaded_file.dart';
import 'base_provider.dart';

class TicketAttachmentProvider extends BaseProvider<TicketAttachment> {
  TicketAttachmentProvider() : super("TicketAttachment");

  @override
  TicketAttachment fromJson(dynamic json) => TicketAttachment.fromJson(json);

  Future<List<TicketAttachment>> getByTicketId(int ticketId) async {
    final response = await http.get(
      Uri.parse("$baseUrl/TicketAttachment/ticket/$ticketId"),
      headers: createHeaders(),
    );
    validateResponse(response);
    final data = jsonDecode(response.body) as List;
    return data.map((e) => fromJson(e)).toList();
  }

  Future<TicketAttachment> upload({
    required int ticketId,
    required List<int> bytes,
    required String fileName,
    String? contentType,
  }) async {
    final uri = Uri.parse("$baseUrl/TicketAttachment/upload");
    final request = http.MultipartRequest('POST', uri);

    request.headers['Authorization'] =
        'Bearer ${createHeaders()['Authorization']?.replaceFirst('Bearer ', '') ?? ''}';
    request.fields['ticketId'] = ticketId.toString();
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: fileName,
        contentType: contentType != null ? MediaType.parse(contentType) : null,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    validateResponse(response);
    return fromJson(jsonDecode(response.body));
  }

  Future<DownloadedFile> download(int id) async {
    final response = await http.get(
      Uri.parse("$baseUrl/TicketAttachment/$id/download"),
      headers: createHeaders(),
    );
    validateResponse(response);

    final fileName =
        _extractFileName(response.headers['content-disposition']) ?? 'download';
    final contentType =
        response.headers['content-type'] ?? 'application/octet-stream';

    return DownloadedFile(
      bytes: response.bodyBytes,
      fileName: fileName,
      contentType: contentType,
    );
  }

  String? _extractFileName(String? contentDisposition) {
    if (contentDisposition == null) return null;
    final match = RegExp(
      r'filename\*?=(?:UTF-8'
      ')?"?([^";]+)"?',
    ).firstMatch(contentDisposition);
    return match?.group(1);
  }
}
