import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';
import '../services/supabase_service.dart';

class EvidenciasScreen extends StatefulWidget {
  const EvidenciasScreen({super.key});

  @override
  EvidenciasScreenState createState() => EvidenciasScreenState();
}

class EvidenciasScreenState extends State<EvidenciasScreen> {
  final _supabaseService = SupabaseService();

  List<Map<String, dynamic>> _evidencias = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Lista para guardar las comisiones
  List<Map<String, dynamic>> _comisiones = [];
  // Variable para el dropdown
  String? _selectedComisionId;

  final TextEditingController _descripcionController = TextEditingController();
  DateTime? _selectedFecha;

  @override
  void initState() {
    super.initState();
    _loadEvidencias();
    _loadComisiones(); // Cargar comisiones al iniciar
  }

  Future<void> _loadEvidencias() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      // AVISO: Asegúrate de que tu función 'getEvidencias' en SupabaseService
      // esté haciendo el JOIN con 'comisiones' y 'Usuarios'.
      // Ejemplo: .select('*, Usuarios(*), comisiones(*)')
      final data = await _supabaseService.getEvidencias();
      if (mounted) {
        setState(() {
          _evidencias = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = "Error al cargar los datos: $e";
          _isLoading = false;
        });
      }
    }
  }

  // Función para cargar la lista de comisiones
  Future<void> _loadComisiones() async {
    try {
      final data = await _supabaseService.getComisiones(); // Asumo que tienes esta función
      if (mounted) {
        setState(() {
          _comisiones = data;
        });
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar('Error al cargar comisiones: $e');
      }
    }
  }

  // NUEVO: Función para limpiar/sanitizar nombres de archivos
  String _sanitizeFileName(String fileName) {
    // Reemplaza tildes y caracteres especiales
    String normalized = fileName
        .replaceAll('á', 'a').replaceAll('Á', 'A')
        .replaceAll('é', 'e').replaceAll('É', 'E')
        .replaceAll('í', 'i').replaceAll('Í', 'I')
        .replaceAll('ó', 'o').replaceAll('Ó', 'O')
        .replaceAll('ú', 'u').replaceAll('Ú', 'U')
        .replaceAll('ñ', 'n').replaceAll('Ñ', 'N');

    // Reemplaza espacios con guiones bajos
    normalized = normalized.replaceAll(' ', '_');

    // Elimina cualquier caracter que no sea letra, número, punto o guión bajo
    final RegExp invalidChars = RegExp(r'[^\w\._-]'); // Permitimos guiones
    return normalized.replaceAll(invalidChars, '');
  }


  void _addOrEditEvidencia({Map<String, dynamic>? evidencia, String? id}) {
    String? newFileName;
    Uint8List? newFileBytes;

    if (evidencia != null) {
      _descripcionController.text = evidencia['Descripcion'] ?? '';
      _selectedFecha =
          evidencia['Fecha'] != null ? DateTime.parse(evidencia['Fecha']) : null;
      _selectedComisionId = evidencia['IdComisiones'] as String?;
    } else {
      _descripcionController.clear();
      _selectedFecha = null;
      _selectedComisionId = null;
    }

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext dialogContext, StateSetter setDialogState) {
            Future<void> selectDate() async {
              final DateTime? picked = await showDatePicker(
                context: dialogContext,
                initialDate: _selectedFecha ?? DateTime.now(),
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) {
                setDialogState(() {
                  _selectedFecha = picked;
                });
              }
            }

            return AlertDialog(
              title: Text(evidencia == null ? 'Nueva Evidencia' : 'Editar Evidencia'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _descripcionController,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),

                    // Dropdown de Comisiones (CORREGIDO)
                    DropdownButtonFormField<String>(
                      value: _selectedComisionId,
                      isExpanded: true, // <--- CORRECCIÓN 1: Evita el overflow
                      decoration: const InputDecoration(
                        labelText: 'Comisión',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.group_work),
                      ),
                      hint: const Text('Selecciona una comisión'),
                      items: _comisiones.map((comision) {
                        return DropdownMenuItem<String>(
                          value: comision['IdComision'] as String,
                          child: Text(
                            '${comision['Titulo']} - ${comision['Descripcion']}',
                            overflow: TextOverflow.ellipsis, // Asegura que el texto no se desborde
                            maxLines: 1,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          _selectedComisionId = value;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    // Campo de Fecha
                    TextFormField(
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: _selectedFecha == null
                            ? 'Selecciona una fecha'
                            : DateFormat('dd/MM/yyyy').format(_selectedFecha!),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.calendar_today),
                          onPressed: selectDate,
                        ),
                      ),
                      onTap: selectDate,
                    ),
                    const SizedBox(height: 16),

                    // Botón de Archivo
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      onPressed: () async {
                        try {
                          final result = await FilePicker.platform.pickFiles();

                          if (result != null && result.files.isNotEmpty) {
                            final file = result.files.first;
                            setDialogState(() {
                              newFileName = file.name;
                              newFileBytes = file.bytes; // Bytes para subir
                            });
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error al seleccionar archivo: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.attach_file),
                      label: Text(newFileName ?? 'Seleccionar Archivo'),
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
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    if (_descripcionController.text.isEmpty ||
                        _selectedFecha == null ||
                        _selectedComisionId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Por favor completa todos los campos'),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    try {
                      String? fileUrl;

                      // CORRECCIÓN 2: Sanitizar el nombre del archivo
                      if (newFileBytes != null && newFileName != null) {
                        // Limpiamos el nombre del archivo
                        final String sanitizedFileName = _sanitizeFileName(newFileName!);

                        // Subimos con el nombre limpio
                        fileUrl = await _supabaseService.uploadFile(newFileBytes!, sanitizedFileName);

                        if (evidencia != null && evidencia['Archivo'] != null) {
                          await _supabaseService.deleteFile(evidencia['Archivo']);
                        }
                      } else {
                        fileUrl = evidencia?['Archivo'];
                      }

                      final dataToSave = {
                        'Descripcion': _descripcionController.text,
                        'Fecha': _selectedFecha!.toIso8601String(),
                        'Archivo': fileUrl,
                        'IdComisiones': _selectedComisionId,
                        // TO-DO: Asigna el IdUsuarios aquí. 
                        // Probablemente lo tengas en tu SupabaseService
                        // 'IdUsuarios': _supabaseService.currentUser?.id,
                      };

                      if (evidencia == null) {
                        await _supabaseService.createEvidencia(dataToSave);
                      } else {
                        await _supabaseService.updateEvidencia(evidencia['IdEvidencia'], dataToSave);
                      }

                      if (mounted) {
                        Navigator.pop(dialogContext);
                        _loadEvidencias();
                        _showSuccessSnackBar(
                            evidencia == null ? 'Evidencia creada' : 'Evidencia actualizada');
                      }
                    } catch (e) {
                      if (mounted) {
                        _showErrorSnackBar('Error al guardar: ${e.toString()}');
                      }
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

  void _deleteEvidencia(String id) {
    final evidenciaToDelete = _evidencias.firstWhere((e) => e['IdEvidencia'] == id);
    final fileUrl = evidenciaToDelete['Archivo'];

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Confirmar Eliminación'),
        content: const Text('¿Estás seguro de eliminar esta evidencia?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await _supabaseService.deleteEvidencia(id);
                if (fileUrl != null) {
                  await _supabaseService.deleteFile(fileUrl);
                }
                if (mounted) {
                  Navigator.pop(dialogContext);
                  _loadEvidencias();
                  _showSuccessSnackBar('Evidencia eliminada');
                }
              } catch (e) {
                if (mounted) {
                  _showErrorSnackBar('Error al eliminar: ${e.toString()}');
                }
              }
            },
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // Funciones de SnackBar para feedback
  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccessSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Estilo del AppBar
        title: const Text('Evidencias'),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : _evidencias.isEmpty
                  ? Center(
                      // Estilo del mensaje vacío
                      child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.cloud_off, size: 80, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          const Text(
                            'No hay evidencias registradas',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Presiona el botón + para agregar una nueva evidencia',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                        ],
                      ),
                    ))
                  : RefreshIndicator(
                      onRefresh: _loadEvidencias,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(8.0),
                        itemCount: _evidencias.length,
                        itemBuilder: (context, index) {
                          final evidencia = _evidencias[index];
                          final fecha = DateTime.parse(evidencia['Fecha']);
                          final fileUrl = evidencia['Archivo'] as String?;

                          final usuario = evidencia['Usuarios'];
                          final nombreUsuario = (usuario != null && usuario is Map<String, dynamic>)
                              ? '${usuario['Nombre']} ${usuario['Apellido']}'
                              : 'Usuario desconocido';

                          // Obtener datos de la comisión
                          final comision = evidencia['comisiones'] as Map<String, dynamic>? ?? {};
                          final comisionTitulo = comision['Titulo'] ?? 'Sin comisión';

                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            elevation: 2,
                            child: ListTile(
                              title: Text(
                                evidencia['Descripcion'] as String,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Fecha: ${DateFormat('dd/MM/yyyy').format(fecha)}', style: const TextStyle(fontSize: 11),),
                                    Text('Subido por: $nombreUsuario', style: const TextStyle(fontSize: 11)),
                                    // Mostrar comisión
                                    Text(
                                      'Comisión: $comisionTitulo',
                                      style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 11),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (fileUrl != null && fileUrl.isNotEmpty)
                                      Text(
                                        'Archivo: ${p.basename(fileUrl).split('_').last}',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 10, color: Colors.blueGrey),
                                      ),
                                  ],
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (fileUrl != null && fileUrl.isNotEmpty)
                                    IconButton(
                                      icon: const Icon(Icons.visibility, color: Colors.grey, size: 20),
                                      tooltip: 'Ver archivo',
                                      onPressed: () async {
                                        final uri = Uri.parse(fileUrl);
                                        if (await canLaunchUrl(uri)) {
                                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                                        } else {
                                          if (mounted) {
                                            _showErrorSnackBar('No se puede abrir el archivo');
                                          }
                                        }
                                      },
                                    ),
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                                    tooltip: 'Editar',
                                    onPressed: () => _addOrEditEvidencia(
                                      evidencia: evidencia,
                                      id: evidencia['IdEvidencia'] as String,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                                    tooltip: 'Eliminar',
                                    onPressed: () =>
                                        _deleteEvidencia(evidencia['IdEvidencia'] as String),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addOrEditEvidencia(),
        tooltip: 'Agregar Evidencia',
        // Estilo del FAB
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}