import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:workmanager/workmanager.dart';

import 'firebase_options.dart';
import 'screens/lists_screen.dart';
import 'services/category_learning.dart';
import 'services/firestore_repository.dart';
import 'services/followed_lists_store.dart';
import 'services/font_controller.dart';
import 'services/home_widget_service.dart';
import 'services/share_service.dart';
import 'services/widget_background.dart';
import 'state/followed_lists_controller.dart';

/// Chiave globale per mostrare SnackBar anche da fuori l'albero dei widget.
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

const Color kBrandBlueGrey = Color(0xFF546E7A);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _setupWidgetBackground();
  runApp(const MyListApp());
}

/// Registra il task periodico che aggiorna il widget della home anche ad app
/// chiusa (solo Android; su altre piattaforme è saltato).
Future<void> _setupWidgetBackground() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await Workmanager().initialize(callbackDispatcher);
    await Workmanager().registerPeriodicTask(
      kWidgetRefreshTask,
      kWidgetRefreshTask,
      frequency: const Duration(minutes: 15),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  } catch (_) {
    // Piattaforma senza WorkManager o registrazione fallita: si prosegue
    // comunque con l'aggiornamento in foreground.
  }
}

class MyListApp extends StatefulWidget {
  const MyListApp({super.key});

  @override
  State<MyListApp> createState() => _MyListAppState();
}

class _MyListAppState extends State<MyListApp> {
  late final ShareService _shareService;
  late final FontController _fontController;
  late final FirestoreRepository _repo;
  late final FollowedListsController _listsController;
  late final CategoryLearning _categoryLearning;
  late final HomeWidgetService _homeWidget;
  late final Future<void> _bootstrap;

  @override
  void initState() {
    super.initState();
    _shareService = ShareService()..init();
    _fontController = FontController()..init();
    _repo = FirestoreRepository();
    _listsController =
        FollowedListsController(_repo, FollowedListsStore())..init();
    _categoryLearning = CategoryLearning()..load();
    _homeWidget = HomeWidgetService();
    // Il widget della home si aggancia alla preferita solo dopo che Firebase è
    // pronto (le query Firestore richiedono l'inizializzazione completata).
    _bootstrap = _initFirebase().then(
        (_) => _homeWidget.bind(_repo, _listsController, _categoryLearning));
  }

  /// Inizializza Firebase e autentica il dispositivo in modo anonimo.
  /// Lancia un'eccezione se la configurazione non è ancora presente.
  Future<void> _initFirebase() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (FirebaseAuth.instance.currentUser == null) {
      await FirebaseAuth.instance.signInAnonymously();
    }
  }

  @override
  void dispose() {
    _shareService.dispose();
    _fontController.dispose();
    _homeWidget.dispose();
    _listsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: kBrandBlueGrey,
      brightness: Brightness.light,
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _fontController),
        ChangeNotifierProvider.value(value: _listsController),
        Provider<ShareService>.value(value: _shareService),
        Provider<FirestoreRepository>.value(value: _repo),
        Provider<CategoryLearning>.value(value: _categoryLearning),
      ],
      child: MaterialApp(
        title: 'Lista spesa',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: scaffoldMessengerKey,
        themeMode: ThemeMode.light,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: scheme,
          scaffoldBackgroundColor: Colors.white,
          appBarTheme: const AppBarTheme(
            backgroundColor: kBrandBlueGrey,
            foregroundColor: Colors.white,
            elevation: 2,
          ),
        ),
        home: FutureBuilder<void>(
          future: _bootstrap,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const _SplashScreen();
            }
            if (snap.hasError) {
              return _FirebaseConfigScreen(error: '${snap.error}');
            }
            return const ListsScreen();
          },
        ),
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

/// Mostrata quando Firebase non è ancora configurato (nessun progetto
/// collegato). Guida l'utente a eseguire `flutterfire configure`.
class _FirebaseConfigScreen extends StatelessWidget {
  const _FirebaseConfigScreen({required this.error});
  final String error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Configura Firebase')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.cloud_off, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text('Backend non configurato',
                style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            const Text(
              'La sincronizzazione condivisa usa Firebase (Cloud Firestore). '
              'Per attivarla:\n\n'
              '1. Crea un progetto su console.firebase.google.com\n'
              '2. Attiva Firestore e l\'accesso Anonimo (Authentication)\n'
              '3. Dal progetto Flutter esegui:\n'
              '     dart pub global activate flutterfire_cli\n'
              '     flutterfire configure\n'
              '4. Ricompila l\'app.',
            ),
            const SizedBox(height: 20),
            Text('Dettaglio errore:', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Expanded(
              child: SingleChildScrollView(
                child: Text(error,
                    style: const TextStyle(
                        fontFamily: 'monospace', fontSize: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
