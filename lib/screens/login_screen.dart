import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  LoginScreenState createState() => LoginScreenState();
}

class LoginScreenState extends State<LoginScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _login() async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Por favor completa todos los campos';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Cambio principal: signInWithPassword ya no devuelve un objeto `response`.
       await _supabase.auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      // El usuario se considera logueado si _supabase.auth.currentUser no es nulo.
      if (_supabase.auth.currentUser == null) {
        throw const AuthException('Credenciales inválidas');
      }

      debugPrint('Usuario logueado: ${_supabase.auth.currentUser!.email}');

      // ==============================================================
      // 3. NUEVO: VERIFICACIÓN DE PERFIL 'ACTIVO' EN TABLA 'USUARIOS'
      // ==============================================================
      
      // Obtenemos el ID del usuario que se acaba de loguear
      final userId = _supabase.auth.currentUser!.id;

      // Consultamos la tabla 'Usuarios' (pública)
      final userData = await _supabase
          .from('Usuarios')
          .select('Activo') // Solo necesitamos saber si está activo
          .eq('IdUsuario', userId) // Asumiendo que IdUsuario == auth.users.id
          .maybeSingle(); // .maybeSingle() devuelve null si no lo encuentra, sin lanzar error

      // 4. LÓGICA DE DECISIÓN
      if (userData != null && (userData['Activo'] == true)) {
        // PERMITIDO: El usuario existe en la tabla Y está activo
        if (mounted) {
          emailController.clear();
          passwordController.clear();
          Navigator.pushReplacementNamed(context, '/home');
        }
      } else {
        // DENEGADO: El usuario no está activo o no se encontró en la tabla 'Usuarios'
        
        // Lo deslogueamos de Supabase Auth
        await _supabase.auth.signOut(); 
        
        // Creamos un mensaje de error específico
        final errorMsg = (userData == null)
            ? 'Perfil de usuario no encontrado. Contacta al administrador.'
            : 'Tu cuenta ha sido desactivada. Contacta al administrador.';

        // Lanzamos una AuthException para que sea atrapada por el bloque 'catch'
        throw AuthException(errorMsg);
      }
      // ==============================================================
      // FIN DE LA VERIFICACIÓN
      // ==============================================================
      
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (error) {
      String errorMsg = 'Error de conexión. Inténtalo de nuevo.';
      if (mounted) {
        setState(() {
          _errorMessage = errorMsg;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF2196F3),
              Color(0xFF21CBF3),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo y título
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // 🔥 MODIFICACIÓN 2: Reemplazado Icon por Image.asset
                        ClipRRect( // Para redondear las esquinas de la imagen
                          borderRadius: BorderRadius.circular(12.0),
                          child: Image.asset(
                            'assets/dif.jpg', // ¡Asegúrate que 'dif.jpg' esté en tu carpeta 'assets'!
                            height: 200, // Ajusta el tamaño como necesites
                            fit: BoxFit.cover,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                // Formulario de login
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Email
                      TextField(
                        controller: emailController,
                        enabled: !_isLoading,
                        decoration: InputDecoration(
                          labelText: 'Correo Electrónico',
                          prefixIcon: const Icon(Icons.email, color: Colors.blue),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.blue, width: 2),
                          ),
                          errorText: _errorMessage != null && emailController.text.isEmpty
                              ? _errorMessage
                              : null,
                        ),
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 16),
                      // Contraseña
                      TextField(
                        controller: passwordController,
                        enabled: !_isLoading,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Contraseña',
                          prefixIcon: const Icon(Icons.lock, color: Colors.blue),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.blue, width: 2),
                          ),
                          errorText: _errorMessage != null && passwordController.text.isEmpty
                              ? _errorMessage
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Error global
                      if (_errorMessage != null &&
                          (emailController.text.isNotEmpty || passwordController.text.isNotEmpty))
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline, color: Colors.red, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 24),
                      // Botón de login
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _login,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: _isLoading ? 0 : 4,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Ingresar',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Footer
                Column(
                  children: [
                    Text(
                      'Sistema de Gestión SDIF Purísima del Rincón',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Versión 1.0.0',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}