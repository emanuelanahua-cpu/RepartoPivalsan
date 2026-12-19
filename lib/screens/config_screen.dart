import 'package:material_ui/material_ui.dart';

import '../api/pivalsan_api.dart';
import '../main.dart' show kBrandBrown, kBrandGreen;

/// Pantalla de configuración de la dirección de la computadora que tiene
/// encendido el sistema Panadería Pivalsan.
class ConfigScreen extends StatefulWidget {
  const ConfigScreen({
    super.key,
    required this.initialUrl,
    required this.allowBack,
    this.onSaved,
  });

  final String initialUrl;
  final bool allowBack;
  final Future<void> Function(String url)? onSaved;

  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  late final TextEditingController _urlCtrl;
  bool _probando = false;
  String? _error;
  String? _estado;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.initialUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _probar() async {
    FocusScope.of(context).unfocus();
    final url = PivalsanApi.normalizeBaseUrl(_urlCtrl.text);
    final uri = Uri.tryParse(url);
    if (url.isEmpty ||
        uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      setState(() {
        _error =
            'Escribe una dirección válida, por ejemplo http://192.168.1.50:3000 o https://reparto.ejemplo.com';
        _estado = null;
      });
      return;
    }

    _urlCtrl.text = url;
    setState(() {
      _probando = true;
      _error = null;
      _estado = 'Conectando con la panadería…';
    });

    try {
      final ok = await PivalsanApi(url).checkHealth();
      if (!mounted) return;
      if (!ok) {
        setState(() {
          _error =
              'El servidor respondió, pero la base de datos no está disponible. Revisa la computadora.';
          _estado = null;
        });
        return;
      }
      if (widget.allowBack) {
        Navigator.of(context).pop(url);
        return;
      }
      if (widget.onSaved != null) {
        await widget.onSaved!(url);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _estado = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error =
            'No se pudo conectar. Verifica que el sistema esté encendido en la empresa y que la dirección sea accesible desde Internet o desde tu red local.';
        _estado = null;
      });
    } finally {
      if (mounted) {
        setState(() {
          _probando = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF1E2532) : Colors.white;
    final line = dark ? const Color(0xFF2C3647) : const Color(0xFFE2E7EF);
    final textMuted = dark ? const Color(0xFF9AA6B8) : const Color(0xFF737B89);
    final textStrong = dark ? const Color(0xFFE7EBF2) : const Color(0xFF202632);

    return Scaffold(
      appBar: widget.allowBack
          ? AppBar(
              title: const Text('Servidor'),
              backgroundColor: surface,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
            )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: kBrandBrown,
                          borderRadius: BorderRadius.circular(19),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x22AC6B32),
                              blurRadius: 14,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.local_shipping_rounded,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Reparto Pivalsan',
                              style: TextStyle(
                                fontSize: 27,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                color: dark
                                    ? Colors.white
                                    : const Color(0xFF7A3F1D),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Panadería Pivalsan · Pedidos y entregas',
                              style: TextStyle(fontSize: 12.5, color: textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Actualiza entregas y cobros desde el celular.',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: textStrong,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        _Paso(
                          numero: '1',
                          texto:
                              'En la computadora abre Panadería Pivalsan con el icono del Escritorio.',
                        ),
                        SizedBox(height: 11),
                        _Paso(
                          numero: '2',
                          texto:
                              'Entra a la pestaña Reparto y copia la dirección que aparece para el celular: la local si estás en la empresa o la pública si estás fuera.',
                        ),
                        SizedBox(height: 11),
                        _Paso(
                          numero: '3',
                          texto:
                              'Escribe esa dirección aquí y toca Probar conexión y entrar. Funciona con Wi-Fi o con datos móviles.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'DIRECCIÓN DEL SERVIDOR',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: textMuted,
                    ),
                  ),
                  const SizedBox(height: 7),
                  TextField(
                    controller: _urlCtrl,
                    enabled: !_probando,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.go,
                    autocorrect: false,
                    enableSuggestions: false,
                    onSubmitted: (_) => _probar(),
                    style: TextStyle(fontSize: 16, color: textStrong),
                    decoration: InputDecoration(
                      hintText: 'http://192.168.1.50:3000 o https://…',
                      hintStyle: TextStyle(
                        color: dark
                            ? const Color(0xFF7D899B)
                            : const Color(0xFF9AA3B2),
                      ),
                      prefixIcon: Icon(Icons.dns_rounded, color: textMuted),
                      filled: true,
                      fillColor: dark
                          ? const Color(0xFF151B24)
                          : const Color(0xFFFBFCFD),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: line),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: line),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Color(0xFF82B9FF),
                          width: 1.6,
                        ),
                      ),
                    ),
                  ),
                  if (_estado != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _estado!,
                      style: TextStyle(fontSize: 13, color: textMuted),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: dark
                            ? const Color(0xFF4A2C33)
                            : const Color(0xFFFFEBEB),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: dark
                              ? const Color(0xFF70404A)
                              : const Color(0xFFF5D5D5),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 20,
                            color: dark
                                ? const Color(0xFFFFC1CA)
                                : const Color(0xFFB23A3A),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              _error!,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                color: dark
                                    ? const Color(0xFFFFC1CA)
                                    : const Color(0xFFB23A3A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: _probando ? null : _probar,
                      style: FilledButton.styleFrom(
                        backgroundColor: kBrandGreen,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: kBrandGreen.withValues(
                          alpha: 0.65,
                        ),
                        disabledForegroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _probando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.cloud_rounded),
                      label: Text(
                        _probando
                            ? 'Conectando…'
                            : 'Probar conexión y entrar',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Funciona con Wi-Fi, datos móviles o cualquier conexión a Internet: '
                    'no hace falta estar en la misma red de la empresa. Solo necesita '
                    'una dirección accesible del servidor (por ejemplo, la dirección '
                    'pública de un túnel seguro como Cloudflare Tunnel o Tailscale). '
                    'Si estás en la empresa y no conecta, revisa que el Firewall de '
                    'Windows permita Node.js (puerto 3000) en redes privadas.',
                    style: TextStyle(fontSize: 12, height: 1.5, color: textMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({required this.numero, required this.texto});

  final String numero;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final textColor = dark ? const Color(0xFFE2E7F0) : const Color(0xFF3D4859);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF2A3443) : const Color(0xFFF1E5D8),
            shape: BoxShape.circle,
          ),
          child: Text(
            numero,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF9A622F),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              texto,
              style: TextStyle(fontSize: 13.5, height: 1.45, color: textColor),
            ),
          ),
        ),
      ],
    );
  }
}
