class ApiConfig {
  // Default untuk Android Emulator (mengarah ke localhost:5000 laptop)
  static const String baseUrl = 'http://10.0.2.2:5000/api';

  // Jika uji coba memakai HP fisik satu WiFi (sesuaikan IP laptop):
  // static const String baseUrl = 'http://192.168.1.X:5000/api';

  // Jika uji coba memakai Ngrok:
  // static const String baseUrl = 'https://turbulent-handler-drab.ngrok-free.dev/api';

  static const Duration timeout = Duration(seconds: 15);
}