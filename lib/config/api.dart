class Api {
  static const String baseUrl =
      'https://rlclf1t6-9669.asse.devtunnels.ms';
  

  static const String auth = '$baseUrl/api/auth';
  static const String categories = '$baseUrl/api/categories';
  static const String menus = '$baseUrl/api/menus';

  static Map<String, String> headers(String token) {
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }
}