import 'package:jwt_decoder/jwt_decoder.dart';

class JwtDecoderHelper {
  JwtDecoderHelper._();
  static DateTime expirationDate(String token) =>
      JwtDecoder.getExpirationDate(token);
}
