import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api/pivalsan_api.dart';
import 'screens/acceso_screen.dart';
import 'screens/config_screen.dart';
import 'screens/produccion_screen.dart';
import 'models/pedido.dart';
import 'screens/reparto_screen.dart';

const String kPrefsServerUrl = 'pivalsan_reparto_server_url';

/// Dirección del servidor que se puede dejar fijada al compilar la app:
///   flutter build apk --release --dart-define=PIVALSAN_SERVER_URL=https://reparto.ejemplo.com
/// Si está vacía, la primera vez la app pide escribir la dirección.
const String kDefaultServerUrl = String.fromEnvironment('PIVALSAN_SERVER_URL');
const Color kBrandBrown = Color(0xFF7A3F1D);
const Color kBrandGreen = Color(0xFF2F9E5B);
const Color kBrandAmber = Color(0xFFD98A1F);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PivalsanApp());
}

class PivalsanApp extends StatelessWidget {
  const PivalsanApp({super.key});

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: kBrandBrown,
      brightness: Brightness.light,
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: kBrandBrown,
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: 'Reparto Pivalsan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: lightScheme,
        scaffoldBackgroundColor: const Color(0xFFF5F6F8),
      ),
      darkTheme: ThemeData(
        colorScheme: darkScheme,
        scaffoldBackgroundColor: const Color(0xFF141820),
      ),
      themeMode: ThemeMode.system,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const HomeGate(),
    );
  }
}

/// Decide si mostrar la configuración inicial del servidor o directamente
/// la pantalla de Reparto (cuando ya hay una dirección guardada).
class HomeGate extends StatefulWidget {
  const HomeGate({super.key});

  @override
  State<HomeGate> createState() => _HomeGateState();
}

class _HomeGateState extends State<HomeGate> {
  bool _cargando = true;
  String? _serverUrl;
  String? _area;
  String _pin = '';
  Repartidor? _repartidor;

  @override
  void initState() {
    super.initState();
    _cargarPreferencias();
  }

  Future<void> _cargarPreferencias() async {
    String? url;
    try {
      final prefs = await SharedPreferences.getInstance();
      final guardada = prefs.getString(kPrefsServerUrl);
      if (guardada != null && guardada.trim().isNotEmpty) {
        url = PivalsanApi.normalizeBaseUrl(guardada);
      }
    } catch (_) {
      // Si falla el almacenamiento, se usará la dirección por defecto.
    }
    if ((url == null || url.isEmpty) && kDefaultServerUrl.trim().isNotEmpty) {
      url = PivalsanApi.normalizeBaseUrl(kDefaultServerUrl);
    }
    if (!mounted) return;
    setState(() {
      _serverUrl = (url != null && url.isNotEmpty) ? url : null;
      _cargando = false;
    });
  }

  Future<void> _guardarServidor(String url) async {
    final normalizada = PivalsanApi.normalizeBaseUrl(url);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(kPrefsServerUrl, normalizada);
    } catch (_) {
      // La app sigue funcionando durante esta sesión aunque no persista.
    }
    if (!mounted) return;
    setState(() {
      _serverUrl = normalizada;
      _area = null;
      _pin = '';
      _repartidor = null;
    });
  }

  Future<void> _guardarAcceso(
    String area,
    String pin,
    Repartidor? repartidor,
  ) async {
    if (!mounted) return;
    setState(() {
      _area = area;
      _pin = pin;
      _repartidor = repartidor;
    });
  }

  void _cambiarArea() {
    if (!mounted) return;
    setState(() {
      _area = null;
      _pin = '';
      _repartidor = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_serverUrl == null || _serverUrl!.isEmpty) {
      return ConfigScreen(
        initialUrl: '',
        allowBack: false,
        onSaved: _guardarServidor,
      );
    }
    if (_area == 'reparto') {
      return RepartoScreen(
        key: ValueKey('reparto-$_serverUrl-${_repartidor?.id ?? 0}'),
        serverUrl: _serverUrl!,
        repartidor: _repartidor,
        onServerChanged: _guardarServidor,
        onCambiarArea: _cambiarArea,
      );
    }
    if (_area == 'produccion') {
      return ProduccionScreen(
        key: ValueKey('produccion-$_serverUrl'),
        serverUrl: _serverUrl!,
        pin: _pin,
        onCambiarArea: _cambiarArea,
      );
    }
    return AccesoScreen(
      key: ValueKey('acceso-${_serverUrl!}'),
      serverUrl: _serverUrl!,
      onAcceso: _guardarAcceso,
      onServerChanged: _guardarServidor,
    );
  }
}
