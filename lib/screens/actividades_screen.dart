import 'package:flutter/material.dart';
import '../services/supabase_service.dart';

class ActividadesScreen extends StatefulWidget {
  const ActividadesScreen({super.key});

  @override
  ActividadesScreenState createState() => ActividadesScreenState();
}

class ActividadesScreenState extends State<ActividadesScreen> {
  final SupabaseService _service = SupabaseService();
  final TextEditingController actividadController = TextEditingController();

  late Future<List<Map<String, dynamic>>> _actividadesFuture;

  // Para selección de comisiones
  List<Map<String, dynamic>> allComisiones = [];
  String? selectedComisionId;

  // Para selección de usuarios
  List<Map<String, dynamic>> allUsuarios = [];
  String? selectedUsuarioId;

  @override
  void initState() {
    super.initState();
    _actividadesFuture = _fetchActividades();
    _fetchAllComisiones();
    _fetchAllUsuarios();
  }

  Future<void> _fetchAllComisiones() async {
    allComisiones = await _service.getComisiones();
    if (mounted) setState(() {});
  }

  Future<void> _fetchAllUsuarios() async {
    allUsuarios = await _service.getALLUsuarios();
    if (mounted) setState(() {});
  }

  Future<List<Map<String, dynamic>>> _fetchActividades() async {
    try {
      return await _service.getActividades();
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Error al cargar actividades: $e');
      }
      return [];
    }
  }

  void _addOrEditActividad({Map<String, dynamic>? actividad, String? id}) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        if (actividad != null) {
          actividadController.text = actividad['Actividades'] as String;
          selectedComisionId = actividad['IdComisiones'] as String?;
          selectedUsuarioId = actividad['IdUsuarios'] as String?;
        } else {
          actividadController.clear();
          selectedComisionId = null;
          selectedUsuarioId = null;
        }

        return StatefulBuilder(
          builder: (BuildContext dialogContext, StateSetter setDialogState) {
            return AlertDialog(
              title: Text(actividad == null ? 'Nueva Actividad' : 'Editar Actividad'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: actividadController,
                      decoration: const InputDecoration(
                        labelText: 'Actividad a realizar',
                        border: OutlineInputBorder(),
                        hintText: 'Describe la actividad que se debe realizar...',
                      ),
                      maxLines: 3,
                      minLines: 2,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: selectedComisionId,
                      decoration: const InputDecoration(
                        labelText: 'Comisión Asociada',
                        border: OutlineInputBorder(),
                      ),
                      hint: const Text('Selecciona una comisión'),
                      items: allComisiones.map((comision) {
                        return DropdownMenuItem<String>(
                          value: comision['IdComision'] as String,
                          child: Text(
                            '${comision['Titulo']} - ${comision['Descripcion']}',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedComisionId = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: selectedUsuarioId,
                      decoration: const InputDecoration(
                        labelText: 'Usuario Asignado',
                        border: OutlineInputBorder(),
                      ),
                      hint: const Text('Selecciona un usuario'),
                      items: allUsuarios.map((usuario) {
                        return DropdownMenuItem<String>(
                          value: usuario['IdUsuario'] as String,
                          child: Text(
                            '${usuario['Nombre']} ${usuario['Apellido']}',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedUsuarioId = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (actividadController.text.trim().isNotEmpty &&
                        selectedComisionId != null &&
                        selectedUsuarioId != null) {
                      final actividadData = {
                        'Actividades': actividadController.text.trim(),
                        'IdComisiones': selectedComisionId,
                        'IdUsuarios': selectedUsuarioId,
                      };
                      Navigator.pop(dialogContext);
                      _saveActividad(actividadData, id: id);
                    } else {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Por favor escribe la actividad, selecciona una comisión y un usuario'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _saveActividad(Map<String, dynamic> actividadData, {String? id}) async {
    try {
      bool success;
      if (id == null) {
        success = await _service.createActividad(actividadData);
      } else {
        success = await _service.updateActividad(id, actividadData);
      }
      if (success) {
        _showSuccessSnackBar(id == null ? 'Actividad creada' : 'Actividad actualizada');
        if (mounted) {
          setState(() {
            _actividadesFuture = _fetchActividades();
          });
        }
      }
    } catch (e) {
      _showErrorSnackBar('Error al guardar actividad: $e');
    }
  }

  void _deleteActividad(String id, String titulo) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Confirmar Eliminación'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('¿Estás seguro de eliminar esta actividad?'),
            const SizedBox(height: 8),
            Text(
              '"$titulo"',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              'ID: $id',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                final success = await _service.deleteActividad(id);
                if (success) {
                  _showSuccessSnackBar('Actividad eliminada');
                  if (mounted) {
                    setState(() {
                      _actividadesFuture = _fetchActividades();
                    });
                  }
                }
              } catch (e) {
                _showErrorSnackBar('Error al eliminar actividad: $e');
              }
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Actividades'),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _actividadesFuture = _fetchActividades();
              });
            },
            tooltip: 'Recargar actividades',
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _actividadesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.event, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No hay actividades registradas',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Presiona el botón + para agregar tu primera actividad',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          final actividades = snapshot.data!;
          return ListView.builder(
            itemCount: actividades.length,
            padding: const EdgeInsets.all(8.0),
            itemBuilder: (context, index) {
              final actividad = actividades[index];
              final id = actividad['IdActividad'] as String;
              final titulo = actividad['Actividades'] as String;

              final comision = actividad['comisiones'] as Map<String, dynamic>? ?? {};
              final comisionTitulo = comision['Titulo'] ?? 'Sin comisión';
              final comisionDescripcion = comision['Descripcion'] ?? 'N/A';

              final usuario = actividad['Usuarios'] as Map<String, dynamic>? ?? {};
              final usuarioNombre = usuario['Nombre'] ?? 'Sin';
              final usuarioApellido = usuario['Apellido'] ?? 'Asignar';
return Card(
  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
  elevation: 3,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  child: ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    title: Text(
      titulo,
      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    ),
    subtitle: Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Comisión: $comisionTitulo ($comisionDescripcion)',
            style: const TextStyle(fontSize: 9, color: Colors.grey),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            'Asignado a: $usuarioNombre $usuarioApellido',
            style: const TextStyle(fontSize: 9, color: Colors.black54, fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            'ID: $id',
            style: const TextStyle(fontSize: 8, color: Colors.grey),
          ),
        ],
      ),
    ),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
          tooltip: 'Editar',
          onPressed: () => _addOrEditActividad(actividad: actividad, id: id),
        ),
        IconButton(
          icon: const Icon(Icons.delete, color: Colors.red, size: 20),
          tooltip: 'Eliminar',
          onPressed: () => _deleteActividad(id, titulo),
        ),
      ],
    ),
  ),
);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addOrEditActividad(),
        backgroundColor: Colors.blue,
        tooltip: 'Agregar Nueva Actividad',
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}