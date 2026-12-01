import 'package:dio/dio.dart';

import '../../gen/api.dart';
import 'api_error_mapper.dart';

/// Uploads a compressed JPEG to temporary storage and returns its upload ID.
Future<String> uploadTemporaryJpeg(
  Api api,
  List<int> bytes, {
  required String filename,
}) async {
  final response = await guardApi(
    () => api.uploads.uploadClientImage(
      file: MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType('image', 'jpeg'),
      ),
      temporary: UploadClientImageRequestTemporary.true2,
    ),
  );
  return response.data.id;
}
