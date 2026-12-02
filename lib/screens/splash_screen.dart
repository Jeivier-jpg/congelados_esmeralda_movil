import 'package:flutter/material.dart';
import 'package:congelados_esmeralda_movil/services/auth_service.dart';
import 'package:congelados_esmeralda_movil/screens/home_screen.dart';
import 'package:congelados_esmeralda_movil/screens/login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _arrancar();
  }

  Future<void> _arrancar() async {
    final resultados = await Future.wait([
      AuthService.restaurarSesion(),
      Future.delayed(const Duration(milliseconds: 1500), () => true),
    ]);
    if (!mounted) return;
    final Widget destino =
        resultados.first ? const HomeScreen() : const LoginScreen();
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => destino));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF4B0082),
      body: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.ac_unit,
                      size: 38, color: Color(0xFF4B0082)),
                ),
                const SizedBox(height: 16),
                const Text('Congelados Esmeralda',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
