import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'cache_catalogo.dart';

// Copia del catálogo en una base SQLite del dispositivo (Android).
class CacheCatalogoSqlite extends CacheCatalogo {
  static const String _tabla = 'catalogo_copia';

  Database? _base;

  Future<Database> _abrir() async {
    return _base ??= await openDatabase(
      p.join(await getDatabasesPath(), 'cafeterias_uaa.db'),
      version: 1,
      onCreate: (base, version) => base.execute('''
        CREATE TABLE $_tabla (
          clave TEXT PRIMARY KEY,
          datos TEXT NOT NULL,
          guardado_en TEXT NOT NULL
        )
      '''),
    );
  }

  @override
  Future<void> guardar(String clave, List<dynamic> datos) async {
    final base = await _abrir();
    // La clave es única: si ya existe, se reemplaza y no se duplica.
    await base.insert(_tabla, {
      'clave': clave,
      'datos': jsonEncode(datos),
      'guardado_en': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<CopiaGuardada?> obtener(String clave) async {
    final base = await _abrir();
    final filas = await base.query(
      _tabla,
      where: 'clave = ?',
      whereArgs: [clave],
    );
    if (filas.isEmpty) return null;

    final fila = filas.first;
    return CopiaGuardada(
      datos: jsonDecode(fila['datos'] as String) as List<dynamic>,
      guardadoEn: DateTime.parse(fila['guardado_en'] as String),
    );
  }
}
