import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';


class BeneficiariosScreen extends StatefulWidget {
  const BeneficiariosScreen({super.key});

  @override
  BeneficiariosScreenState createState() => BeneficiariosScreenState();
}

class BeneficiariosScreenState extends State<BeneficiariosScreen> {
  final SupabaseService _service = SupabaseService();
  final TextEditingController nombreController = TextEditingController();
  final TextEditingController apellidoController = TextEditingController();
  final TextEditingController curpController = TextEditingController();
  final TextEditingController direccionController = TextEditingController();
  final TextEditingController apoyoController = TextEditingController();
  DateTime? apoyoFecha;

  late Future<List<Map<String, dynamic>>> _beneficiariosFuture;

  // Cache de usuarios
  List<Map<String, dynamic>> allUsers = [];
  String? selectedUserId; // Para el formulario de Beneficiario
  String? selectedApoyoUserId; // Para el formulario de Apoyo

  @override
  void initState() {
    super.initState();
    _beneficiariosFuture = _fetchBeneficiarios();
    _fetchAllUsers();
  }

  Future<void> _fetchAllUsers() async {
    allUsers = await _service.getUsuarios();
    if (mounted) setState(() {});
  }

  Future<List<Map<String, dynamic>>> _fetchBeneficiarios() async {
    try {
      return await _service.getBeneficiarios();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar beneficiarios: $e'), backgroundColor: Colors.red),
        );
      }
      return [];
    }
  }

  Future<void> _addOrEditBeneficiario({Map<String, dynamic>? beneficiario, String? id}) async {
    // Esta función se queda igual
    if (beneficiario == null) {
      nombreController.clear();
      apellidoController.clear();
      curpController.clear();
      direccionController.clear();
      selectedUserId = null;
    } else {
      nombreController.text = beneficiario['Nombre'] ?? '';
      apellidoController.text = beneficiario['Apellido'] ?? '';
      curpController.text = beneficiario['Curp'] ?? '';
      direccionController.text = beneficiario['Direccion'] ?? '';
      selectedUserId = beneficiario['IdUsuarios'] as String?;
    }

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(beneficiario == null ? 'Nuevo Beneficiario' : 'Editar Beneficiario'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nombreController,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                    ),
                    TextField(
                      controller: apellidoController,
                      decoration: const InputDecoration(labelText: 'Apellido'),
                    ),
                    TextField(
                      controller: curpController,
                      decoration: const InputDecoration(labelText: 'Curp'),
                    ),
                    TextField(
                      controller: direccionController,
                      decoration: const InputDecoration(labelText: 'Direccion'),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: selectedUserId,
                      decoration: const InputDecoration(
                        labelText: 'Registrado por',
                        border: OutlineInputBorder(),
                      ),
                      hint: const Text('Selecciona un usuario'),
                      items: allUsers.map((user) {
                        final fullName = '${user['Nombre']} ${user['Apellido']}';
                        return DropdownMenuItem<String>(
                          value: user['IdUsuario'] as String,
                          child: Text(fullName, overflow: TextOverflow.ellipsis, maxLines: 1),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedUserId = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: () async {
                    if (nombreController.text.isNotEmpty &&
                        apellidoController.text.isNotEmpty &&
                        curpController.text.isNotEmpty &&
                        selectedUserId != null) {
                      final beneficiarioData = {
                        'Nombre': nombreController.text,
                        'Apellido': apellidoController.text,
                        'Curp': curpController.text,
                        'Direccion': direccionController.text,
                        'IdUsuarios': selectedUserId,
                        'Activo': beneficiario == null ? true : beneficiario['Activo'],
                      };
                      Navigator.pop(context);
                      await _saveBeneficiario(beneficiarioData, id: id);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Completa todos los campos')),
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

  Future<void> _saveBeneficiario(Map<String, dynamic> beneficiarioData, {String? id}) async {
    // Esta función se queda igual
    try {
      bool success;
      if (id == null) {
        success = await _service.createBeneficiario(beneficiarioData);
      } else {
        success = await _service.updateBeneficiario(id, beneficiarioData);
      }
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(id == null ? 'Beneficiario creado' : 'Beneficiario actualizado'), backgroundColor: Colors.green),
        );
        if (mounted) {
          setState(() {
            _beneficiariosFuture = _fetchBeneficiarios();
          });
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar beneficiario: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _toggleBeneficiarioStatus(String id, bool activo) async {
    // Esta función se queda igual
    try {
      final success = await _service.toggleBeneficiarioStatus(id, !activo);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Estado actualizado'), backgroundColor: Colors.green),
        );
        if (mounted) {
          setState(() {
            _beneficiariosFuture = _fetchBeneficiarios();
          });
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cambiar estado: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // MODIFICADO: Renombrada de _addApoyo a _addOrEditApoyo
  // Acepta un 'apoyo' opcional para modo edición
  Future<void> _addOrEditApoyo({
    required String beneficiarioId,
    Map<String, dynamic>? apoyo,
  }) async {
    
    // Si estamos editando (apoyo no es null), llenamos los campos
    if (apoyo != null) {
      apoyoController.text = apoyo['Nombre'] ?? '';
      apoyoFecha = apoyo['Fecha'] != null ? DateTime.parse(apoyo['Fecha']) : null;
      selectedApoyoUserId = apoyo['IdUsuarios'] as String?;
    } else {
      // Si estamos agregando, limpiamos los campos
      apoyoController.clear();
      apoyoFecha = null;
      selectedApoyoUserId = null;
    }

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              // MODIFICADO: Título dinámico
              title: Text(apoyo == null ? 'Agregar Apoyo' : 'Editar Apoyo'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: apoyoController,
                      decoration: const InputDecoration(labelText: 'Nombre del Apoyo'),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: apoyoFecha ?? DateTime.now(), // MODIFICADO
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            apoyoFecha = picked;
                          });
                        }
                      },
                      child: Text(
                        apoyoFecha == null
                            ? 'Seleccionar Fecha'
                            : 'Fecha: ${DateFormat('dd/MM/yyyy').format(apoyoFecha!)}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: selectedApoyoUserId,
                      decoration: const InputDecoration(
                        labelText: 'Usuario que entrega',
                        border: OutlineInputBorder(),
                      ),
                      hint: const Text('Selecciona un usuario'),
                      items: allUsers.map((user) {
                        final fullName = '${user['Nombre']} ${user['Apellido']}';
                        return DropdownMenuItem<String>(
                          value: user['IdUsuario'] as String,
                          child: Text(fullName, overflow: TextOverflow.ellipsis, maxLines: 1),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          selectedApoyoUserId = value;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: () async {
                    if (apoyoController.text.isNotEmpty &&
                        apoyoFecha != null &&
                        selectedApoyoUserId != null) {
                      final apoyoData = {
                        'Nombre': apoyoController.text,
                        'Fecha': DateFormat('yyyy-MM-dd').format(apoyoFecha!),
                        'IdUsuarios': selectedApoyoUserId,
                      };
                      Navigator.pop(context);
                      // MODIFICADO: Llama a _saveApoyo con los parámetros correctos
                      await _saveApoyo(
                        beneficiarioId: beneficiarioId,
                        apoyoData: apoyoData,
                        apoyoId: apoyo?['IdApoyo'] as String?, // Pasa el ID si estamos editando
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Completa todos los campos')),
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

  // MODIFICADO: _saveApoyo ahora maneja creación y actualización
  Future<void> _saveApoyo({
    required String beneficiarioId,
    required Map<String, dynamic> apoyoData,
    String? apoyoId, // Opcional: si se provee, actualizamos
  }) async {
    try {
      bool success;
      String message;

      if (apoyoId == null) {
        // Creando uno nuevo
        success = await _service.addApoyoToBeneficiario(beneficiarioId, apoyoData);
        message = 'Apoyo agregado';
      } else {
        // Actualizando uno existente
        success = await _service.updateApoyo(apoyoId, apoyoData);
        message = 'Apoyo actualizado';
      }

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.green),
        );
        if (mounted) {
          setState(() {
            _beneficiariosFuture = _fetchBeneficiarios();
          });
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar apoyo: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // NUEVO: Función para confirmar la eliminación de un apoyo
  Future<void> _confirmDeleteApoyo(String apoyoId, String apoyoNombre) async {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Confirmar Eliminación'),
          content: Text('¿Estás seguro de que deseas eliminar el apoyo "$apoyoNombre"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () async {
                Navigator.pop(dialogContext); // Cierra el diálogo de confirmación
                try {
                  final success = await _service.deleteApoyo(apoyoId);
                  if (success && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Apoyo eliminado'), backgroundColor: Colors.green),
                    );
                    setState(() {
                      _beneficiariosFuture = _fetchBeneficiarios();
                    });
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error al eliminar apoyo: $e'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Beneficiarios'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _beneficiariosFuture = _fetchBeneficiarios();
              });
            },
            tooltip: 'Recargar beneficiarios',
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _beneficiariosFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No hay beneficiarios'));
          }

          final beneficiarios = snapshot.data!;
          return ListView.builder(
            itemCount: beneficiarios.length,
            itemBuilder: (context, index) {
              final beneficiario = beneficiarios[index];
              final user = beneficiario['Usuarios'] as Map<String, dynamic>? ?? {};
              final registrador = '${user['Nombre'] ?? ''} ${user['Apellido'] ?? ''}';
              final apoyos = beneficiario['Apoyos'] as List<dynamic>? ?? [];

              return Card(
                color: beneficiario['Activo'] ? null : Colors.grey[100],
                child: ExpansionTile(
                  title: Text(
                    '${beneficiario['Nombre']} ${beneficiario['Apellido']}',
                    style: TextStyle(
                      color: beneficiario['Activo'] ? null : Colors.grey[600],
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CURP: ${beneficiario['Curp']}'),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Text('Dirección: ${beneficiario['Direccion']}', softWrap: false),
                      ),
                      Text('Registrado por: $registrador'),
                      Text(beneficiario['Activo'] ? 'Estado: Activo' : 'Estado: Inactivo'),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed: () => _addOrEditBeneficiario(beneficiario: beneficiario, id: beneficiario['IdBeneficiario'] as String),
                      ),
                      IconButton(
                        icon: Icon(beneficiario['Activo'] ? Icons.block : Icons.check_circle),
                        color: beneficiario['Activo'] ? Colors.red : Colors.green,
                        onPressed: () => _toggleBeneficiarioStatus(beneficiario['IdBeneficiario'] as String, beneficiario['Activo'] as bool),
                      ),
                    ],
                  ),
                  children: [
                    if (apoyos.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 0), // Reducido padding inferior
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Apoyos Recibidos:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            ...apoyos.map<Widget>((apoyo) {
                              final apoyoUser = apoyo['Usuarios'] as Map<String, dynamic>? ?? {};
                              final userName = '${apoyoUser['Nombre'] ?? 'Sin'} ${apoyoUser['Apellido'] ?? 'Usuario'}';

                              return ListTile(
                                dense: true,
                                title: Text(apoyo['Nombre']),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Fecha: ${DateFormat('dd/MM/yyyy').format(DateTime.parse(apoyo['Fecha']))}'),
                                    Text('Entregado para: $userName'),
                                  ],
                                ),
                                // NUEVO: Botones de editar y eliminar para cada apoyo
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, size: 20, color: Colors.blue),
                                      tooltip: 'Editar Apoyo',
                                      onPressed: () {
                                        _addOrEditApoyo(
                                          beneficiarioId: beneficiario['IdBeneficiario'] as String,
                                          apoyo: apoyo,
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                                      tooltip: 'Eliminar Apoyo',
                                      onPressed: () {
                                        _confirmDeleteApoyo(
                                          apoyo['IdApoyo'] as String,
                                          apoyo['Nombre'] as String,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    ] else
                      const ListTile(
                        dense: true,
                        title: Text('No hay apoyos registrados'),
                      ),
                    ListTile(
                      title: const Text('Agregar Apoyo'),
                      leading: const Icon(Icons.add),
                      // MODIFICADO: Llama a la nueva función _addOrEditApoyo
                      onTap: () => _addOrEditApoyo(
                        beneficiarioId: beneficiario['IdBeneficiario'] as String,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addOrEditBeneficiario(),
        child: const Icon(Icons.add),
      ),
    );
  }
}