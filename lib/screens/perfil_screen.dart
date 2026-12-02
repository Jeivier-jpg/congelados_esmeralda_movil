import 'package:flutter/material.dart';

import 'package:congelados_esmeralda_movil/models/estado_pedido.dart';
import 'package:congelados_esmeralda_movil/models/pedido.dart';
import 'package:congelados_esmeralda_movil/models/usuario.dart';
import 'package:congelados_esmeralda_movil/screens/login_screen.dart';
import 'package:congelados_esmeralda_movil/screens/mis_pedidos_screen.dart';
import 'package:congelados_esmeralda_movil/services/api_client.dart';
import 'package:congelados_esmeralda_movil/services/auth_service.dart';
import 'package:congelados_esmeralda_movil/services/pedido_service.dart';
import 'package:congelados_esmeralda_movil/widgets/barra_navegacion.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  static const _morado = Color(0xFF4B0082);
  static const _azul = Color(0xFF1E1E58);
  static const _gris = Color(0xFF928EB9);
  static const _claro = Color(0xFFE6E4F5);

  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _direccion = TextEditingController();
  bool _guardando = false;
  late Future<List<Pedido>> _pedidos = PedidoService.obtenerMisPedidos();

  Usuario? get _usuario => AuthService.usuarioActual;

  @override
  void initState() {
    super.initState();
    _llenarCampos();
  }

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    _direccion.dispose();
    super.dispose();
  }

  void _llenarCampos() {
    final u = _usuario;
    _nombre.text = u?.nombre ?? '';
    _telefono.text = u?.telefono ?? '';
    _direccion.text = u?.direccion ?? '';
  }

  Future<void> _recargar() async {
    try {
      await AuthService.refrescarUsuario();
    } catch (e) {
      _manejarError(e);
      return;
    }
    if (!mounted) return;
    final futuro = PedidoService.obtenerMisPedidos();
    setState(() {
      _llenarCampos();
      _pedidos = futuro;
    });
    try {
      await futuro;
    } catch (e) {
      debugPrint('Error al recargar pedidos en perfil: $e');
    }
  }

  void _avisar(String texto, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(texto),
        backgroundColor: error ? const Color(0xFF9B1C1C) : null,
      ));
  }

  void _manejarError(Object e) {
    if (!mounted) return;
    if (e is SesionExpiradaException) {
      _avisar(e.mensaje, error: true);
      AuthService.cerrarSesion().then((_) => _irALogin());
      return;
    }
    _avisar(e.toString().replaceFirst('Exception: ', ''), error: true);
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _guardando = true);
    try {
      await AuthService.actualizarPerfil(
        nombre: _nombre.text,
        telefono: _telefono.text,
        direccion: _direccion.text,
      );
      if (!mounted) return;
      _llenarCampos();
      _avisar('Tus datos se guardaron');
    } catch (e) {
      _manejarError(e);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _cambiarContrasena() async {
    final cambiada = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _CambiarContrasena(),
    );
    if (cambiada == true && mounted) _avisar('Tu contraseña se cambió');
  }

  Future<void> _cerrarSesion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Tu carrito se vaciará.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: _morado),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    await AuthService.cerrarSesion();
    _irALogin();
  }

  void _irALogin() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final u = _usuario;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text('Mi perfil',
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: _azul)),
      ),
      body: u == null
          ? Center(
              child: FilledButton(
                onPressed: _irALogin,
                style: FilledButton.styleFrom(backgroundColor: _morado),
                child: const Text('Iniciar sesión'),
              ),
            )
          : RefreshIndicator(
              onRefresh: _recargar,
              color: _morado,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  _encabezado(u),
                  const SizedBox(height: 12),
                  _resumenPedidos(),
                  const SizedBox(height: 20),
                  _titulo('Mis datos'),
                  _formulario(),
                  const SizedBox(height: 20),
                  _titulo('Cuenta'),
                  _opciones(),
                ],
              ),
            ),
      bottomNavigationBar: const BarraNavegacion(indiceActual: 4),
    );
  }

  Widget _encabezado(Usuario u) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _morado,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white,
            child: Text(u.iniciales,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: _morado)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 2),
                Text(u.correo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFFDCD6F0))),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(u.rolTexto,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _resumenPedidos() {
    return FutureBuilder<List<Pedido>>(
      future: _pedidos,
      builder: (context, snapshot) {
        final lista = snapshot.data ?? const <Pedido>[];
        final cargando = snapshot.connectionState != ConnectionState.done;
        String valor(int n) => cargando ? '…' : (snapshot.hasError ? '—' : '$n');
        final activos = lista.where((p) => p.estado.esActivo).length;
        final entregados =
            lista.where((p) => p.estado == EstadoPedido.entregado).length;

        Widget dato(String numero, String texto) => Expanded(
              child: Column(
                children: [
                  Text(numero,
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: _azul)),
                  const SizedBox(height: 2),
                  Text(texto,
                      style: const TextStyle(fontSize: 12, color: _gris)),
                ],
              ),
            );

        return GestureDetector(
          onTap: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const MisPedidosScreen())),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                dato(valor(lista.length), 'Pedidos'),
                Container(width: 1, height: 34, color: _claro),
                dato(valor(activos), 'Activos'),
                Container(width: 1, height: 34, color: _claro),
                dato(valor(entregados), 'Entregados'),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _titulo(String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 10, left: 4),
        child: Text(texto,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.bold, color: _azul)),
      );

  Widget _formulario() {
    InputDecoration decoracion(String texto, IconData icono) => InputDecoration(
          labelText: texto,
          prefixIcon: Icon(icono, color: _gris),
          filled: true,
          fillColor: const Color(0xFFF8F7FC),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _nombre,
              enabled: !_guardando,
              textCapitalization: TextCapitalization.words,
              decoration: decoracion('Nombre', Icons.person_outline),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Ingresa tu nombre' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _telefono,
              enabled: !_guardando,
              keyboardType: TextInputType.phone,
              decoration: decoracion('Teléfono', Icons.phone_outlined),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _direccion,
              enabled: !_guardando,
              maxLines: 2,
              minLines: 1,
              decoration:
                  decoracion('Dirección de entrega', Icons.location_on_outlined),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton(
                onPressed: _guardando ? null : _guardar,
                style: FilledButton.styleFrom(
                  backgroundColor: _morado,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: _guardando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('Guardar cambios',
                        style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _opciones() {
    Widget opcion(IconData icono, String texto, VoidCallback onTap,
            {Color color = _azul}) =>
        ListTile(
          leading: Icon(icono, color: color),
          title: Text(texto,
              style: TextStyle(fontWeight: FontWeight.w600, color: color)),
          trailing: const Icon(Icons.chevron_right, color: _gris),
          onTap: onTap,
        );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          opcion(Icons.receipt_long, 'Mis pedidos', () {
            Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const MisPedidosScreen()));
          }),
          const Divider(height: 1, color: _claro),
          opcion(Icons.lock_outline, 'Cambiar contraseña', _cambiarContrasena),
          const Divider(height: 1, color: _claro),
          opcion(Icons.logout, 'Cerrar sesión', _cerrarSesion,
              color: const Color(0xFF9B1C1C)),
        ],
      ),
    );
  }
}

class _CambiarContrasena extends StatefulWidget {
  const _CambiarContrasena();

  @override
  State<_CambiarContrasena> createState() => _CambiarContrasenaState();
}

class _CambiarContrasenaState extends State<_CambiarContrasena> {
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _confirmar = TextEditingController();
  bool _ocultar = true;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_enviando) return;
    if (_actual.text.isEmpty) {
      setState(() => _error = 'Ingresa tu contraseña actual');
      return;
    }
    if (_nueva.text.length < 6) {
      setState(() =>
          _error = 'La contraseña nueva debe tener al menos 6 caracteres');
      return;
    }
    if (_nueva.text != _confirmar.text) {
      setState(() => _error = 'Las contraseñas nuevas no coinciden');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await AuthService.cambiarContrasena(_actual.text, _nueva.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  InputDecoration _decoracion(String texto) => InputDecoration(
        labelText: texto,
        filled: true,
        fillColor: const Color(0xFFF8F7FC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        suffixIcon: IconButton(
          icon: Icon(_ocultar
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined),
          onPressed: () => setState(() => _ocultar = !_ocultar),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Cambiar contraseña',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E1E58))),
          const SizedBox(height: 16),
          TextField(
              controller: _actual,
              obscureText: _ocultar,
              decoration: _decoracion('Contraseña actual')),
          const SizedBox(height: 10),
          TextField(
              controller: _nueva,
              obscureText: _ocultar,
              decoration: _decoracion('Contraseña nueva')),
          const SizedBox(height: 10),
          TextField(
              controller: _confirmar,
              obscureText: _ocultar,
              onSubmitted: (_) => _enviar(),
              decoration: _decoracion('Repite la contraseña nueva')),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!,
                style: const TextStyle(fontSize: 12, color: Color(0xFFD64545))),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _enviando ? null : _enviar,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF4B0082),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: _enviando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Cambiar contraseña',
                      style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
