import 'package:alice/alice.dart';
import 'package:alice/model/alice_http_call.dart';
import 'package:alice/model/alice_http_error.dart';
import 'package:alice/model/alice_http_request.dart';
import 'package:alice/model/alice_http_response.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('notification_forwarder');
const _defaultServerUrl = 'http://141.11.25.253:3000/api/notification';
final _navigatorKey = GlobalKey<NavigatorState>();
final _alice = Alice();
final _dio = Dio()..interceptors.add(AliceDioInterceptor(_alice));

void main() {
  _alice.setNavigatorKey(_navigatorKey);
  runApp(const NotificationApp());
}

class NotificationApp extends StatelessWidget {
  const NotificationApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notification Forwarder',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      navigatorKey: _navigatorKey,
      home: const AppRoot(),
    );
  }
}

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  bool _loading = true;
  bool _hasSession = false;
  String _token = '';
  String _serverUrl = '';

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    setState(() => _loading = true);
    final authToken =
        await _channel.invokeMethod<String>('getAuthToken') ?? '';
    final storedServerUrl =
        await _channel.invokeMethod<String>('getServerUrl') ?? '';
    final serverUrl = storedServerUrl.isNotEmpty
        ? storedServerUrl
        : _defaultServerUrl;
    setState(() {
      _token = authToken;
      _serverUrl = serverUrl;
      _hasSession = authToken.isNotEmpty;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_hasSession) {
      return LoginPage(
        onLoginSuccess: (token, serverUrl) {
          setState(() {
            _token = token;
            _serverUrl = serverUrl;
            _hasSession = true;
          });
        },
      );
    }

    return NotificationSettingsPage(
      token: _token,
      serverUrl: _serverUrl,
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onLoginSuccess});

  final void Function(String token, String serverUrl) onLoginSuccess;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _loginUrlController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _serverController = TextEditingController();
  bool _loading = true;
  bool _loginLoading = false;

  @override
  void initState() {
    super.initState();
    _serverController.text = _defaultServerUrl;
    _loadDefaults();
  }

  @override
  void dispose() {
    _loginUrlController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _serverController.dispose();
    super.dispose();
  }

  Future<void> _loadDefaults() async {
    final loginUrl =
        await _channel.invokeMethod<String>('getLoginUrl') ?? '';
    final loginEmail =
        await _channel.invokeMethod<String>('getLoginEmail') ?? '';
    final loginPassword =
        await _channel.invokeMethod<String>('getLoginPassword') ?? '';
    final storedServerUrl =
        await _channel.invokeMethod<String>('getServerUrl') ?? '';
    final serverUrl = storedServerUrl.isNotEmpty
        ? storedServerUrl
        : _defaultServerUrl;

    setState(() {
      _loginUrlController.text = loginUrl;
      _emailController.text = loginEmail;
      _passwordController.text = loginPassword;
      _serverController.text = serverUrl;
      _loading = false;
    });
  }

  Future<void> _login() async {
    final loginUrl = _loginUrlController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final serverUrl = _serverController.text.trim().isNotEmpty
        ? _serverController.text.trim()
        : _defaultServerUrl;

    if (loginUrl.isEmpty || email.isEmpty || password.isEmpty || serverUrl.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Login URL, server URL, email, dan password wajib'),
          ),
        );
      }
      return;
    }

    setState(() => _loginLoading = true);
    try {
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };

      final response = await _dio.post<Map<String, dynamic>>(
        loginUrl,
        data: {
          'email': email,
          'password': password,
        },
        options: Options(headers: headers),
      );

      final statusCode = response.statusCode ?? 0;
      if (statusCode < 200 || statusCode >= 300) {
        throw Exception('HTTP $statusCode');
      }

      final body = response.data ?? <String, dynamic>{};
      final data = body['data'] as Map<String, dynamic>?;
      final token = data?['token']?.toString() ?? '';
      if (token.isEmpty) {
        throw Exception('Token tidak ditemukan');
      }

      await _channel.invokeMethod('setAuthToken', token);
      await _channel.invokeMethod('setServerUrl', serverUrl);
      await _channel.invokeMethod('setLoginUrl', loginUrl);
      await _channel.invokeMethod('setLoginEmail', email);
      await _channel.invokeMethod('setLoginPassword', password);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login sukses, token tersimpan')),
        );
      }

      widget.onLoginSuccess(token, serverUrl);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login gagal: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loginLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Login'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bug_report),
            onPressed: () => _alice.showInspector(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Login API',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _loginUrlController,
                  decoration: const InputDecoration(
                    labelText: 'Login URL',
                    hintText: 'http://141.11.25.253:3000/api/auth/login',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _serverController,
                  decoration: const InputDecoration(
                    labelText: 'Server URL',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'email@domain.com',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _loginLoading ? null : _login,
                  child: _loginLoading
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Login & Ambil Token'),
                ),
              ],
            ),
    );
  }
}

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({
    super.key,
    required this.token,
    required this.serverUrl,
  });

  final String token;
  final String serverUrl;

  @override
  State<NotificationSettingsPage> createState() =>
      _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  final TextEditingController _serverController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  final TextEditingController _deviceIdController = TextEditingController();
  bool _listenerEnabled = false;
  bool _loading = true;
  List<AppInfo> _apps = [];
  Set<String> _allowedPackages = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _serverController.dispose();
    _tokenController.dispose();
    _deviceIdController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final listenerEnabled = await _channel.invokeMethod<bool>(
          'isNotificationListenerEnabled',
        ) ??
        false;
    final storedServerUrl =
        await _channel.invokeMethod<String>('getServerUrl') ?? '';
    final serverUrl = storedServerUrl.isNotEmpty
        ? storedServerUrl
        : _defaultServerUrl;
    final authToken =
        await _channel.invokeMethod<String>('getAuthToken') ?? '';
    final deviceId =
        await _channel.invokeMethod<String>('getDeviceId') ?? '';
    final allowed = await _channel.invokeMethod<List<dynamic>>(
          'getAllowedPackages',
        ) ??
        [];
    final appsRaw = await _channel.invokeMethod<List<dynamic>>(
          'getInstalledApps',
        ) ??
        [];

    final apps = appsRaw
        .map(
          (item) => AppInfo(
            packageName: item['packageName'] as String,
            appName: item['appName'] as String,
          ),
        )
        .toList()
      ..sort(
        (a, b) => a.appName.toLowerCase().compareTo(
              b.appName.toLowerCase(),
            ),
      );

    setState(() {
      _listenerEnabled = listenerEnabled;
      _serverController.text =
          serverUrl.isNotEmpty ? serverUrl : widget.serverUrl;
      _tokenController.text = authToken.isNotEmpty ? authToken : widget.token;
      _deviceIdController.text = deviceId;
      _allowedPackages = allowed.map((e) => e.toString()).toSet();
      _apps = apps;
      _loading = false;
    });
  }

  Future<void> _saveSettings() async {
    await _channel.invokeMethod('setServerUrl', _serverController.text.trim());
    await _channel.invokeMethod('setAuthToken', _tokenController.text.trim());
    await _channel.invokeMethod('setDeviceId', _deviceIdController.text.trim());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengaturan disimpan')),
      );
    }
  }

  Future<void> _toggleAllowed(String packageName, bool enabled) async {
    setState(() {
      if (enabled) {
        _allowedPackages.add(packageName);
      } else {
        _allowedPackages.remove(packageName);
      }
    });
    await _channel.invokeMethod(
      'setAllowedPackages',
      _allowedPackages.toList(),
    );
  }

  Future<void> _openListenerSettings() async {
    await _channel.invokeMethod('openNotificationListenerSettings');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
          IconButton(
            icon: const Icon(Icons.bug_report),
            onPressed: () => _alice.showInspector(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    _listenerEnabled
                        ? 'Notification Listener: Aktif'
                        : 'Notification Listener: Belum aktif',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _openListenerSettings,
                    child: const Text('Buka Pengaturan Akses Notifikasi'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                  controller: _serverController,
                  decoration: const InputDecoration(
                    labelText: 'Server URL',
                    border: OutlineInputBorder(),
                  ),
                    readOnly: true,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _tokenController,
                    decoration: const InputDecoration(
                      labelText: 'Auth Token (Bearer)',
                      hintText: 'token-api',
                      border: OutlineInputBorder(),
                    ),
                    readOnly: true,
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _deviceIdController,
                    decoration: const InputDecoration(
                      labelText: 'Device ID',
                      hintText: 'device-001',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _saveSettings,
                    child: const Text('Simpan Pengaturan'),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Pilih aplikasi yang notifikasinya dikirim',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (_apps.isEmpty)
                    const Text('Tidak ada aplikasi ditemukan.'),
                  ..._apps.map(
                    (app) => SwitchListTile(
                      value: _allowedPackages.contains(app.packageName),
                      onChanged: (value) =>
                          _toggleAllowed(app.packageName, value),
                      title: Text(app.appName),
                      subtitle: Text(app.packageName),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class AppInfo {
  AppInfo({required this.packageName, required this.appName});

  final String packageName;
  final String appName;
}

class AliceDioInterceptor extends Interceptor {
  AliceDioInterceptor(this.alice);

  final Alice alice;
  int _callId = 0;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final call = AliceHttpCall(_callId++);
    call.client = 'Dio';
    call.method = options.method;
    call.uri = options.uri.toString();
    call.server = options.uri.host;
    call.endpoint = options.path;
    call.secure = options.uri.scheme == 'https';
    call.request = AliceHttpRequest()
      ..time = DateTime.now()
      ..headers = _stringifyHeaders(options.headers)
      ..queryParameters = options.queryParameters
      ..body = options.data
      ..contentType = options.contentType;
    call.loading = true;

    options.extra['aliceCall'] = call;
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final call = response.requestOptions.extra['aliceCall'];
    if (call is AliceHttpCall) {
      call
        ..loading = false
        ..duration =
            DateTime.now().difference(call.createdTime).inMilliseconds
        ..response = (AliceHttpResponse()
          ..status = response.statusCode
          ..time = DateTime.now()
          ..headers = _stringifyHeaders(response.headers.map)
          ..body = response.data);
      alice.addHttpCall(call);
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final call = err.requestOptions.extra['aliceCall'];
    if (call is AliceHttpCall) {
      call
        ..loading = false
        ..duration =
            DateTime.now().difference(call.createdTime).inMilliseconds
        ..error = (AliceHttpError()
          ..error = err
          ..stackTrace = err.stackTrace);
      call.response = AliceHttpResponse()
        ..status = err.response?.statusCode ?? 0
        ..time = DateTime.now()
        ..headers = _stringifyHeaders(err.response?.headers.map ?? {})
        ..body = err.response?.data;
      alice.addHttpCall(call);
    }
    handler.next(err);
  }

  Map<String, String> _stringifyHeaders(Map<dynamic, dynamic> headers) {
    return headers.map(
      (key, value) => MapEntry(
        key.toString(),
        value?.toString() ?? '',
      ),
    );
  }
}
