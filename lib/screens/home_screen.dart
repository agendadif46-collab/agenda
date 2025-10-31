
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'comisiones_screen.dart';
import 'actividades_screen.dart';
import 'usuarios_screen.dart';
import 'beneficiarios_screen.dart';
import 'evidencias_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();

  final SupabaseService _service = SupabaseService();
  Map<DateTime, List<Map<String, dynamic>>> _events = {};

  String? _userRole; // Rol del usuario actual

  @override
  void initState() {
    super.initState();
    _loadUserRole(); // Cargar el rol del usuario
    _loadEvents();
  }

  // Función para cargar el rol del usuario actual
  Future<void> _loadUserRole() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId != null) {
final userData = await _service.getUsuarioById(userId);
if (userData != null) {
  if (mounted) {
    setState(() {
      _userRole = userData['Rol'] as String?;
    });
  }
}
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar rol: $e')),
        );
      }
    }
  }

  // Función para cargar los eventos (Comisiones)
  Future<void> _loadEvents() async {
    try {
      final commissions = await _service.getComisiones();
      final Map<DateTime, List<Map<String, dynamic>>> tempEvents = {};

      for (var com in commissions) {
        final startStr = com['Fecha_Inicio'] as String?;
        
        if (startStr == null) continue;

        DateTime? start = DateTime.tryParse(startStr);
        
        if (start == null) continue;

        // Normalizar a UTC para la llave del mapa (solo el día de inicio)
        final startDateKey = DateTime.utc(start.year, start.month, start.day);

        // Agregamos la comisión solo al día de inicio
        tempEvents.putIfAbsent(startDateKey, () => []);
        tempEvents[startDateKey]!.add(com);
      }

      if (mounted) {
        setState(() {
          _events = tempEvents;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar comisiones: $e')),
        );
      }
    }
  }
  
  // Función para parsear el color hexadecimal con manejo de errores
  Color _parseColor(String? colorHex) {
    try {
      if (colorHex == null || colorHex.isEmpty) return Colors.blue;
      // Remueve '#' y '0x'
      String hex = colorHex.replaceFirst('#', '').replaceFirst('0x', '');
      // Si el formato es RGB (6 caracteres), asume FF al inicio para opacidad completa
      if (hex.length == 6) hex = 'FF$hex';
      // Convierte la cadena hexadecimal (ARGB) a entero
      return Color(int.parse(hex, radix: 16));
    } catch (_) {
      // Retorna azul por defecto en caso de error
      return Colors.blue;
    }
  }

  // Función para obtener los eventos del día seleccionado
  List<Map<String, dynamic>> _getEventsForDay(DateTime day) {
    // Normaliza el día seleccionado a UTC para buscar en el mapa de eventos
    final normalizedDay = DateTime.utc(day.year, day.month, day.day);
    return _events[normalizedDay] ?? [];
  }

  // Función para cerrar sesión
  Future<void> _signOut() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Obtiene los eventos para el día seleccionado
    final selectedDayEvents = _getEventsForDay(_selectedDay);

    // Filtrar items del drawer basado en rol
    List<Widget> drawerItems = [
      const DrawerHeader(
        decoration: BoxDecoration(
          color: Colors.blue,
        ),
        child: Text(
          'Menú',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
          ),
        ),
      ),
    ];

    if (_userRole != null) {
      // Siempre mostrar comisiones y actividades para todos los roles
      drawerItems.addAll([
        ListTile(
          leading: const Icon(Icons.group_work),
          title: const Text('Comisiones de Trabajo'),
          onTap: () {
            Navigator.pushNamed(context, '/comisiones');
          },
        ),
        ListTile(
          leading: const Icon(Icons.event),
          title: const Text('Actividades'),
          onTap: () {
            Navigator.pushNamed(context, '/actividades');
          },
        ),
      ]);

      // Para Usuario y Administrador: agregar beneficiarios y evidencias
      if (_userRole == 'Usuario' || _userRole == 'Administrador') {
        drawerItems.addAll([
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Beneficiarios'),
            onTap: () {
              Navigator.pushNamed(context, '/beneficiarios');
            },
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Evidencias'),
            onTap: () {
              Navigator.pushNamed(context, '/evidencias');
            },
          ),
        ]);
      }

      // Solo para Administrador: agregar usuarios
      if (_userRole == 'Administrador') {
        drawerItems.add(
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('Usuarios'),
            onTap: () {
              Navigator.pushNamed(context, '/usuarios');
            },
          ),
        );
      }
    }

    // Siempre agregar logout
    drawerItems.add(
      ListTile(
        leading: const Icon(Icons.exit_to_app),
        title: const Text('Cerrar Sesión'),
        onTap: _signOut,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('SDIF Purísima del Rincón'),
        centerTitle: true,
        actions: [
          if (_userRole == 'Usuario' || _userRole == 'Administrador')
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // Asegúrate de que CustomSearchDelegate esté definido si usas esta línea
              showSearch(context: context, delegate: CustomSearchDelegate(userRole: _userRole));
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadEvents,
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: drawerItems,
        ),
      ),
      body: Column(
        children: [
          TableCalendar(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            eventLoader: _getEventsForDay,
            calendarFormat: CalendarFormat.month,
            startingDayOfWeek: StartingDayOfWeek.monday,
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
            locale: 'es_MX',
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, day, events) {
                if (events.isNotEmpty) {
                  return Positioned(
                    right: 1,
                    bottom: 1,
                    child: Row(
                      // Muestra un marcador con el color vibrante por cada comisión en el día
                      children: events.map((event) {
                        final eventMap = event as Map<String, dynamic>;
                        final colorHex = eventMap['Color'] as String?;
                        final color = _parseColor(colorHex);
                        return Container(
                          width: 6.0,
                          height: 6.0,
                          margin: const EdgeInsets.symmetric(horizontal: 0.5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color, // Color completo (vibrante)
                          ),
                        );
                      }).toList(),
                    ),
                  );
                }
                return null;
              },
            ),
          ),
          
          Expanded(
            child: selectedDayEvents.isEmpty
                ? const Center(child: Text('No hay comisiones en esta fecha'))
                : ListView.builder(
                    itemCount: selectedDayEvents.length,
                    itemBuilder: (context, index) {
                      final event = selectedDayEvents[index];
                      final colorHex = (event['Color'] as String?) ?? '#0000FF';
                      final color = _parseColor(colorHex);
                      
                      return Card(
                        margin: const EdgeInsets.all(8.0),
                        // Usa un color de fondo pastel (0.2 de opacidad)
                        color: color.withOpacity(0.2), 
                        child: ListTile(
                          // Usa el color vibrante en el título para un mejor contraste
                          title: Text(
                            (event['Titulo'] as String?) ?? 'Sin título',
                            style: TextStyle(fontWeight: FontWeight.bold, color: color),
                          ),
                          subtitle: Text((event['Descripcion'] as String?) ?? 'Sin descripción'),
                          trailing: Text(
                            (event['Estado'] as String?) ?? 'N/A',
                            style: TextStyle(color: color, fontWeight: FontWeight.w600),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}


// ====================================================================
// 🔥 CLASE CUSTOMSEARCHDELEGATE MODIFICADA
// ====================================================================

class CustomSearchDelegate extends SearchDelegate {
  final SupabaseService _service = SupabaseService();
  final String? userRole;
  DateTime? _selectedFilterDate;

  CustomSearchDelegate({this.userRole});

  @override
  String get searchFieldLabel =>
      'Buscar por nombre, CURP o fecha (ej: 2025-10-28)';

  @override
  List<Widget>? buildActions(BuildContext context) => [
        // Botón de calendario
        IconButton(
          icon: Icon(
            Icons.calendar_today,
            color: _selectedFilterDate != null
                ? Theme.of(context).colorScheme.primary
                : Colors.grey,
          ),
          onPressed: () async {
            final DateTime? picked = await showDatePicker(
              context: context,
              initialDate: _selectedFilterDate ?? DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime(2030),
              locale: const Locale('es', 'MX'),
            );

            if (picked != null) {
              _selectedFilterDate = picked;

              // Mostramos la fecha seleccionada en el campo de búsqueda
              query =
                  '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';

              showResults(context);
            } else if (_selectedFilterDate != null) {
              _selectedFilterDate = null;
              query = '';
              showResults(context);
            }
          },
        ),

        // Botón limpiar
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () {
            query = '';
            _selectedFilterDate = null;
            showSuggestions(context);
          },
        ),
      ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => close(context, null),
      );

  @override
  Widget buildResults(BuildContext context) => buildSuggestions(context);

  @override
  Widget buildSuggestions(BuildContext context) {
    DateTime? parsedDate;

    // Intentamos detectar si el texto escrito es una fecha válida
    try {
      parsedDate = DateTime.tryParse(query);
    } catch (_) {
      parsedDate = null;
    }

    if (parsedDate != null) {
      _selectedFilterDate = parsedDate;
      return _buildResultsWidget(context, parsedDate, isDateSearch: true);
    }

    if (query.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 64, color: Colors.grey),
            SizedBox(height: 8),
            Text('Busca por nombre, CURP o usa el filtro de fecha 📅'),
          ],
        ),
      );
    }

    if (query.length < 2) {
      return const Center(
        child: Text('Escribe al menos 2 letras para buscar...'),
      );
    }

    return _buildResultsWidget(context, query);
  }

  Widget _buildResultsWidget(BuildContext context, dynamic term,
      {bool isDateSearch = false}) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _buscarEnSupabase(term, isDateSearch: isDateSearch),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final results = snapshot.data ?? [];

        if (results.isEmpty) {
          return Center(
            child: Text(
              isDateSearch
                  ? 'No se encontraron resultados para la fecha seleccionada.'
                  : 'No se encontraron resultados para "$query"',
            ),
          );
        }

        return ListView.builder(
          itemCount: results.length,
          itemBuilder: (context, index) {
            final item = results[index];
            return ListTile(
              leading: Icon(_getIconByType(item['type'])),
              title: Text(item['title'] ?? 'Sin título'),
              subtitle: Text(item['subtitle'] ?? ''),
              onTap: () {
                close(context, null);
                _navegarSegunTipo(context, item['type']);
              },
            );
          },
        );
      },
    );
  }

  IconData _getIconByType(String? type) {
    switch (type) {
      case 'comision':
        return Icons.group_work;
      case 'actividad':
        return Icons.event;
      case 'beneficiario':
        return Icons.person;
      case 'evidencia':
        return Icons.camera_alt;
      case 'usuario':
        return Icons.people;
      case 'apoyo':
        return Icons.volunteer_activism;
      default:
        return Icons.search;
    }
  }

  void _navegarSegunTipo(BuildContext context, String? tipo) {
    switch (tipo) {
      case 'comision':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ComisionesScreen()),
        );
        break;
      case 'actividad':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ActividadesScreen()),
        );
        break;
      case 'beneficiario':
      case 'apoyo':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const BeneficiariosScreen()),
        );
        break;
      case 'evidencia':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const EvidenciasScreen()),
        );
        break;
      case 'usuario':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const UsuariosScreen()),
        );
        break;
    }
  }

  Future<List<Map<String, dynamic>>> _buscarEnSupabase(dynamic term,
      {bool isDateSearch = false}) async {
    List<Map<String, dynamic>> results;

    if (isDateSearch && term is DateTime) {
      results = await _service.searchGlobal(null, searchDate: term);
    } else if (term is String) {
      results = await _service.searchGlobal(term, searchDate: null);
    } else {
      return [];
    }

    final filteredResults = (userRole == 'Administrador')
        ? results
        : results
            .where((e) => (e['tipo']?.toLowerCase() ?? '') != 'usuario')
            .toList();

    return filteredResults.map((e) {
      return {
        'title': e['titulo'] ?? 'Sin título',
        'subtitle': e['detalle'] ?? '',
        'type': e['tipo']?.toLowerCase() ?? 'desconocido',
      };
    }).toList();
  }
}