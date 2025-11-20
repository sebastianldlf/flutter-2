class ApiConfig {
  // Cambia esta URL según tu entorno
  static const String baseUrl = 'http://localhost:4000';
  
  // Endpoints
  static const String authRegister = '/auth/register';
  static const String authLogin = '/auth/login';
  
  static const String apiMe = '/api/me';
  static const String apiWallet = '/api/me/wallet';
  static const String apiBalance = '/api/me/balance';
  static const String apiTransactions = '/api/me/transactions';
  static const String apiSend = '/api/me/send';
  static const String apiStakes = '/api/me/stakes';
  static const String apiStakeClaim = '/api/me/stakes';
  static const String apiStakeClose = '/api/me/stakes';
  
  static const String apiNews = '/api/news';
  static const String apiNewsCategories = '/api/news/categories';
  
  // Timeouts
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
}

