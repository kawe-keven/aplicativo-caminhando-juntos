class ApiConfig {
  // Endereço do backend Java (HTTPS obrigatório para produção)
  // Sobrescritível via --dart-define=API_URL=... ou --dart-define=BACKEND_URL=...
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: String.fromEnvironment(
      'BACKEND_URL',
      defaultValue: 'http://10.0.2.2:8080/api/v1/caminhando-juntos',
    ),
  );
  
  // Timeout padrão para chamadas de rede
  static const Duration timeout = Duration(seconds: 15);
}
