import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'datos_locales/cache_catalogo.dart';
import 'datos_locales/cache_catalogo_sqlite.dart';
import 'estado/carrito.dart';
import 'estado/proveedor_carrito.dart';
import 'estado/proveedor_foros.dart';
import 'estado/proveedor_pedidos.dart';
import 'estado/proveedor_sesion.dart';
import 'estado/sesion.dart';
import 'estado/almacen_carrito.dart';
import 'pantallas/pantalla_inicio.dart';
import 'repositorios/administracion_repositorio.dart';
import 'repositorios/administracion_repositorio_api.dart';
import 'repositorios/administracion_repositorio_prueba.dart';
import 'repositorios/analisis_catalogo_repositorio.dart';
import 'repositorios/analisis_catalogo_repositorio_api.dart';
import 'repositorios/analisis_catalogo_repositorio_prueba.dart';
import 'repositorios/autenticacion_repositorio.dart';
import 'repositorios/autenticacion_repositorio_api.dart';
import 'repositorios/autenticacion_repositorio_prueba.dart';
import 'repositorios/catalogo_repositorio.dart';
import 'repositorios/catalogo_repositorio_api.dart';
import 'repositorios/catalogo_repositorio_prueba.dart';
import 'repositorios/foros_repositorio.dart';
import 'repositorios/foros_repositorio_api.dart';
import 'repositorios/foros_repositorio_prueba.dart';
import 'repositorios/indicadores_repositorio.dart';
import 'repositorios/indicadores_repositorio_api.dart';
import 'repositorios/indicadores_repositorio_prueba.dart';
import 'repositorios/pedidos_establecimiento_repositorio.dart';
import 'repositorios/pedidos_establecimiento_repositorio_api.dart';
import 'repositorios/pedidos_establecimiento_repositorio_prueba.dart';
import 'repositorios/pedidos_repositorio.dart';
import 'repositorios/pedidos_repositorio_api.dart';
import 'repositorios/pedidos_repositorio_prueba.dart';
import 'repositorios/responsables_repositorio.dart';
import 'repositorios/responsables_repositorio_api.dart';
import 'repositorios/responsables_repositorio_prueba.dart';
import 'tema/tema_app.dart';
import 'widgets/aviso_demostracion.dart';
import 'widgets/aviso_sin_conexion.dart';

// Dirección de la API. Se indica al ejecutar con:
// flutter run --dart-define=URL_API=http://127.0.0.1:8000
// Si no se indica, la app usa los datos de prueba.
const String urlApi = String.fromEnvironment('URL_API');

// La copia local con SQLite solo se usa en Android.
CacheCatalogo? crearCacheCatalogo() {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return CacheCatalogoSqlite();
  }
  return null;
}

CatalogoRepositorio crearRepositorio([CacheCatalogo? cache]) {
  if (urlApi.isEmpty) {
    return CatalogoRepositorioPrueba();
  }
  return CatalogoRepositorioApi(urlBase: urlApi, cache: cache);
}

AutenticacionRepositorio crearRepositorioAutenticacion() {
  if (urlApi.isEmpty) {
    return AutenticacionRepositorioPrueba();
  }
  return AutenticacionRepositorioApi(urlBase: urlApi);
}

AdministracionRepositorio crearRepositorioAdministracion() {
  if (urlApi.isEmpty) {
    return const AdministracionRepositorioPrueba();
  }
  return AdministracionRepositorioApi(urlBase: urlApi);
}

PedidosRepositorio crearRepositorioPedidos() {
  if (urlApi.isEmpty) {
    return const PedidosRepositorioPrueba();
  }
  return PedidosRepositorioApi(urlBase: urlApi);
}

ForosRepositorio crearRepositorioForos() {
  if (urlApi.isEmpty) {
    return const ForosRepositorioPrueba();
  }
  return ForosRepositorioApi(urlBase: urlApi);
}

ResponsablesRepositorio crearRepositorioResponsables() {
  if (urlApi.isEmpty) {
    return const ResponsablesRepositorioPrueba();
  }
  return ResponsablesRepositorioApi(urlBase: urlApi);
}

IndicadoresRepositorio crearRepositorioIndicadores() {
  if (urlApi.isEmpty) {
    return const IndicadoresRepositorioPrueba();
  }
  return IndicadoresRepositorioApi(urlBase: urlApi);
}

AnalisisCatalogoRepositorio crearRepositorioAnalisisCatalogo() {
  if (urlApi.isEmpty) {
    return const AnalisisCatalogoRepositorioPrueba();
  }
  return AnalisisCatalogoRepositorioApi(urlBase: urlApi);
}

PedidosEstablecimientoRepositorio crearRepositorioPedidosRecibidos() {
  if (urlApi.isEmpty) {
    return const PedidosEstablecimientoRepositorioPrueba();
  }
  return PedidosEstablecimientoRepositorioApi(urlBase: urlApi);
}

void main() {
  runApp(const CafeteriasApp());
}

class CafeteriasApp extends StatefulWidget {
  const CafeteriasApp({super.key});

  @override
  State<CafeteriasApp> createState() => _CafeteriasAppState();
}

class _CafeteriasAppState extends State<CafeteriasApp> {
  final Carrito _carrito = Carrito(almacen: AlmacenCarritoPreferencias());
  final Sesion _sesion = Sesion(crearRepositorioAutenticacion());
  final CacheCatalogo? _cache = crearCacheCatalogo();
  late final CatalogoRepositorio _repositorio = crearRepositorio(_cache);
  final AdministracionRepositorio _administracion =
      crearRepositorioAdministracion();
  final PedidosRepositorio _pedidos = crearRepositorioPedidos();
  final ForosRepositorio _foros = crearRepositorioForos();
  final ResponsablesRepositorio _responsables = crearRepositorioResponsables();
  final IndicadoresRepositorio _indicadores = crearRepositorioIndicadores();
  final AnalisisCatalogoRepositorio _analisisCatalogo =
      crearRepositorioAnalisisCatalogo();
  final PedidosEstablecimientoRepositorio _pedidosRecibidos =
      crearRepositorioPedidosRecibidos();

  @override
  void dispose() {
    _carrito.dispose();
    _sesion.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _carrito.restaurar();
  }

  @override
  Widget build(BuildContext context) {
    return ProveedorSesion(
      sesion: _sesion,
      child: ProveedorCarrito(
        carrito: _carrito,
        child: ProveedorPedidos(
          repositorio: _pedidos,
          child: ProveedorForos(
            repositorio: _foros,
            child: MaterialApp(
              title: 'Cafeterías UAA',
              debugShowCheckedModeBanner: false,
              theme: TemaApp.claro,
              builder: (context, child) {
                Widget contenido = child ?? const SizedBox.shrink();
                final cache = _cache;
                if (cache != null) {
                  contenido = AvisoSinConexion(
                    copiaLocalDesde: cache.copiaLocalDesde,
                    child: contenido,
                  );
                }
                // Sin URL_API la app usa los datos de prueba.
                if (urlApi.isEmpty) {
                  contenido = AvisoDemostracion(child: contenido);
                }
                return contenido;
              },
              home: PantallaInicio(
                repositorio: _repositorio,
                administracion: _administracion,
                responsables: _responsables,
                indicadores: _indicadores,
                analisisCatalogo: _analisisCatalogo,
                pedidosRecibidos: _pedidosRecibidos,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
