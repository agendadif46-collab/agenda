import 'dart:typed_data'; // Para manejar bytes en lugar de File
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  // Helper para manejar la respuesta
  List<Map<String, dynamic>> _extractData(dynamic data) {
    if (data == null) return [];
    return List<Map<String, dynamic>>.from(data as List<dynamic>);
  }

  // ========== USUARIOS ==========
  Future<List<Map<String, dynamic>>> getUsuarios() async {
    try {
      final data = await _supabase
          .from('Usuarios')
          .select()
          .order('created_at', ascending: true);
      return _extractData(data);
    } catch (error) {
      debugPrint('Error getting usuarios: $error');
      return [];
    }
  }

  Future<bool> createUsuario(Map<String, dynamic> usuarioData) async {
    try {
      final now = DateTime.now().toIso8601String();
      usuarioData['created_at'] = now;
      usuarioData['updated_at'] = now;
      await _supabase.from('usuarios').insert(usuarioData);
      return true;
    } catch (error) {
      debugPrint('Error creating usuario: $error');
      return false;
    }
  }

  Future<bool> updateUsuario(String id, Map<String, dynamic> usuarioData) async {
    try {
      usuarioData['updated_at'] = DateTime.now().toIso8601String();
      await _supabase.from('usuarios').update(usuarioData).eq('id', id);
      return true;
    } catch (error) {
      debugPrint('Error updating usuario: $error');
      return false;
    }
  }

  Future<bool> deleteUsuario(String id) async {
    try {
      await _supabase.from('Usuarios').delete().eq('id', id);
      return true;
    } catch (error) {
      debugPrint('Error deleting usuario: $error');
      return false;
    }
  }

  Future<bool> toggleUsuarioStatus(String id, bool activo) async {
    try {
      await _supabase
          .from('Usuarios')
          .update({
            'activo': activo,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', id);
      return true;
    } catch (error) {
      debugPrint('Error toggling usuario status: $error');
      return false;
    }
  }

// ========== OBTENER USUARIO POR ID ==========
  Future<Map<String, dynamic>?> getUsuarioById(String userId) async {
    try {
      final data = await _supabase
          .from('Usuarios') // usa el mismo nombre que en las demás funciones
          .select()
          .eq('IdUsuario', userId)
          .maybeSingle();

      return data;
    } catch (error) {
      debugPrint('Error getting usuario by id: $error');
      return null;
    }
  }


// ========== ACTIVIDADES ==========
Future<List<Map<String, dynamic>>> getActividades() async {
  try {
    final data = await _supabase
        .from('Actividades')
        // MODIFICADO: Añadimos el JOIN a la tabla Usuarios.
        // Asumo que tu tabla de usuarios se llama 'Usuarios' y la PK es 'IdUsuario'
        // y que la FK en 'Actividades' se llama 'IdUsuarios'
        .select(
            '*, comisiones!IdComisiones(Titulo, Descripcion), Usuarios!IdUsuarios(Nombre, Apellido)')
        .order('created_at', ascending: true);
    return _extractData(data);
  } catch (error) {
    debugPrint('Error getting actividades: $error');
    return [];
  }
}

Future<bool> createActividad(Map<String, dynamic> actividadData) async {
  try {
    final now = DateTime.now().toIso8601String();
    actividadData['created_at'] = now;
    actividadData['updated_at'] = now;

    await _supabase.from('Actividades').insert(actividadData);
    return true;
  } catch (error) {
    debugPrint('Error creating actividad: $error');
    return false;
  }
}

Future<bool> createActividades(List<Map<String, dynamic>> actividadesData) async {
  try {
    final now = DateTime.now().toIso8601String();
    final actividadesWithTimestamps = actividadesData.map((actividad) {
      return {
        ...actividad,
        'created_at': now,
        'updated_at': now,
      };
    }).toList();

    await _supabase.from('Actividades').insert(actividadesWithTimestamps);
    return true;
  } catch (error) {
    debugPrint('Error creating actividades: $error');
    return false;
  }
}

Future<bool> updateActividad(String id, Map<String, dynamic> actividadData) async {
  try {
    actividadData['updated_at'] = DateTime.now().toIso8601String();
    await _supabase.from('Actividades').update(actividadData).eq('IdActividad', id);
    return true;
  } catch (error) {
    debugPrint('Error updating actividad: $error');
    return false;
  }
}

Future<bool> deleteActividad(String id) async {
  try {
    await _supabase.from('Actividades').delete().eq('IdActividad', id);
    return true;
  } catch (error) {
    debugPrint('Error deleting actividad: $error');
    return false;
  }
}

// ========== USUARIOS ==========
Future<List<Map<String, dynamic>>> getALLUsuarios() async {
  try {
    final data = await _supabase
        .from('Usuarios')
        .select('IdUsuario, Nombre, Apellido')
        .order('Apellido', ascending: true);
    return _extractData(data);
  } catch (error) {
    debugPrint('Error getting usuarios: $error');
    return [];
  }
}

  String? get currentUserId => _supabase.auth.currentUser?.id;

// ========== EVIDENCIAS ==========

  // Obtiene las evidencias y la información del usuario relacionado
  Future<List<Map<String, dynamic>>> getEvidencias() async {
    try {
      // Usamos 'select' para traer los datos del usuario relacionado
      final data = await _supabase
          .from('evidencias') // Nombre de tabla en mayúscula como tus otras tablas
          .select('*, Usuarios!IdUsuarios(Nombre, Apellido), comisiones!IdComisiones(Titulo)')
          .order('Fecha', ascending: false);
      return _extractData(data);
    } catch (error) {
      debugPrint('Error getting evidencias: $error');
      return [];
    }
  }

  Future<bool> createEvidencia(Map<String, dynamic> evidenciaData) async {
    try {
      // Agregamos el ID del usuario actual a los datos a insertar
      evidenciaData['IdUsuarios'] = currentUserId;
      // Tus otras funciones no añaden timestamps, así que lo quitamos para ser consistente
      // Si quieres timestamps, añádelos aquí y en tu tabla de Supabase.
      await _supabase.from('evidencias').insert(evidenciaData);
      return true;
    } catch (error) {
      debugPrint('Error creating evidencia: $error');
      return false;
    }
  }

  Future<bool> updateEvidencia(String id, Map<String, dynamic> evidenciaData) async {
    try {
      await _supabase.from('evidencias').update(evidenciaData).eq('IdEvidencia', id);
      return true;
    } catch (error) {
      debugPrint('Error updating evidencia: $error');
      return false;
    }
  }

  Future<bool> deleteEvidencia(String id) async {
    try {
      await _supabase.from('evidencias').delete().eq('IdEvidencia', id);
      return true;
    } catch (error) {
      debugPrint('Error deleting evidencia: $error');
      return false;
    }
  }

  // ========== STORAGE ==========-----------------------------------------------------------------------------------------
  Future<String> uploadFile(Uint8List bytes, String fileName) async {
    try {
      if (currentUserId == null) throw Exception('No hay usuario autenticado');

      final path =
          '${currentUserId!}/${DateTime.now().millisecondsSinceEpoch}_$fileName';

      await _supabase.storage.from('evidencias').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
          );

      return _supabase.storage.from('evidencias').getPublicUrl(path);
    } catch (error) {
      debugPrint('Error uploading file: $error');
      throw Exception('Error al subir el archivo: $error');
    }
  }

  Future<void> deleteFile(String fileUrl) async {
    try {
      final path = fileUrl.split('/evidencias/').last;
      await _supabase.storage.from('evidencias').remove([path]);
    } catch (error) {
      debugPrint('Error deleting file: $error');
    }
  }

  // ========== COMISIONES ==========
  Future<List<Map<String, dynamic>>> getComisiones() async {
    try {
      final data = await _supabase
          .from('comisiones')
          .select()
          .order('Fecha_Inicio', ascending: true); // ← Tu campo real
      return _extractData(data);
    } catch (error) {
      debugPrint('Error getting comisiones: $error');
      return [];
    }
  }

  Future<bool> createComision(Map<String, dynamic> comisionData) async {
    try {
      final now = DateTime.now().toIso8601String();
      comisionData['created_at'] = now;
      comisionData['updated_at'] = now;
      await _supabase.from('comisiones').insert(comisionData);
      return true;
    } catch (error) {
      debugPrint('Error creating comision: $error');
      return false;
    }
  }

  Future<bool> updateComision(String id, Map<String, dynamic> comisionData) async {
    try {
      comisionData['updated_at'] = DateTime.now().toIso8601String();
      await _supabase.from('comisiones').update(comisionData).eq('IdComision', id);
      return true;
    } catch (error) {
      debugPrint('Error updating comision: $error');
      return false;
    }
  }

  Future<bool> deleteComision(String id) async {
    try {
      await _supabase.from('comisiones').delete().eq('IdComision', id);
      return true;
    } catch (error) {
      debugPrint('Error deleting comision: $error');
      return false;
    }
  }

Future<bool> updateApoyo(String apoyoId, Map<String, dynamic> apoyoData) async {
  try {
    apoyoData['updated_at'] = DateTime.now().toIso8601String();
    await _supabase.from('Apoyos').update(apoyoData).eq('IdApoyo', apoyoId);
    return true;
  } catch (error) {
    debugPrint('Error updating apoyo: $error');
    return false;
  }
}

Future<bool> deleteApoyo(String apoyoId) async {
  try {
    await _supabase.from('Apoyos').delete().eq('IdApoyo', apoyoId);
    return true;
  } catch (error) {
    debugPrint('Error deleting apoyo: $error');
    return false;
  }
}

// ========== BENEFICIARIOS ==========
Future<List<Map<String, dynamic>>> getBeneficiarios() async {
  try {
    final data = await _supabase
        .from('Beneficiarios')
        .select('''
          *,
          Usuarios:IdUsuarios(Nombre, Apellido),
          Apoyos(IdApoyo, Nombre, Fecha, Usuarios:IdUsuarios(Nombre, Apellido)) 
        ''')
        .order('created_at', ascending: true);

    return _extractData(data);
  } catch (error) {
    debugPrint('Error getting beneficiarios: $error');
    return [];
  }
}

Future<bool> createBeneficiario(Map<String, dynamic> beneficiarioData) async {
  try {
    final now = DateTime.now().toIso8601String();
    beneficiarioData['created_at'] = now;
    beneficiarioData['updated_at'] = now;
    await _supabase.from('Beneficiarios').insert(beneficiarioData);
    return true;
  } catch (error) {
    debugPrint('Error creating beneficiario: $error');
    return false;
  }
}

Future<bool> updateBeneficiario(String id, Map<String, dynamic> beneficiarioData) async {
  try {
    beneficiarioData['updated_at'] = DateTime.now().toIso8601String();
    await _supabase.from('Beneficiarios').update(beneficiarioData).eq('IdBeneficiario', id);
    return true;
  } catch (error) {
    debugPrint('Error updating beneficiario: $error');
    return false;
  }
}

Future<bool> toggleBeneficiarioStatus(String id, bool activo) async {
  try {
    await _supabase
        .from('Beneficiarios')
        .update({
          'Activo': activo,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('IdBeneficiario', id);
    return true;
  } catch (error) {
    debugPrint('Error toggling beneficiario status: $error');
    return false;
  }
}

Future<bool> addApoyoToBeneficiario(String beneficiarioId, Map<String, dynamic> apoyoData) async {
  try {
    apoyoData['created_at'] = DateTime.now().toIso8601String();
    apoyoData['IdBeneficiario'] = beneficiarioId;
    
    await _supabase.from('Apoyos').insert(apoyoData);
    return true;
  } catch (error) {
    debugPrint('Error adding apoyo to beneficiario: $error');
    return false;
  }
}

// ========== BUSCADOR DE HOMESCREEN (CORREGIDO PARA FILTRO DE FECHA/TEXTO) ==========
Future<List<Map<String, dynamic>>> searchGlobal(
  String? term, {DateTime? searchDate}
) async {
  final List<Map<String, dynamic>> results = [];

  // Si no hay término Y no hay fecha, retorna vacío
  if ((term == null || term.isEmpty) && searchDate == null) return [];

  final searchTerm = term?.trim() ?? '';
  
  // Preparamos el formato de fecha YYYY-MM-DD para campos 'date'
  final dateIso = searchDate != null 
      ? searchDate.toIso8601String().split('T').first 
      : null;

  // =========================================================
  // BÚSQUEDA 1: TABLAS CON FECHA (Comisiones, Evidencias, Apoyos)
  // Se activan si hay searchDate O si hay searchTerm
  // =========================================================

  // ===== COMISIONES (Campos 'date', admite búsqueda por texto o por fecha) =====
  try {
    final List<String> filters = [];
    
    // Filtro 1: Texto
    if (searchTerm.isNotEmpty) {
      filters.addAll([
        'Titulo.ilike.%$searchTerm%',
        'Descripcion.ilike.%$searchTerm%',
      ]);
      
      // Permitir buscar por fecha escrita en el campo de texto (si no se usó el selector)
      final fechaBuscadaPorTexto = DateTime.tryParse(searchTerm);
      if (fechaBuscadaPorTexto != null && searchDate == null) {
        final fechaIsoTexto = fechaBuscadaPorTexto.toIso8601String().split('T').first;
        // La búsqueda por fecha escrita se agrega con AND
        filters.add('and(Fecha_Inicio.lte.$fechaIsoTexto,Fecha_Fin.gte.$fechaIsoTexto)');
      }
    }

    // Filtro 2: Fecha seleccionada con calendario
    if (dateIso != null) {
      // Si hay filtro de fecha, solo buscamos por fecha.
      // Usamos .clear() para eliminar los filtros de texto agregados antes
      filters.clear(); 
      filters.add('and(Fecha_Inicio.lte.$dateIso,Fecha_Fin.gte.$dateIso)');
    }


    if (filters.isNotEmpty) {
      final comisiones = await _supabase
          .from('comisiones') 
          .select()
          .or(filters.join(','));

      for (var c in comisiones) {
        results.add({
          'titulo': c['Titulo'],
          'detalle':
              'Del ${c['Fecha_Inicio'] ?? ''} al ${c['Fecha_Fin'] ?? ''}\n${c['Descripcion'] ?? ''}',
          'tipo': 'comision',
        });
      }
    }
  } catch (e) {
    debugPrint('Error en comisiones: $e');
  }
  
  // ===== EVIDENCIAS (Campo 'date', admite búsqueda por texto o por fecha) =====
  try {
    final List<String> evidenceFilters = [];
    
    // Filtro 1: Texto
    if (searchTerm.isNotEmpty) {
      evidenceFilters.add('Descripcion.ilike.%$searchTerm%');
      
      // Permite que el texto sea una fecha
      final fechaBuscadaPorTexto = DateTime.tryParse(searchTerm);
      if (fechaBuscadaPorTexto != null && searchDate == null) {
        final fechaIsoTexto = fechaBuscadaPorTexto.toIso8601String().split('T').first;
        evidenceFilters.add('Fecha.eq.$fechaIsoTexto');
      }
    }
    
    // Filtro 2: Fecha seleccionada con calendario
    if (dateIso != null) {
       evidenceFilters.clear(); // Limpiamos los filtros anteriores
       evidenceFilters.add('Fecha.eq.$dateIso'); // .eq. funciona para campos 'date'
    }

    if (evidenceFilters.isNotEmpty) {
      final evidencias = await _supabase
          .from('evidencias')
          .select()
          .or(evidenceFilters.join(','));

      for (var e in evidencias) {
        results.add({
          'titulo': e['Descripcion'] ?? 'Sin descripción',
          'detalle': 'Fecha: ${e['Fecha'] ?? ''}\n${e['Url_Archivo'] ?? ''}',
          'tipo': 'evidencia',
        });
      }
    }
  } catch (e) {
    debugPrint('Error en evidencias: $e');
  }

  // ===== APOYOS (Campo 'date', admite búsqueda por texto o por fecha) =====
  try {
    final List<String> apoyoFilters = [];
    
    // Filtro 1: Texto
    if (searchTerm.isNotEmpty) {
      apoyoFilters.add('Nombre.ilike.%$searchTerm%');
      
      // Permite que el texto sea una fecha
      final fechaBuscadaPorTexto = DateTime.tryParse(searchTerm);
      if (fechaBuscadaPorTexto != null && searchDate == null) {
        final fechaIsoTexto = fechaBuscadaPorTexto.toIso8601String().split('T').first;
        apoyoFilters.add('Fecha.eq.$fechaIsoTexto');
      }
    }

    // Filtro 2: Fecha seleccionada con calendario
    if (dateIso != null) {
       apoyoFilters.clear(); // Limpiamos los filtros anteriores
       apoyoFilters.add('Fecha.eq.$dateIso'); // .eq. funciona para campos 'date'
    }
    
    if (apoyoFilters.isNotEmpty) {
      final apoyos = await _supabase
          .from('Apoyos')
          .select()
          .or(apoyoFilters.join(','));

      for (var ap in apoyos) {
        results.add({
          'titulo': ap['Nombre'],
          'detalle': 'Fecha: ${ap['Fecha'] ?? 'N/A'}',
          'tipo': 'apoyo',
        });
      }
    }
  } catch (e) {
    debugPrint('Error en apoyos: $e');
  }


  // =========================================================
  // BÚSQUEDA 2: SOLO TABLAS DE TEXTO (Actividades, Beneficiarios, Usuarios)
  // Estas SECCIONES SOLO SE EJECUTAN SI HAY BÚSQUEDA DE TEXTO.
  // =========================================================

  if (searchTerm.isNotEmpty) {
      // ===== ACTIVIDADES (Solo por texto) =====
      try {
        final actividades = await _supabase
            .from('Actividades')
            .select()
            .ilike('Actividades', '%$searchTerm%'); // Solo busca por texto

        for (var a in actividades) {
          results.add({
            'titulo': a['Actividades'],
            'detalle': 'ID Comisión: ${a['IdComisiones'] ?? 'N/A'}',
            'tipo': 'actividad',
          });
        }
      } catch (e) {
        debugPrint('Error en actividades: $e');
      }

      // ===== BENEFICIARIOS (Solo por texto) =====
      try {
        final beneficiarios = await _supabase
            .from('Beneficiarios')
            .select()
            .or('Nombre.ilike.%$searchTerm%,Apellido.ilike.%$searchTerm%,Curp.ilike.%$searchTerm%');

        for (var b in beneficiarios) {
          results.add({
            'titulo': '${b['Nombre']} ${b['Apellido']}',
            'detalle': b['Curp'] ?? '',
            'tipo': 'beneficiario',
          });
        }
      } catch (e) {
        debugPrint('Error en beneficiarios: $e');
      }

      // ===== USUARIOS (Solo por texto) =====
      try {
        final usuarios = await _supabase
            .from('Usuarios')
            .select()
            .or('Nombre.ilike.%$searchTerm%,Apellido.ilike.%$searchTerm%,Correo.ilike.%$searchTerm%');

        for (var u in usuarios) {
          results.add({
            'titulo': '${u['Nombre']} ${u['Apellido']}',
            'detalle': u['Correo'] ?? '',
            'tipo': 'usuario',
          });
        }
      } catch (e) {
        debugPrint('Error en usuarios: $e');
      }
  }

  return results;
}
}