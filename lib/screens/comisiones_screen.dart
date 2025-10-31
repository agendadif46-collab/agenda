import 'package:flutter/material.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';

class ComisionesScreen extends StatefulWidget {
  const ComisionesScreen({super.key});

  @override
  ComisionesScreenState createState() => ComisionesScreenState();
}

class ComisionesScreenState extends State<ComisionesScreen> {
  final SupabaseService _service = SupabaseService();

  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  late Color selectedColor;
  DateTime? startDate;
  DateTime? endDate;
  late String selectedStatus;

  Set<String> selectedUserIds = {};
  List<Map<String, dynamic>> allUsers = [];

  late Future<List<Map<String, dynamic>>> _comisionesFuture;

  @override
  void initState() {
    super.initState();
    selectedColor = Colors.blue;
    selectedStatus = 'En progreso';
    _comisionesFuture = _fetchComisiones();
    _fetchAllUsers();
  }

  Future<void> _fetchAllUsers() async {
    allUsers = await _service.getUsuarios();
    if (mounted) setState(() {});
  }

  Future<List<Map<String, dynamic>>> _fetchComisiones() async {
    try {
      return await _service.getComisiones();
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Error al cargar comisiones: $e');
      }
      return [];
    }
  }

  Color parseColor(String? colorHex) {
    try {
      if (colorHex == null || colorHex.isEmpty) return Colors.blue;
      String hex = colorHex.replaceFirst('#', '').replaceFirst('0x', '');
      if (hex.length == 6) hex = 'FF$hex';
      return Color(int.parse('0x$hex', radix: 16));
    } catch (_) {
      return Colors.blue;
    }
  }

  String getUserNamesFromIds(String userIdsStr) {
    if (userIdsStr.isEmpty) return 'Sin usuarios';
    final ids = userIdsStr.split(',');
    final names = ids.map((id) {
      final user = allUsers.firstWhere(
        (u) => u['IdUsuario'] == id,
        orElse: () => {'Nombre': 'Desconocido', 'Apellido': ''},
      );
      return '${user['Nombre']} ${user['Apellido']}';
    }).toList();
    return names.join(', ');
  }

  Future<void> _addOrEditComision({Map<String, dynamic>? comision, String? id}) async {
    if (comision == null) {
      titleController.clear();
      descriptionController.clear();
      selectedUserIds.clear();
      selectedColor = Colors.blue;
      startDate = null;
      endDate = null;
      selectedStatus = 'En progreso';
    } else {
      titleController.text = comision['Titulo'] ?? '';
      descriptionController.text = comision['Descripcion'] ?? '';
      selectedColor = parseColor(comision['Color'] as String?);
      startDate = comision['Fecha_Inicio'] != null
          ? DateTime.tryParse(comision['Fecha_Inicio'] as String)
          : null;
      endDate = comision['Fecha_Fin'] != null
          ? DateTime.tryParse(comision['Fecha_Fin'] as String)
          : null;
      selectedStatus = comision['Estado'] ?? 'En progreso';
      final usersStr = comision['Usuarios_Asignados'] as String? ?? '';
      selectedUserIds = usersStr.isNotEmpty ? usersStr.split(',').toSet() : {};
    }

    await showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext dialogContext, StateSetter setDialogState) {
            return AlertDialog(
              title: Text(comision == null ? 'Nueva Comisión' : 'Editar Comisión'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Título',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 10),
                    ListTile(
                      title: const Text('Usuarios Asignados'),
                      subtitle: Text(
                        selectedUserIds.isEmpty
                            ? 'Ninguno seleccionado'
                            : '${selectedUserIds.length} seleccionado(s)',
                      ),
                      trailing: const Icon(Icons.people),
                      onTap: () async {
                        await _showUserSelectionDialog(setDialogState);
                      },
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: selectedColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: selectedColor.withOpacity(0.3)),
                      ),
                      child: Column(
                        children: [
                          const Text('Color de la comisión'),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () async {
                              final Color? pickedColor = await showColorPickerDialog(
                                dialogContext,
                                selectedColor,
                                title: const Text('Seleccionar Color'),
                              );
                              if (pickedColor != null && dialogContext.mounted) {
                                setDialogState(() {
                                  selectedColor = pickedColor;
                                });
                              }
                            },
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: selectedColor,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.grey),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      title: const Text('Fecha de Inicio'),
                      subtitle: Text(
                        startDate == null
                            ? 'No seleccionada'
                            : DateFormat('dd/MM/yyyy').format(startDate!),
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: startDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            startDate = picked;
                          });
                        }
                      },
                    ),
                    ListTile(
                      title: const Text('Fecha de Fin'),
                      subtitle: Text(
                        endDate == null
                            ? 'No seleccionada'
                            : DateFormat('dd/MM/yyyy').format(endDate!),
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: endDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            endDate = picked;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Estado',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'En progreso', child: Text('En progreso')),
                        DropdownMenuItem(value: 'Pausada', child: Text('Pausada')),
                        DropdownMenuItem(value: 'Terminada', child: Text('Terminada')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedStatus = value;
                          });
                        }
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
                  onPressed: () async {
                    if (titleController.text.trim().isNotEmpty &&
                        startDate != null &&
                        endDate != null &&
                        startDate!.isBefore(endDate!)) {
                      Navigator.pop(dialogContext);
                      await _saveComision(id: id);
                    } else {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Por favor completa todos los campos y verifica que la fecha de inicio sea anterior a la fecha de fin',
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showUserSelectionDialog(StateSetter setDialogState) async {
    if (allUsers.isEmpty) {
      await _fetchAllUsers();
    }

    showDialog(
      context: context,
      builder: (BuildContext selectContext) {
        return StatefulBuilder(
          builder: (selectContext, setSelectState) {
            return AlertDialog(
              title: const Text('Seleccionar Usuarios'),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: allUsers.length,
                  itemBuilder: (context, index) {
                    final user = allUsers[index];
                    final userId = user['IdUsuario'] as String;
                    final fullName =
                        '${user['Nombre'] ?? ''} ${user['Apellido'] ?? ''} (${user['Correo'] ?? ''})';
                    return CheckboxListTile(
                      title: Text(fullName),
                      value: selectedUserIds.contains(userId),
                      onChanged: (bool? value) {
                        setSelectState(() {
                          if (value == true) {
                            selectedUserIds.add(userId);
                          } else {
                            selectedUserIds.remove(userId);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(selectContext),
                  child: const Text('Cerrar'),
                ),
              ],
            );
          },
        );
      },
    ).then((_) {
      setDialogState(() {});
    });
  }

  Future<void> _saveComision({String? id}) async {
    final comisionData = {
      'Titulo': titleController.text.trim(),
      'Descripcion': descriptionController.text.trim(),
      'Usuarios_Asignados': selectedUserIds.join(','),
      'Color': '#${selectedColor.value.toRadixString(16).padLeft(8, '0').substring(2)}',
      'Fecha_Inicio': DateFormat('yyyy-MM-dd').format(startDate!),
      'Fecha_Fin': DateFormat('yyyy-MM-dd').format(endDate!),
      'Estado': selectedStatus,
    };

    try {
      bool success;
      if (id == null) {
        success = await _service.createComision(comisionData);
      } else {
        success = await _service.updateComision(id, comisionData);
      }

      if (success) {
        _showSuccessSnackBar(
          id == null ? 'Comisión creada correctamente' : 'Comisión actualizada correctamente',
        );
        if (mounted) {
          setState(() {
            _comisionesFuture = _fetchComisiones();
          });
        }
      } else {
        throw Exception('Operación fallida');
      }
    } catch (e) {
      _showErrorSnackBar('Error al guardar comisión: $e');
    }
  }

  Future<void> _deleteComision(String id) async {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Confirmar Eliminación'),
        content: const Text(
          '¿Estás seguro de eliminar esta comisión?\n\nEsta acción no se puede deshacer.',
          style: TextStyle(height: 1.5),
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
                final success = await _service.deleteComision(id);
                if (success) {
                  _showSuccessSnackBar('Comisión eliminada correctamente');
                  if (mounted) {
                    setState(() {
                      _comisionesFuture = _fetchComisiones();
                    });
                  }
                } else {
                  throw Exception('Eliminación fallida');
                }
              } catch (e) {
                _showErrorSnackBar('Error al eliminar comisión: $e');
              }
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  void _showSuccessSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green),
      );
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'En progreso':
        return Colors.orange;
      case 'Pausada':
        return Colors.grey;
      case 'Terminada':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Comisiones de Trabajo'),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _comisionesFuture = _fetchComisiones();
              });
            },
            tooltip: 'Recargar comisiones',
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _comisionesFuture,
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
                    Icon(Icons.work, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No hay comisiones registradas',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Presiona el botón + para crear tu primera comisión de trabajo',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          final comisiones = snapshot.data!;
          return ListView.builder(
            itemCount: comisiones.length,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            itemBuilder: (context, index) {
              final comision = comisiones[index];
              final id = comision['IdComision'] as String;
              final color = parseColor(comision['Color'] as String?);
              final statusColor = _getStatusColor(comision['Estado'] as String? ?? '');
              final startDateStr = comision['Fecha_Inicio'] as String? ?? '';
              final endDateStr = comision['Fecha_Fin'] as String? ?? '';
              final startDate = DateTime.tryParse(startDateStr);
              final endDate = DateTime.tryParse(endDateStr);
              final userNames = getUserNamesFromIds(comision['Usuarios_Asignados'] as String? ?? '');

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4.0),
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Container(
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withOpacity(0.3)),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    title: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                comision['Titulo'] as String? ?? '',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  color: color,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                comision['Descripcion'] as String? ?? '',
                                style: const TextStyle(fontSize: 10),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              // Usuarios
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Icon(Icons.people, size: 16, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(
                                   userNames,
                                   style: const TextStyle(fontSize: 10),
                                   ),
                                 ],
                               ),
                              const SizedBox(height: 4),
                              // Estado
                              Row(
                                children: [
                                  Icon(Icons.schedule, size: 16, color: statusColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    comision['Estado'] as String? ?? '',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                      color: statusColor,
                                    ),
                                  ),
                                ],
                              ),
                              // Fechas
                              if (startDate != null && endDate != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          '${DateFormat('dd/MM/yyyy').format(startDate)} - ${DateFormat('dd/MM/yyyy').format(endDate)}',
                                          style: const TextStyle(fontSize: 10),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // Botones
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue, size: 22),
                              onPressed: () => _addOrEditComision(comision: comision, id: id),
                              tooltip: 'Editar',
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 22),
                              onPressed: () => _deleteComision(id),
                              tooltip: 'Eliminar',
                            ),
                          ],
                        ),
                      ],
                    ),
                    subtitle: null,
                    trailing: null,
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addOrEditComision(),
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add, color: Colors.white),
        tooltip: 'Crear nueva comisión',
      ),
    );
  }
}