import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

// Screens
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/comisiones_screen.dart';
import 'screens/actividades_screen.dart';
import 'screens/usuarios_screen.dart';
import 'screens/beneficiarios_screen.dart';
import 'screens/evidencias_screen.dart';
 
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar Supabase
  await Supabase.initialize(
    url: 'https://deofemafnlyielidhslb.supabase.co', // <- Revisa en Settings > API > Project URL
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRlb2ZlbWFmbmx5aWVsaWRoc2xiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTgyMzU4MTksImV4cCI6MjA3MzgxMTgxOX0.0MhwGxO7hm79ekvSmetFi-rOLCWedCZeVYJ1fr472qE',
  );

  // Inicializar localización para fechas en español
  // Es mejor usar 'es' para que Flutter encuentre una delegación por defecto si no existe 'es_MX'
  await initializeDateFormatting('es', null);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Agenda SDIF Purísima',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        // Configuración adicional: Color Scheme para Material 3
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      // Configuración de localización
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        // Usar 'es' para soporte amplio
        Locale('es'), 
        Locale('en'),
      ],

     // **CORRECCIÓN CLAVE:** Usar un `initialRoute` dinámico
      // o un widget que redirija si el usuario ya está autenticado.
      initialRoute: Supabase.instance.client.auth.currentUser == null ? '/login' : '/home',
      
      routes: {
        '/login': (context) => const LoginScreen(),
        // Se puede usar un widget de redirección aquí, pero para un 
        // ejemplo simple, mantenemos los widgets directos.
        '/home': (context) => const HomeScreen(), 
        '/comisiones': (context) => const ComisionesScreen(),
        '/actividades': (context) => const ActividadesScreen(),
        '/usuarios': (context) => const UsuariosScreen(),
        '/beneficiarios': (context) => const BeneficiariosScreen(),
        '/evidencias': (context) => const EvidenciasScreen(),
      },
    );
  }
}