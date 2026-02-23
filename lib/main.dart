//Miguel
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ClassMateApp());
}

// COLORES
class AppColors {
  static const primary = Color(0xFF7B2FBE);
  static const accent = Color(0xFFE8403A);
  static const background = Color(0xFFF2EFFA);
  static const surface = Colors.white;
  static const textPrimary = Color(0xFF1A1A2E);
  static const textSecondary = Color(0xFF6B6B80);

  static Color progressColor(double pct) {
    if (pct < 0.4) return const Color(0xFFE8403A);
    if (pct < 0.7) return const Color(0xFFF5A623);
    return const Color(0xFF27AE60);
  }
}

// MODELOS (Miguel)
class Periodo {
  String id, nombre;
  Periodo({required this.id, required this.nombre});
  Map<String, dynamic> toJson() => {'id': id, 'nombre': nombre};
  factory Periodo.fromJson(Map<String, dynamic> j) =>
      Periodo(id: j['id'], nombre: j['nombre']);
}

class Docente {
  String id, nombreCompleto, correo;
  Docente({required this.id, required this.nombreCompleto, required this.correo});
  Map<String, dynamic> toJson() =>
      {'id': id, 'nombreCompleto': nombreCompleto, 'correo': correo};
  factory Docente.fromJson(Map<String, dynamic> j) =>
      Docente(id: j['id'], nombreCompleto: j['nombreCompleto'], correo: j['correo']);
}

class Asignatura {
  String id, nombre, periodoId, docenteId;
  double acumulado;
  Asignatura({required this.id, required this.nombre, required this.acumulado,
      required this.periodoId, required this.docenteId});
  Map<String, dynamic> toJson() => {'id': id, 'nombre': nombre,
      'acumulado': acumulado, 'periodoId': periodoId, 'docenteId': docenteId};
  factory Asignatura.fromJson(Map<String, dynamic> j) => Asignatura(
      id: j['id'], nombre: j['nombre'],
      acumulado: (j['acumulado'] as num).toDouble(),
      periodoId: j['periodoId'], docenteId: j['docenteId']);
}

// estado: 0=pendiente, 1=completada, 2=anulada
class Actividad {
  String id, titulo, descripcion, asignaturaId;
  DateTime fechaEntrega;
  double valor, puntaje;
  int estado;
  Actividad({required this.id, required this.titulo, required this.descripcion,
      required this.fechaEntrega, required this.valor, required this.puntaje,
      required this.estado, required this.asignaturaId});

  Map<String, dynamic> toJson() => {'id': id, 'titulo': titulo,
      'descripcion': descripcion, 'fechaEntrega': fechaEntrega.toIso8601String(),
      'valor': valor, 'puntaje': puntaje, 'estado': estado, 'asignaturaId': asignaturaId};

  factory Actividad.fromJson(Map<String, dynamic> j) => Actividad(
      id: j['id'], titulo: j['titulo'], descripcion: j['descripcion'],
      fechaEntrega: DateTime.parse(j['fechaEntrega']),
      valor: (j['valor'] as num).toDouble(), puntaje: (j['puntaje'] as num).toDouble(),
      estado: j['estado'], asignaturaId: j['asignaturaId']);

  String get tiempoRestante {
    final d = fechaEntrega.difference(DateTime.now());
    if (d.isNegative) return 'Vencida';
    if (d.inHours < 24) return '${d.inHours}h restantes';
    return '${d.inDays} días restantes';
  }
}

// ALMACENAMIENTO (Miguel)
class StorageService {
  static const _kPeriodos = 'periodos';
  static const _kDocentes = 'docentes';
  static const _kAsignaturas = 'asignaturas';
  static const _kActividades = 'actividades';
  static const _kPeriodoActivo = 'periodoActivo';

  static Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  static Future<List<T>> _load<T>(String key, T Function(Map<String, dynamic>) fromJson) async {
    final raw = (await _prefs).getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => fromJson(e)).toList();
  }

  static Future<void> _save(String key, List<dynamic> data) async =>
      (await _prefs).setString(key, jsonEncode(data));

  static Future<List<Periodo>> loadPeriodos() => _load(_kPeriodos, Periodo.fromJson);
  static Future<void> savePeriodos(List<Periodo> d) => _save(_kPeriodos, d.map((e) => e.toJson()).toList());

  static Future<List<Docente>> loadDocentes() => _load(_kDocentes, Docente.fromJson);
  static Future<void> saveDocentes(List<Docente> d) => _save(_kDocentes, d.map((e) => e.toJson()).toList());

  static Future<List<Asignatura>> loadAsignaturas() => _load(_kAsignaturas, Asignatura.fromJson);
  static Future<void> saveAsignaturas(List<Asignatura> d) => _save(_kAsignaturas, d.map((e) => e.toJson()).toList());

  static Future<List<Actividad>> loadActividades() => _load(_kActividades, Actividad.fromJson);
  static Future<void> saveActividades(List<Actividad> d) => _save(_kActividades, d.map((e) => e.toJson()).toList());

  static Future<String?> loadPeriodoActivo() async => (await _prefs).getString(_kPeriodoActivo);
  static Future<void> savePeriodoActivo(String id) async => (await _prefs).setString(_kPeriodoActivo, id);
}

// ESTADO GLOBAL
class AppState extends ChangeNotifier {
  List<Periodo> periodos = [];
  List<Docente> docentes = [];
  List<Asignatura> asignaturas = [];
  List<Actividad> actividades = [];
  String? periodoActivoId;
  final _uuid = const Uuid();
  String get newId => _uuid.v4();

  Periodo? get periodoActivo => periodos.where((p) => p.id == periodoActivoId).isNotEmpty
      ? periodos.firstWhere((p) => p.id == periodoActivoId)
      : periodos.isNotEmpty ? periodos.first : null;

  List<Asignatura> get asignaturasActivas => periodoActivo == null
      ? [] : asignaturas.where((a) => a.periodoId == periodoActivo!.id).toList();

  Docente? docenteDe(Asignatura a) =>
      docentes.where((d) => d.id == a.docenteId).isNotEmpty
          ? docentes.firstWhere((d) => d.id == a.docenteId) : null;

  List<Actividad> actividadesDe(String asignaturaId) =>
      actividades.where((a) => a.asignaturaId == asignaturaId).toList();

  Future<void> load() async {
    periodos = await StorageService.loadPeriodos();
    docentes = await StorageService.loadDocentes();
    asignaturas = await StorageService.loadAsignaturas();
    actividades = await StorageService.loadActividades();
    periodoActivoId = await StorageService.loadPeriodoActivo();
    if (periodos.isEmpty) _seedDemo();
    notifyListeners();
  }

  void _seedDemo() {
    final pId = newId; final dId = newId;
    final a1 = newId; final a2 = newId;
    periodos = [Periodo(id: pId, nombre: 'Otoño 2025')];
    periodoActivoId = pId;
    docentes = [Docente(id: dId, nombreCompleto: 'Álvaro Alvarado Solís', correo: 'alvarob@example.com')];
    asignaturas = [
      Asignatura(id: a1, nombre: 'Inglés III', acumulado: 25, periodoId: pId, docenteId: dId),
      Asignatura(id: a2, nombre: 'Arquitectura de Software', acumulado: 70, periodoId: pId, docenteId: dId),
    ];
    actividades = [
      Actividad(id: newId, titulo: 'Participación en foro', descripcion: 'Participar en el foro del curso.',
          fechaEntrega: DateTime.now().add(const Duration(days: 3)), valor: 10, puntaje: 0, estado: 0, asignaturaId: a1),
      Actividad(id: newId, titulo: 'Presentación de proyecto', descripcion: 'Presentar el proyecto final.',
          fechaEntrega: DateTime.now().add(const Duration(days: 5)), valor: 15, puntaje: 0, estado: 0, asignaturaId: a2),
    ];
    _saveAll();
  }

  Future<void> _saveAll() async {
    await StorageService.savePeriodos(periodos);
    await StorageService.saveDocentes(docentes);
    await StorageService.saveAsignaturas(asignaturas);
    await StorageService.saveActividades(actividades);
    if (periodoActivoId != null) await StorageService.savePeriodoActivo(periodoActivoId!);
  }

  void _recalcAcumulado(String asignaturaId) {
    final idx = asignaturas.indexWhere((a) => a.id == asignaturaId);
    if (idx == -1) return;
    final acts = actividades.where((a) => a.asignaturaId == asignaturaId && a.estado == 1).toList();
    if (acts.isEmpty) { asignaturas[idx].acumulado = 0; return; }
    final totalValor = acts.fold<double>(0, (s, a) => s + a.valor);
    final totalPuntaje = acts.fold<double>(0, (s, a) => s + a.puntaje);
    asignaturas[idx].acumulado = totalValor > 0 ? (totalPuntaje / totalValor) * 100 : 0;
  }

  Future<void> addPeriodo(String nombre) async {
    periodos.add(Periodo(id: newId, nombre: nombre));
    await StorageService.savePeriodos(periodos);
    notifyListeners();
  }

  Future<void> setPeriodoActivo(String id) async {
    periodoActivoId = id;
    await StorageService.savePeriodoActivo(id);
    notifyListeners();
  }

  Future<void> deletePeriodo(String id) async {
    periodos.removeWhere((p) => p.id == id);
    if (periodoActivoId == id) periodoActivoId = periodos.isNotEmpty ? periodos.first.id : null;
    await _saveAll();
    notifyListeners();
  }

  Future<void> addDocente(String nombre, String correo) async {
    docentes.add(Docente(id: newId, nombreCompleto: nombre, correo: correo));
    await StorageService.saveDocentes(docentes);
    notifyListeners();
  }

  Future<void> addAsignatura(String nombre, String periodoId, String docenteId) async {
    asignaturas.add(Asignatura(id: newId, nombre: nombre, acumulado: 0, periodoId: periodoId, docenteId: docenteId));
    await StorageService.saveAsignaturas(asignaturas);
    notifyListeners();
  }

  Future<void> deleteAsignatura(String id) async {
    asignaturas.removeWhere((a) => a.id == id);
    actividades.removeWhere((a) => a.asignaturaId == id);
    await StorageService.saveAsignaturas(asignaturas);
    await StorageService.saveActividades(actividades);
    notifyListeners();
  }

  Future<void> addActividad({required String titulo, required String descripcion,
      required DateTime fechaEntrega, required double valor, required String asignaturaId}) async {
    actividades.add(Actividad(id: newId, titulo: titulo, descripcion: descripcion,
        fechaEntrega: fechaEntrega, valor: valor, puntaje: 0, estado: 0, asignaturaId: asignaturaId));
    await StorageService.saveActividades(actividades);
    notifyListeners();
  }

  Future<void> completarActividad(String id, double puntaje) async {
    final idx = actividades.indexWhere((a) => a.id == id);
    if (idx == -1) return;
    actividades[idx].estado = 1;
    actividades[idx].puntaje = puntaje;
    _recalcAcumulado(actividades[idx].asignaturaId);
    await StorageService.saveActividades(actividades);
    await StorageService.saveAsignaturas(asignaturas);
    notifyListeners();
  }

  Future<void> anularActividad(String id) async {
    final idx = actividades.indexWhere((a) => a.id == id);
    if (idx == -1) return;
    actividades[idx].estado = 2;
    await StorageService.saveActividades(actividades);
    notifyListeners();
  }

  Future<void> deleteActividad(String id) async {
    final asigId = actividades.firstWhere((a) => a.id == id).asignaturaId;
    actividades.removeWhere((a) => a.id == id);
    _recalcAcumulado(asigId);
    await StorageService.saveActividades(actividades);
    await StorageService.saveAsignaturas(asignaturas);
    notifyListeners();
  }
}

// PROVIDER
class AppStateProvider extends InheritedNotifier<AppState> {
  const AppStateProvider({super.key, required AppState appState, required super.child})
      : super(notifier: appState);
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppStateProvider>()!.notifier!;
}

// ROOT APP
class ClassMateApp extends StatefulWidget {
  const ClassMateApp({super.key});
  @override
  State<ClassMateApp> createState() => _ClassMateAppState();
}

class _ClassMateAppState extends State<ClassMateApp> {
  final _state = AppState();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _state.load().then((_) => setState(() => _loading = false));
  }

  @override
  Widget build(BuildContext context) {
    return AppStateProvider(
      appState: _state,
      child: MaterialApp(
        title: 'ClassMate',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: AppColors.primary,
          scaffoldBackgroundColor: AppColors.background,
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
              backgroundColor: AppColors.primary, foregroundColor: Colors.white, elevation: 0),
        ),
        home: _loading
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : const MainNavigator(),
      ),
    );
  }
}

// NAVEGACIÓN PRINCIPAL
class MainNavigator extends StatefulWidget {
  const MainNavigator({super.key});
  @override
  State<MainNavigator> createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> {
  int _idx = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _idx, children: const [ActividadesScreen(), AsignaturasScreen()]),
      bottomNavigationBar: Container(
        color: AppColors.primary,
        child: SafeArea(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _NavBtn(icon: Icons.check_box_outlined, label: 'Actividades',
                  selected: _idx == 0, onTap: () => setState(() => _idx = 0)),
              _NavBtn(icon: Icons.menu_book_rounded, label: 'Asignaturas',
                  selected: _idx == 1, onTap: () => setState(() => _idx = 1)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _NavBtn({required this.icon, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 24),
          decoration: BoxDecoration(
            color: selected ? Colors.white24 : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: Colors.white),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ]),
        ),
      );
}

// PANTALLA ACTIVIDADES
class ActividadesScreen extends StatefulWidget {
  const ActividadesScreen({super.key});
  @override
  State<ActividadesScreen> createState() => _ActividadesScreenState();
}

class _ActividadesScreenState extends State<ActividadesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  String _query = '';

  @override
  void initState() { super.initState(); _tabs = TabController(length: 3, vsync: this); }
  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  List<Actividad> _filtered(List<Actividad> list, int estado) => list
      .where((a) => a.estado == estado && a.titulo.toLowerCase().contains(_query.toLowerCase()))
      .toList()..sort((a, b) => a.fechaEntrega.compareTo(b.fechaEntrega));

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Text('Actividades', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _TabRow(controller: _tabs)),
        const SizedBox(height: 10),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _SearchBar(hint: 'Buscar actividad', onChanged: (v) => setState(() => _query = v))),
        const SizedBox(height: 8),
        Expanded(child: TabBarView(controller: _tabs, children: [0, 1, 2].map((e) => _ActividadesList(
          actividades: _filtered(state.actividades, e),
          onDelete: (id) => state.deleteActividad(id),
          onTap: (a) => Navigator.push(context, MaterialPageRoute(
              builder: (_) => ActividadDetalleScreen(actividad: a, appState: state))),
        )).toList())),
      ])),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => ActividadFormScreen(asignaturas: state.asignaturas))),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

class _ActividadesList extends StatelessWidget {
  final List<Actividad> actividades;
  final void Function(String) onDelete;
  final void Function(Actividad) onTap;
  const _ActividadesList({required this.actividades, required this.onDelete, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (actividades.isEmpty) {
      return const Center(child: Text('Sin actividades', style: TextStyle(color: AppColors.textSecondary)));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      itemCount: actividades.length,
      itemBuilder: (_, i) => _ActividadCard(actividad: actividades[i], onDelete: onDelete, onTap: onTap),
    );
  }
}

class _ActividadCard extends StatelessWidget {
  final Actividad actividad;
  final void Function(String) onDelete;
  final void Function(Actividad) onTap;
  const _ActividadCard({required this.actividad, required this.onDelete, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => onTap(actividad),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)]),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(actividad.titulo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 6),
              Row(children: [
                Text('Valor: ${actividad.valor.toStringAsFixed(0)} pts.',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                const Spacer(),
                Text(actividad.tiempoRestante,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              ]),
            ])),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => showDialog(context: context, builder: (_) => AlertDialog(
                title: const Text('Eliminar actividad'),
                content: Text('¿Eliminar "${actividad.titulo}"?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
                  TextButton(onPressed: () { Navigator.pop(context); onDelete(actividad.id); },
                      child: const Text('Eliminar', style: TextStyle(color: AppColors.accent))),
                ],
              )),
              child: const Icon(Icons.delete_outline, color: AppColors.accent),
            ),
          ]),
        ),
      );
}

// DETALLE ACTIVIDAD
class ActividadDetalleScreen extends StatelessWidget {
  final Actividad actividad;
  final AppState appState;
  const ActividadDetalleScreen({super.key, required this.actividad, required this.appState});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de actividad')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _InfoTile(label: 'Título', value: actividad.titulo),
          _InfoTile(label: 'Descripción', value: actividad.descripcion),
          _InfoTile(label: 'Fecha de entrega',
              value: DateFormat('dd/MM/yyyy').format(actividad.fechaEntrega)),
          _InfoTile(label: 'Valor', value: '${actividad.valor.toStringAsFixed(0)} pts.'),
          _InfoTile(label: 'Tiempo restante', value: actividad.tiempoRestante),
          if (actividad.puntaje > 0)
            _InfoTile(label: 'Puntaje obtenido', value: '${actividad.puntaje.toStringAsFixed(0)} pts.'),
          if (actividad.estado == 0) ...[
            const SizedBox(height: 24),
            Row(children: [
              Expanded(child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF27AE60)),
                onPressed: () => _showCompletar(context),
                icon: const Icon(Icons.check, color: Colors.white),
                label: const Text('Completar', style: TextStyle(color: Colors.white)),
              )),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.textSecondary),
                onPressed: () { appState.anularActividad(actividad.id); Navigator.pop(context); },
                icon: const Icon(Icons.cancel_outlined, color: Colors.white),
                label: const Text('Anular', style: TextStyle(color: Colors.white)),
              )),
            ]),
          ],
        ]),
      ),
    );
  }

  void _showCompletar(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Registrar puntaje'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Puntaje obtenido')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        ElevatedButton(onPressed: () {
          appState.completarActividad(actividad.id, double.tryParse(ctrl.text) ?? 0);
          Navigator.pop(context); Navigator.pop(context);
        }, child: const Text('Guardar')),
      ],
    ));
  }
}

class _InfoTile extends StatelessWidget {
  final String label, value;
  const _InfoTile({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold,
              color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 4),
          Container(width: double.infinity, padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10)),
              child: Text(value, style: const TextStyle(fontSize: 15))),
        ]),
      );
}

// FORM NUEVA ACTIVIDAD
class ActividadFormScreen extends StatefulWidget {
  final List<Asignatura> asignaturas;
  const ActividadFormScreen({super.key, required this.asignaturas});
  @override
  State<ActividadFormScreen> createState() => _ActividadFormScreenState();
}

class _ActividadFormScreenState extends State<ActividadFormScreen> {
  final _titulo = TextEditingController();
  final _desc = TextEditingController();
  final _valor = TextEditingController(text: '0');
  DateTime? _fecha;
  String? _asignaturaId;

  @override
  void dispose() { _titulo.dispose(); _desc.dispose(); _valor.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva actividad')),
      body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Field(label: 'Título', controller: _titulo),
          const SizedBox(height: 14),
          _Field(label: 'Descripción', controller: _desc, maxLines: 3),
          const SizedBox(height: 14),
          _Field(label: 'Valor máximo', controller: _valor, inputType: TextInputType.number),
          const SizedBox(height: 14),
          _LabelBox(label: 'Fecha de entrega', child: GestureDetector(
            onTap: () async {
              final d = await showDatePicker(context: context,
                  initialDate: DateTime.now().add(const Duration(days: 1)),
                  firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
              if (d != null) setState(() => _fecha = d);
            },
            child: Text(_fecha == null ? 'Clic para seleccionar'
                : DateFormat('dd/MM/yyyy').format(_fecha!),
                style: TextStyle(color: _fecha == null ? AppColors.textSecondary : AppColors.textPrimary)),
          )),
          const SizedBox(height: 14),
          _LabelBox(label: 'Asignatura', child: DropdownButton<String>(
            isExpanded: true, underline: const SizedBox(), value: _asignaturaId,
            hint: const Text('Seleccionar', style: TextStyle(color: AppColors.textSecondary)),
            items: widget.asignaturas.map((a) =>
                DropdownMenuItem(value: a.id, child: Text(a.nombre))).toList(),
            onChanged: (v) => setState(() => _asignaturaId = v),
          )),
          const SizedBox(height: 28),
          SizedBox(width: double.infinity, child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: () {
              if (_titulo.text.isEmpty || _fecha == null || _asignaturaId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Completa todos los campos')));
                return;
              }
              state.addActividad(titulo: _titulo.text, descripcion: _desc.text,
                  fechaEntrega: _fecha!, valor: double.tryParse(_valor.text) ?? 0,
                  asignaturaId: _asignaturaId!);
              Navigator.pop(context);
            },
            child: const Text('Guardar', style: TextStyle(color: Colors.white, fontSize: 16)),
          )),
        ],
      )),
    );
  }
}

// PANTALLA ASIGNATURAS
class AsignaturasScreen extends StatefulWidget {
  const AsignaturasScreen({super.key});
  @override
  State<AsignaturasScreen> createState() => _AsignaturasScreenState();
}

class _AsignaturasScreenState extends State<AsignaturasScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    final periodo = state.periodoActivo;
    final lista = state.asignaturasActivas
        .where((a) => a.nombre.toLowerCase().contains(_query.toLowerCase())).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 0), child: Row(children: [
          const Expanded(child: Text('Asignaturas',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold))),
          GestureDetector(
            onTap: () => _showPeriodos(context, state),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(20)),
              child: Text(periodo?.nombre ?? 'Sin periodo',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ),
        ])),
        const SizedBox(height: 12),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _SearchBar(hint: 'Buscar asignatura', onChanged: (v) => setState(() => _query = v))),
        const SizedBox(height: 8),
        Expanded(child: lista.isEmpty
            ? const Center(child: Text('Sin asignaturas', style: TextStyle(color: AppColors.textSecondary)))
            : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                itemCount: lista.length,
                itemBuilder: (_, i) => _AsignaturaCard(
                  asignatura: lista[i],
                  onDelete: () { state.deleteAsignatura(lista[i].id); setState(() {}); },
                  onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => AsignaturaDetalleScreen(asignatura: lista[i]))),
                ),
              )),
      ])),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AsignaturaFormScreen())),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showPeriodos(BuildContext context, AppState state) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const Text('Periodos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Spacer(),
            IconButton(icon: const Icon(Icons.add, color: AppColors.primary),
                onPressed: () => _addPeriodo(ctx, state, setS)),
          ]),
          const Divider(),
          ...state.periodos.map((p) => ListTile(
            title: Text(p.nombre),
            trailing: state.periodoActivoId == p.id
                ? const Icon(Icons.check, color: AppColors.primary)
                : IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.accent),
                    onPressed: () { state.deletePeriodo(p.id); setS(() {}); }),
            onTap: () { state.setPeriodoActivo(p.id); Navigator.pop(ctx); setState(() {}); },
          )),
        ]),
      )),
    );
  }

  void _addPeriodo(BuildContext context, AppState state, StateSetter setS) {
    final ctrl = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Nuevo periodo'),
      content: TextField(controller: ctrl,
          decoration: const InputDecoration(labelText: 'Ej: Primavera 2026')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        ElevatedButton(onPressed: () async {
          if (ctrl.text.isEmpty) return;
          await state.addPeriodo(ctrl.text);
          setS(() {}); Navigator.pop(context);
        }, child: const Text('Crear')),
      ],
    ));
  }
}

class _AsignaturaCard extends StatelessWidget {
  final Asignatura asignatura;
  final VoidCallback onDelete, onTap;
  const _AsignaturaCard({required this.asignatura, required this.onDelete, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final pct = (asignatura.acumulado / 100).clamp(0.0, 1.0);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(asignatura.nombre,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
            GestureDetector(onTap: onDelete,
                child: const Icon(Icons.delete_outline, color: AppColors.accent)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: pct, minHeight: 8,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation(AppColors.progressColor(pct))),
            )),
            const SizedBox(width: 10),
            Text('${asignatura.acumulado.toStringAsFixed(0)}%',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ]),
      ),
    );
  }
}

// DETALLE ASIGNATURA
class AsignaturaDetalleScreen extends StatefulWidget {
  final Asignatura asignatura;
  const AsignaturaDetalleScreen({super.key, required this.asignatura});
  @override
  State<AsignaturaDetalleScreen> createState() => _AsignaturaDetalleScreenState();
}

class _AsignaturaDetalleScreenState extends State<AsignaturaDetalleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  String _query = '';

  @override
  void initState() { super.initState(); _tabs = TabController(length: 3, vsync: this); }
  @override
  void dispose() { _tabs.dispose(); super.dispose(); }

  List<Actividad> _filtered(List<Actividad> list, int estado) => list
      .where((a) => a.estado == estado && a.titulo.toLowerCase().contains(_query.toLowerCase()))
      .toList()..sort((a, b) => a.fechaEntrega.compareTo(b.fechaEntrega));

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    final docente = state.docenteDe(widget.asignatura);
    final acts = state.actividadesDe(widget.asignatura.id);
    final periodo = state.periodos.where((p) => p.id == widget.asignatura.periodoId)
        .map((p) => p.nombre).firstOrNull ?? '';
    final pct = (widget.asignatura.acumulado / 100).clamp(0.0, 1.0);

    return Scaffold(
      body: SafeArea(child: Column(children: [
        Container(color: AppColors.primary, padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
            child: Row(children: [
              IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context)),
              Expanded(child: Text(widget.asignatura.nombre,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))),
            ])),
        Expanded(child: SingleChildScrollView(child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Align(alignment: Alignment.centerRight,
                  child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(20)),
                      child: Text(periodo, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))))),
          if (docente != null)
            Padding(padding: const EdgeInsets.all(20),
                child: Container(width: double.infinity, padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Info. del docente',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 8),
                      Text('Nombre: ${docente.nombreCompleto}'),
                      const SizedBox(height: 4),
                      Text('E-mail: ${docente.correo}',
                          style: const TextStyle(color: AppColors.primary)),
                    ]))),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _TabRow(controller: _tabs)),
          const SizedBox(height: 10),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SearchBar(hint: 'Buscar actividad', onChanged: (v) => setState(() => _query = v))),
          const SizedBox(height: 8),
          SizedBox(height: 280, child: TabBarView(controller: _tabs,
              children: [0, 1, 2].map((e) => _ActividadesList(
                actividades: _filtered(acts, e),
                onDelete: (id) => state.deleteActividad(id),
                onTap: (a) => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ActividadDetalleScreen(actividad: a, appState: state))),
              )).toList())),
          Padding(padding: const EdgeInsets.all(20), child: Column(children: [
            Text('Acumulado: ${widget.asignatura.acumulado.toStringAsFixed(0)}%',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ClipRRect(borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(value: pct, minHeight: 8,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation(AppColors.progressColor(pct)))),
          ])),
        ]))),
      ])),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => ActividadFormScreen(asignaturas: [widget.asignatura]))),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

// FORM NUEVA ASIGNATURA
class AsignaturaFormScreen extends StatefulWidget {
  const AsignaturaFormScreen({super.key});
  @override
  State<AsignaturaFormScreen> createState() => _AsignaturaFormScreenState();
}

class _AsignaturaFormScreenState extends State<AsignaturaFormScreen> {
  final _nombre = TextEditingController();
  String? _periodoId, _docenteId;

  @override
  void dispose() { _nombre.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final state = AppStateProvider.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva asignatura')),
      body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Field(label: 'Nombre', controller: _nombre),
          const SizedBox(height: 14),
          _LabelBox(label: 'Temporada', child: Row(children: [
            Expanded(child: DropdownButton<String>(
              isExpanded: true, underline: const SizedBox(), value: _periodoId,
              hint: const Text('Seleccionar', style: TextStyle(color: AppColors.textSecondary)),
              items: state.periodos.map((p) =>
                  DropdownMenuItem(value: p.id, child: Text(p.nombre))).toList(),
              onChanged: (v) => setState(() => _periodoId = v),
            )),
            IconButton(icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                onPressed: () => _addPeriodo(context, state)),
          ])),
          const SizedBox(height: 14),
          _LabelBox(label: 'Docente', child: Row(children: [
            Expanded(child: DropdownButton<String>(
              isExpanded: true, underline: const SizedBox(), value: _docenteId,
              hint: const Text('Seleccionar', style: TextStyle(color: AppColors.textSecondary)),
              items: state.docentes.map((d) =>
                  DropdownMenuItem(value: d.id, child: Text(d.nombreCompleto))).toList(),
              onChanged: (v) => setState(() => _docenteId = v),
            )),
            IconButton(icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                onPressed: () => _addDocente(context, state)),
          ])),
          const SizedBox(height: 28),
          Align(alignment: Alignment.centerRight, child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: () {
              if (_nombre.text.isEmpty || _periodoId == null || _docenteId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Completa todos los campos')));
                return;
              }
              state.addAsignatura(_nombre.text, _periodoId!, _docenteId!);
              Navigator.pop(context);
            },
            child: const Text('Guardar', style: TextStyle(color: Colors.white, fontSize: 16)),
          )),
        ],
      )),
    );
  }

  void _addPeriodo(BuildContext context, AppState state) {
    final ctrl = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Nuevo periodo'),
      content: TextField(controller: ctrl,
          decoration: const InputDecoration(labelText: 'Ej: Primavera 2026')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        ElevatedButton(onPressed: () async {
          if (ctrl.text.isEmpty) return;
          await state.addPeriodo(ctrl.text);
          setState(() => _periodoId = state.periodos.last.id);
          Navigator.pop(context);
        }, child: const Text('Crear')),
      ],
    ));
  }

  void _addDocente(BuildContext context, AppState state) {
    final nombre = TextEditingController();
    final correo = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('Nuevo docente'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nombre, decoration: const InputDecoration(labelText: 'Nombre completo')),
        const SizedBox(height: 8),
        TextField(controller: correo, decoration: const InputDecoration(labelText: 'Correo')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        ElevatedButton(onPressed: () async {
          if (nombre.text.isEmpty) return;
          await state.addDocente(nombre.text, correo.text);
          setState(() => _docenteId = state.docentes.last.id);
          Navigator.pop(context);
        }, child: const Text('Agregar')),
      ],
    ));
  }
}

// WIDGETS REUTILIZABLES
class _TabRow extends StatefulWidget {
  final TabController controller;
  const _TabRow({required this.controller});
  @override
  State<_TabRow> createState() => _TabRowState();
}

class _TabRowState extends State<_TabRow> {
  @override
  void initState() { super.initState(); widget.controller.addListener(() => setState(() {})); }

  @override
  Widget build(BuildContext context) => Row(children: [
    _chip('Pendientes', 0), const SizedBox(width: 8),
    _chip('Completadas', 1), const SizedBox(width: 8),
    _chip('Anuladas', 2),
  ]);

  Widget _chip(String label, int idx) {
    final sel = widget.controller.index == idx;
    return GestureDetector(
      onTap: () => widget.controller.animateTo(idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: sel ? AppColors.textPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: sel ? AppColors.textPrimary : Colors.grey[400]!),
        ),
        child: Text(label, style: TextStyle(
            color: sel ? Colors.white : AppColors.textSecondary,
            fontWeight: FontWeight.w600, fontSize: 12)),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final String hint;
  final void Function(String) onChanged;
  const _SearchBar({required this.hint, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)]),
        child: TextField(onChanged: onChanged, decoration: InputDecoration(
          hintText: hint, hintStyle: const TextStyle(color: AppColors.textSecondary),
          prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        )),
      );
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final int maxLines;
  final TextInputType? inputType;
  const _Field({required this.label, required this.controller,
      this.maxLines = 1, this.inputType});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(fontWeight: FontWeight.w600,
        color: AppColors.textSecondary, fontSize: 13)),
    const SizedBox(height: 6),
    Container(decoration: BoxDecoration(color: AppColors.surface,
        borderRadius: BorderRadius.circular(12)),
        child: TextField(controller: controller, maxLines: maxLines, keyboardType: inputType,
            decoration: const InputDecoration(border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12)))),
  ]);
}

class _LabelBox extends StatelessWidget {
  final String label;
  final Widget child;
  const _LabelBox({required this.label, required this.child});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(fontWeight: FontWeight.w600,
        color: AppColors.textSecondary, fontSize: 13)),
    const SizedBox(height: 6),
    Container(width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
        child: child),
  ]);
}