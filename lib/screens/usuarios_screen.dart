import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});

  @override
  UsuariosScreenState createState() => UsuariosScreenState();
}

class UsuariosScreenState extends State<UsuariosScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  final TextEditingController nombreController = TextEditingController();
  final TextEditingController apellidoController = TextEditingController();
  final TextEditingController correoController = TextEditingController();
  final TextEditingController contrasenaController = TextEditingController();
  final TextEditingController cargoController = TextEditingController();

  late Future<List<Map<String, dynamic>>> _UsuariosFuture;
  String selectedRol = 'Usuario';

  bool puedeAgregarModificarEliminarComisiones = false;
  bool puedeAgregarModificarEliminarActividades = false;
  bool puedeAgregarModificarEliminarEvidencias = false;
  bool puedeHabilitarModificarInhabilitarUsuarios = false;
  bool puedeHabilitarModificarInhabilitarBeneficiarios = false;

  @override
  void initState() {
    super.initState();
    _UsuariosFuture = _fetchUsuarios();
  }

  Future<List<Map<String, dynamic>>> _fetchUsuarios() async {
    try {
      final response = await _supabase.from('Usuarios').select().order('Apellido');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Error al cargar usuarios: $e');
      }
      return [];
    }
  }

  Future<void> _addOrEditUsuario({required Map<String, dynamic>? usuario, required String? id}) async {
    if (usuario != null) {
      nombreController.text = usuario['Nombre'] as String? ?? '';
      apellidoController.text = usuario['Apellido'] as String? ?? '';
      correoController.text = usuario['Correo'] as String? ?? '';
      cargoController.text = usuario['Cargo'] as String? ?? '';
      selectedRol = usuario['Rol'] as String? ?? 'Usuario';

      puedeAgregarModificarEliminarComisiones = usuario['Puede agregar_modificar_eliminar comisiones'] as bool? ?? false;
      puedeAgregarModificarEliminarActividades = usuario['Puede agregar_modificar_eliminar actividades'] as bool? ?? false;
      puedeAgregarModificarEliminarEvidencias = usuario['Puede agregar_modificar_eliminar evidencias'] as bool? ?? false;
      puedeHabilitarModificarInhabilitarUsuarios = usuario['Puede habilitar_modificar_inhabilitar usuarios'] as bool? ?? false;
      puedeHabilitarModificarInhabilitarBeneficiarios = usuario['Puede habilitar_modificar_inhabilitar beneficiarios'] as bool? ?? false;
    } else {
      nombreController.clear();
      apellidoController.clear();
      correoController.clear();
      contrasenaController.clear();
      cargoController.clear();
      selectedRol = 'Usuario';
      _resetPermisosPorRol('Usuario');
    }

    await showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext dialogContext, StateSetter setDialogState) {
            return AlertDialog(
              title: Text(usuario == null ? 'Nuevo Usuario' : 'Editar Usuario'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nombreController,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: apellidoController,
                      decoration: const InputDecoration(labelText: 'Apellido'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: correoController,
                      decoration: const InputDecoration(labelText: 'Correo'),
                      keyboardType: TextInputType.emailAddress,
                      enabled: usuario == null,
                    ),
                    const SizedBox(height: 8),
                    if (usuario == null)
                      TextField(
                        controller: contrasenaController,
                        decoration: const InputDecoration(labelText: 'Contraseña'),
                        obscureText: true,
                      ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: cargoController,
                      decoration: const InputDecoration(labelText: 'Cargo'),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedRol,
                      decoration: const InputDecoration(
                        labelText: 'Rol',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem<String>(
                          value: 'Usuario',
                          child: Text('Usuario'),
                        ),
                        DropdownMenuItem<String>(
                          value: 'Administrador',
                          child: Text('Administrador'),
                        ),
                        DropdownMenuItem<String>(
                          value: 'Visualizador',
                          child: Text('Visualizador'),
                        ),
                      ],
                      onChanged: (String? value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedRol = value;
                            _resetPermisosPorRol(value);
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Permisos',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildPermisoCheckbox(
                      dialogContext,
                      'Comisiones',
                      'Puede agregar_modificar_eliminar comisiones',
                      puedeAgregarModificarEliminarComisiones,
                      (value) => setDialogState(() => puedeAgregarModificarEliminarComisiones = value),
                      selectedRol,
                    ),
                    _buildPermisoCheckbox(
                      dialogContext,
                      'Actividades',
                      'Puede agregar_modificar_eliminar actividades',
                      puedeAgregarModificarEliminarActividades,
                      (value) => setDialogState(() => puedeAgregarModificarEliminarActividades = value),
                      selectedRol,
                    ),
                    _buildPermisoCheckbox(
                      dialogContext,
                      'Evidencias',
                      'Puede agregar_modificar_eliminar evidencias',
                      puedeAgregarModificarEliminarEvidencias,
                      (value) => setDialogState(() => puedeAgregarModificarEliminarEvidencias = value),
                      selectedRol,
                    ),
                    _buildPermisoCheckbox(
                      dialogContext,
                      'Usuarios',
                      'Puede habilitar_modificar_inhabilitar usuarios',
                      puedeHabilitarModificarInhabilitarUsuarios,
                      (value) => setDialogState(() => puedeHabilitarModificarInhabilitarUsuarios = value),
                      selectedRol,
                    ),
                    _buildPermisoCheckbox(
                      dialogContext,
                      'Beneficiarios',
                      'Puede habilitar_modificar_inhabilitar beneficiarios',
                      puedeHabilitarModificarInhabilitarBeneficiarios,
                      (value) => setDialogState(() => puedeHabilitarModificarInhabilitarBeneficiarios = value),
                      selectedRol,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.pop(dialogContext);
                    await _saveUsuario(id: id);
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

  Future<void> _saveUsuario({required String? id}) async {
    if (nombreController.text.isEmpty || apellidoController.text.isEmpty || correoController.text.isEmpty) {
      _showErrorSnackBar('Por favor completa los campos obligatorios');
      return;
    }

    if (id == null && contrasenaController.text.isEmpty) {
      _showErrorSnackBar('La contraseña es obligatoria para un nuevo usuario.');
      return;
    }

    final userData = {
      'Nombre': nombreController.text.trim(),
      'Apellido': apellidoController.text.trim(),
      'Correo': correoController.text.trim(),
      'Cargo': cargoController.text.trim(),
      'Rol': selectedRol,
      'Puede agregar_modificar_eliminar comisiones': puedeAgregarModificarEliminarComisiones,
      'Puede agregar_modificar_eliminar actividades': puedeAgregarModificarEliminarActividades,
      'Puede agregar_modificar_eliminar evidencias': puedeAgregarModificarEliminarEvidencias,
      'Puede habilitar_modificar_inhabilitar usuarios': puedeHabilitarModificarInhabilitarUsuarios,
      'Puede habilitar_modificar_inhabilitar beneficiarios': puedeHabilitarModificarInhabilitarBeneficiarios,
    };

    try {
      if (id == null) {
        final AuthResponse res = await _supabase.auth.signUp(
          email: correoController.text.trim(),
          password: contrasenaController.text.trim(),
        );

        if (res.user != null) {
          final String uid = res.user!.id;
          await _supabase.from('Usuarios').insert({
            ...userData,
            'IdUsuario': uid,
            'Activo': true,
          });
          _showSuccessSnackBar('Usuario ${userData['Correo']} creado exitosamente. Se envió un correo de confirmación.');
        } else {
          throw Exception('Error al registrar el usuario en Auth.');
        }
      } else {
        await _supabase.from('Usuarios').update(userData).eq('IdUsuario', id);
        _showSuccessSnackBar('Usuario actualizado correctamente.');
      }
    } on AuthException catch (e) {
      _showErrorSnackBar('Error de autenticación: ${e.message}');
    } on PostgrestException catch (e) {
      _showErrorSnackBar('Error de base de datos: ${e.message}');
    } catch (e) {
      _showErrorSnackBar('Error inesperado: $e');
    } finally {
      if (mounted) {
        setState(() {
          _UsuariosFuture = _fetchUsuarios();
        });
      }
    }
  }

  Future<void> _toggleUsuarioStatus({required String id, required bool currentStatus}) async {
    final newStatus = !currentStatus;
    try {
      await _supabase.from('Usuarios').update({'Activo': newStatus}).eq('IdUsuario', id);
      if (mounted) {
        setState(() {
          _UsuariosFuture = _fetchUsuarios();
        });
        _showSuccessSnackBar('Estado de usuario actualizado correctamente.');
      }
    } catch (e) {
      _showErrorSnackBar('Error al actualizar el estado: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _resetPermisosPorRol(String rol) {
    switch (rol) {
      case 'Administrador':
        puedeAgregarModificarEliminarComisiones = true;
        puedeAgregarModificarEliminarActividades = true;
        puedeAgregarModificarEliminarEvidencias = true;
        puedeHabilitarModificarInhabilitarUsuarios = true;
        puedeHabilitarModificarInhabilitarBeneficiarios = true;
        break;
      case 'Visualizador':
        puedeAgregarModificarEliminarComisiones = true;
        puedeAgregarModificarEliminarActividades = true;
        puedeAgregarModificarEliminarEvidencias = false;
        puedeHabilitarModificarInhabilitarUsuarios = false;
        puedeHabilitarModificarInhabilitarBeneficiarios = false;
        break;
      case 'Usuario':
      default:
        puedeAgregarModificarEliminarComisiones = true;
        puedeAgregarModificarEliminarActividades = true;
        puedeAgregarModificarEliminarEvidencias = true;
        puedeHabilitarModificarInhabilitarUsuarios = false;
        puedeHabilitarModificarInhabilitarBeneficiarios = true;
        break;
    }
  }

  Widget _buildPermisoCheckbox(
    BuildContext context,
    String titulo,
    String descripcion,
    bool valor,
    Function(bool) onChanged,
    String rolActual,
  ) {
    final esAdministrador = rolActual == 'Administrador';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Checkbox(
              value: esAdministrador ? true : valor,
              onChanged: esAdministrador
                  ? null
                  : (bool? value) {
                      if (value != null) {
                        onChanged(value);
                      }
                    },
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    descripcion,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            if (esAdministrador)
              const Icon(
                Icons.admin_panel_settings,
                color: Colors.green,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermisoRow(IconData icon, String modulo, bool permiso) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: permiso ? Colors.green : Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  modulo,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  permiso ? '✓ Permitido' : '✗ Denegado',
                  style: TextStyle(
                    fontSize: 12,
                    color: permiso ? Colors.green : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _UsuariosFuture = _fetchUsuarios();
              });
            },
            tooltip: 'Recargar usuarios',
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _UsuariosFuture,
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
                    Icon(Icons.people, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No hay usuarios registrados',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Presiona el botón + para agregar el primer usuario',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          final usuarios = snapshot.data!;
          return ListView.builder(
            itemCount: usuarios.length,
            itemBuilder: (context, index) {
              final usuario = usuarios[index];
              final id = usuario['IdUsuario'] as String? ?? '';
              final isActivo = usuario['Activo'] as bool? ?? true;
              final rol = usuario['Rol'] as String? ?? 'Usuario';
              final nombreCompleto = '${usuario['Nombre'] as String? ?? ''} ${usuario['Apellido'] as String? ?? ''}';

              final bool puedeAgregarComisiones = usuario['Puede agregar_modificar_eliminar comisiones'] as bool? ?? false;
              final bool puedeAgregarActividades = usuario['Puede agregar_modificar_eliminar actividades'] as bool? ?? false;
              final bool puedeAgregarEvidencias = usuario['Puede agregar_modificar_eliminar evidencias'] as bool? ?? false;
              final bool puedeModificarUsuarios = usuario['Puede habilitar_modificar_inhabilitar usuarios'] as bool? ?? false;
              final bool puedeModificarBeneficiarios = usuario['Puede habilitar_modificar_inhabilitar beneficiarios'] as bool? ?? false;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                color: isActivo ? null : Colors.grey.withOpacity(0.1),
                child: ExpansionTile(
                  title: Text(
                    nombreCompleto,
                    style: TextStyle(
                      color: isActivo ? null : Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Correo: ${usuario['Correo'] as String? ?? ''}'),
                      Text('Cargo: ${usuario['Cargo'] as String? ?? ''}'),
                      Text('Rol: $rol'),
                      Text(isActivo ? 'Estado: Activo' : 'Estado: Inactivo'),
                      Text(
                        'ID: $id',
                        style: const TextStyle(fontSize: 10, color: Colors.grey),
                      ),
                    ],
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Permisos del usuario:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildPermisoRow(Icons.work, 'Comisiones', puedeAgregarComisiones),
                          _buildPermisoRow(Icons.event, 'Actividades', puedeAgregarActividades),
                          _buildPermisoRow(Icons.camera_alt, 'Evidencias', puedeAgregarEvidencias),
                          _buildPermisoRow(Icons.people, 'Usuarios', puedeModificarUsuarios),
                          _buildPermisoRow(Icons.person, 'Beneficiarios', puedeModificarBeneficiarios),
                        ],
                      ),
                    ),
                  ],
                  leading: CircleAvatar(
                    backgroundColor: rol == 'Administrador'
                        ? Colors.red
                        : rol == 'Visualizador'
                            ? Colors.blue
                            : Colors.green,
                    child: Text(
                      (nombreCompleto.isNotEmpty ? nombreCompleto[0] : '?').toUpperCase(),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit),
                        tooltip: 'Editar',
                        onPressed: () => _addOrEditUsuario(usuario: usuario, id: id),
                      ),
                      IconButton(
                        icon: Icon(isActivo ? Icons.block : Icons.check_circle),
                        color: isActivo ? Colors.red : Colors.green,
                        tooltip: isActivo ? 'Inhabilitar' : 'Habilitar',
                        onPressed: () => _toggleUsuarioStatus(id: id, currentStatus: isActivo),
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
        onPressed: () => _addOrEditUsuario(usuario: null, id: null),
        tooltip: 'Agregar Usuario',
        child: const Icon(Icons.add),
      ),
    );
  }

  @override
  void dispose() {
    nombreController.dispose();
    apellidoController.dispose();
    correoController.dispose();
    contrasenaController.dispose();
    cargoController.dispose();
    super.dispose();
  }
}