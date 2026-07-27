import 'package:dio/dio.dart';

class ErrorFormatter {
  static String format(Object error) {
    if (error is DioException) {
      if (error.response?.data is Map && (error.response!.data as Map).containsKey('message')) {
        final msg = error.response!.data['message']?.toString();
        if (msg != null && msg.isNotEmpty) {
          return msg;
        }
      }

      final statusCode = error.response?.statusCode;
      if (statusCode == 404) {
        return 'Տվյալները կամ էջը չի գտնվել (404):';
      } else if (statusCode == 401 || statusCode == 403) {
        return 'Մուտքի իրավունքը մերժված է (401/403):';
      } else if (statusCode == 500) {
        return 'Սերվերի ներքին սխալ (500): Խնդրում ենք փորձել ավելի ուշ:';
      } else if (error.type == DioExceptionType.connectionTimeout ||
                 error.type == DioExceptionType.sendTimeout ||
                 error.type == DioExceptionType.receiveTimeout ||
                 error.type == DioExceptionType.connectionError) {
        return 'Սերվերի հետ կապի սխալ: Խնդրում ենք ստուգել ինտերնետ կապը:';
      }
    }

    final errStr = error.toString();
    if (errStr.contains('DioException')) {
      return 'Սերվերի հետ հաղորդակցման սխալ: Խնդրում ենք կրկին փորձել:';
    }

    return errStr;
  }
}
