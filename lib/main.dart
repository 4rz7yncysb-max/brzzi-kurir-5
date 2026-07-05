import 'package:flutter/material.dart';
import 'dart:async';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // This isolate is completely fresh — must initialize everything before use.
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyBXhhHJswdZP61YwBDP7N_SAy0-IcsBMnU',
      appId: '1:563952395553:android:1da6ac53b78c12f5234a60',
      messagingSenderId: '563952395553',
      projectId: 'brzzi-restaurant',
    ),
  );

  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  await flutterLocalNotificationsPlugin.initialize(
    const InitializationSettings(android: androidSettings),
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(const AndroidNotificationChannel(
        'orders',
        'Porudžbine',
        description: 'Notifikacije za nove porudžbine',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ));

  final title = message.notification?.title ?? message.data['title'] ?? 'Nova porudžbina';
  final body = message.notification?.body ?? message.data['body'] ?? '';
  await flutterLocalNotificationsPlugin.show(
    DateTime.now().millisecondsSinceEpoch.remainder(100000),
    title,
    body,
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'orders',
        'Porudžbine',
        channelDescription: 'Notifikacije za nove porudžbine',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      ),
    ),
  );
}

/// Navigate to HomeScreen if logged in (called when a notification is tapped).
void _navigateFromNotification() {
  final ctx = navigatorKey.currentContext;
  if (ctx == null) return;
  if (Supabase.instance.client.auth.currentSession != null) {
    Navigator.of(ctx).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
      (_) => false,
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize local notifications for foreground alerts
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const iosSettings = DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );
  await flutterLocalNotificationsPlugin.initialize(
    const InitializationSettings(android: androidSettings, iOS: iosSettings),
    onDidReceiveNotificationResponse: (_) => _navigateFromNotification(),
  );

  // Create Android notification channel matching native setup
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(const AndroidNotificationChannel(
        'orders',
        'Porudžbine',
        description: 'Notifikacije za nove porudžbine',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ));

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  try {
    await Firebase.initializeApp(options: const FirebaseOptions(
      apiKey: 'AIzaSyBXhhHJswdZP61YwBDP7N_SAy0-IcsBMnU',
      appId: '1:563952395553:android:1da6ac53b78c12f5234a60',
      messagingSenderId: '563952395553',
      projectId: 'brzzi-restaurant',
    ));

    await FirebaseMessaging.instance.requestPermission();
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Foreground notification handler
    FirebaseMessaging.onMessage.listen((message) {
      final title = message.notification?.title ?? 'Nova porudžbina';
      final body = message.notification?.body ?? '';
      showInAppNotification(title, body);
    });

    // Handle notification tap when app was in background
    FirebaseMessaging.onMessageOpenedApp.listen((_) => _navigateFromNotification());
  } catch (e) {
    debugPrint('Firebase init error: $e');
  }

  await Supabase.initialize(
    url: 'https://ueshgctsvzulpgcugwqo.supabase.co',
    publishableKey: 'sb_publishable_sJEhroc23cjHh7wBPp2IMg_j7YORJwv',
  );

  runApp(const MyApp());
}

// Global key for showing in-app notification overlays
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void showInAppNotification(String title, String body) {
  // Show a proper heads-up local notification even when app is in foreground
  flutterLocalNotificationsPlugin.show(
    DateTime.now().millisecondsSinceEpoch.remainder(100000),
    title,
    body,
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'orders',
        'Porudžbine',
        channelDescription: 'Notifikacije za nove porudžbine',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        showWhen: true,
        visibility: NotificationVisibility.public,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    ),
  );
  // Also show a SnackBar as a fallback in-app banner
  final context = navigatorKey.currentContext;
  if (context == null) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        if (body.isNotEmpty) Text(body, style: const TextStyle(fontSize: 12)),
      ]),
      backgroundColor: const Color(0xFFD32F26),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 3),
    ),
  );
}

/// Format an integer price (stored as int4) to display with 2 decimals.
String formatPrice(dynamic price) {
  final num = price is int ? price : int.tryParse(price?.toString() ?? '0') ?? 0;
  return '${num.toStringAsFixed(2)} RSD';
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final StreamSubscription<AuthState> _authSub;
  bool _hasSession = false;

  @override
  void initState() {
    super.initState();
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((event) {
      if (mounted) {
        setState(() => _hasSession = event.session != null);
      }
    });

    // Handle notification tap that launched the app from a killed state
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) _navigateFromNotification();
    });
  }

  @override
  void dispose() {
    _authSub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Brzzi Courier',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: false,
        primaryColor: const Color(0xFFD32F26),
        textTheme: GoogleFonts.robotoTextTheme().apply(
          bodyColor: Colors.black87,
          displayColor: Colors.black87,
        ),
      ),
      home: _hasSession ? const HomeScreen() : const LandingScreen(),
    );
  }
}

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen>
    with WidgetsBindingObserver {
  late final VideoPlayerController _videoController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _videoController = VideoPlayerController.asset('assets/videos/landing.mp4')
      ..setLooping(true)
      ..setVolume(0)
      ..initialize().then((_) {
        if (mounted) {
          setState(() {});
          _videoController.play();
        }
      });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _videoController.pause();
    } else if (state == AppLifecycleState.resumed) {
      _videoController.play();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _videoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_videoController.value.isInitialized)
            Positioned.fill(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _videoController.value.size.width,
                  height: _videoController.value.size.height,
                  child: VideoPlayer(_videoController),
                ),
              ),
            )
          else
            Container(color: Colors.black),
          Container(color: Colors.black.withValues(alpha: 0.5)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 40),
                  const Text(
                    'Brzzi',
                    style: TextStyle(fontSize: 52, fontWeight: FontWeight.w800, fontStyle: FontStyle.italic, color: Colors.white),
                  ),
                  const SizedBox(height: 0),
                  Text(
                    'Courier',
                    style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.7)),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD32F26),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: const Text('Prijavi se', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _agreedToTerms = false;
  bool _obscurePassword = true;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Morate prihvatiti politiku privatnosti i uslove korišćenja')));
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    setState(() => _loading = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (mounted) {
        final role = Supabase.instance.client.auth.currentUser?.userMetadata?['role'];
        if (role != 'courier') {
          await Supabase.instance.client.auth.signOut();
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ovaj nalog nije za dostavljača')));
          return;
        }
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null) {
          await Supabase.instance.client.from('fcm_tokens').upsert({
            'user_id': Supabase.instance.client.auth.currentUser!.id,
            'token': token,
          });
        }
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (_) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        final message = e.toString();
        debugPrint('Login error: $message');
        final friendly = message.contains('Invalid login credentials') || message.contains('invalid')
            ? 'Pogrešan email ili lozinka'
            : message.contains('host lookup') || message.contains('SocketException')
            ? 'Greška u konekciji. Proverite internet.'
            : 'Pogrešan email ili lozinka';
        showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (_) => Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(24)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 20, offset: const Offset(0, -4))]),
            child: SafeArea(child: Padding(padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20), child: Column(mainAxisSize: MainAxisSize.min, children: [
              const CircleAvatar(radius: 28, backgroundColor: Color(0xFFD32F26), child: Icon(Icons.error_outline, color: Colors.white, size: 28)),
              const SizedBox(height: 16),
              Text(friendly, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16), textAlign: TextAlign.center),
              const SizedBox(height: 8),
            ]))),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                const Text(
                  'Brzzi',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, fontStyle: FontStyle.italic, color: Color(0xFFD32F26)),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Prijavi se',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Unesi svoje podatke za pristup',
                  style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                ),
                const SizedBox(height: 40),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9@._+\-]'))],
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Unesite email';
                    if (!RegExp(r'^[a-zA-Z0-9._+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$').hasMatch(v.trim())) return 'Neispravan email format';
                    return null;
                  },
                  decoration: InputDecoration(
                    hintText: 'Email adresa',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    prefixIcon: Icon(Icons.email, color: Colors.grey[500]),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFD32F26), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Unesite lozinku' : null,
                  decoration: InputDecoration(
                    hintText: 'Lozinka',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    prefixIcon: Icon(Icons.lock, color: Colors.grey[500]),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword ? Icons.visibility_off : Icons.visibility,
                        color: Colors.grey[500],
                      ),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFD32F26), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      height: 24, width: 24,
                      child: Checkbox(
                        value: _agreedToTerms,
                        onChanged: (v) => setState(() => _agreedToTerms = v ?? false),
                        activeColor: const Color(0xFFD32F26),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          final uri = Uri.parse('https://brzzi.com');
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        },
                        child: Text('Slažem se sa politikom privatnosti i uslovima korišćenja', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD32F26),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                            height: 20, width: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text('Prijavi se', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static const _batteryChannel = MethodChannel('com.brzzi.courier/battery');
  List<Map<String, dynamic>> _readyOrders = [];
  List<Map<String, dynamic>> _preparingOrders = [];
  List<Map<String, dynamic>> _inTransitOrders = [];
  final Set<String> _deliveredIds = {};
  final Set<String> _notifiedReadyIds = {};
  final Set<String> _notifiedPreparingIds = {};
  final Set<String> _passedPreparingIds = {}; // Za preparing: porudžbine koje su već u ready ili transit
  final Set<String> _wasInTransitIds = {};     // Za ready: porudžbine koje su bile u transit (ne mogu nazad)
  int _deliveredCount = 0;
  bool _loading = true;
  String _shiftStatus = 'inactive';
  bool _toggling = false;
  bool _initialLoadDone = false;
  StreamSubscription? _readySub;
  StreamSubscription? _preparingSub;
  StreamSubscription? _transitSub;
  Map<String, String> _restaurantAddrs = {};
  Timer? _timerRefresh;
  Timer? _reloadTimer;
  Timer? _midnightTimer;
  // Precise per-order timers: fire at exactly the 15-min-remaining mark.
  final Map<String, Timer> _prepTimers = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _listenRealtime();
    _timerRefresh = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
    // Periodically reload data in case real-time stream missed an update
    _reloadTimer = Timer.periodic(const Duration(seconds: 30), (_) => _load());
    _scheduleMidnightReset();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureBatteryExempt());
  }

  // Prompt the user to exempt the app from battery optimization so that
  // FCM can wake the device and deliver notifications in background/locked state.
  Future<void> _ensureBatteryExempt() async {
    try {
      final isIgnoring =
          await _batteryChannel.invokeMethod<bool>('isIgnoringBatteryOptimizations') ?? false;
      if (!isIgnoring && mounted) {
        await _batteryChannel.invokeMethod('requestIgnoreBatteryOptimizations');
      }
    } catch (e) {
      debugPrint('Battery optimization check error: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _readySub?.cancel();
    _preparingSub?.cancel();
    _transitSub?.cancel();
    _timerRefresh?.cancel();
    _reloadTimer?.cancel();
    _midnightTimer?.cancel();
    for (final t in _prepTimers.values) { t.cancel(); }
    _prepTimers.clear();
    super.dispose();
  }

  void _scheduleMidnightReset() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final duration = midnight.difference(now);
    _midnightTimer = Timer(duration, () {
      if (mounted) {
        setState(() => _deliveredCount = 0);
      }
      _scheduleMidnightReset();
    });
  }

  /// For each preparing order with procena_min > 15 whose 15-min-remaining mark
  /// is still in the future, schedules a one-shot Timer that forces a reload
  /// (and in-app notification) at exactly the right moment, even when no DB
  /// event fires at that time.
  void _schedulePrepTimers(List<Map<String, dynamic>> allPreparing) {
    for (final o in allPreparing) {
      final id = o['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      if (_prepTimers.containsKey(id)) continue; // already scheduled
      if (_passedPreparingIds.contains(id)) continue;

      final min = int.tryParse(o['procena_min']?.toString() ?? '') ?? 0;
      if (min <= 15) continue; // already visible, no timer needed

      final acceptedStr = o['accepted_at']?.toString();
      if (acceptedStr == null) continue;
      final accepted = DateTime.tryParse(acceptedStr);
      if (accepted == null) continue;

      final notifyAt = accepted.toUtc().add(Duration(minutes: min - 15));
      final delay = notifyAt.difference(DateTime.now().toUtc());
      if (delay.isNegative) continue; // already past — next _load() handles it

      _prepTimers[id] = Timer(delay, () {
        _prepTimers.remove(id);
        if (mounted) _load();
      });
    }
  }

  void _listenRealtime() {
    _readySub = Supabase.instance.client
        .from('porudzbine')
        .stream(primaryKey: ['id'])
        .eq('status', 'ready')
        .listen((data) {
          final user = Supabase.instance.client.auth.currentUser;
          final list = (data as List<Map<String, dynamic>>).where((o) {
            if (o['status'] != 'ready') return false;
            if (_wasInTransitIds.contains(o['id']?.toString())) return false;
            final cid = o['courier_id']?.toString();
            final claimedByOther = cid != null && cid.isNotEmpty && cid != user?.id;
            return !claimedByOther;
          }).toList();
          list.sort((a, b) => (a['created_at']?.toString() ?? '').compareTo(b['created_at']?.toString() ?? ''));
          // Notify for newly appeared ready orders
          for (final o in list) {
            final id = o['id']?.toString() ?? '';
            if (!_notifiedReadyIds.contains(id)) {
              _notifiedReadyIds.add(id);
              final name = o['restaurant_name'] ?? o['restaurant_id'] ?? '';
              showInAppNotification('Nova porudžbina spremna', 'Restoran $name čeka preuzimanje');
            }
          }
          // Prati porudzbine koje su nestale iz spremnih — preuzeo ih je drugi kurir
          final newIds = list.map((o) => o['id']).toSet();
          for (final o in _readyOrders) {
            if (!newIds.contains(o['id'])) {
              _wasInTransitIds.add(o['id']?.toString() ?? '');
            }
          }
          if (mounted) { setState(() { _readyOrders = list; _syncLists(); }); _verifyReadyFromDB(); }
        });

    _preparingSub = Supabase.instance.client
        .from('porudzbine')
        .stream(primaryKey: ['id'])
        .eq('status', 'preparing')
        .listen((data) {
          // Schedule precise timers for long-preparation orders before filtering.
          _schedulePrepTimers(data as List<Map<String, dynamic>>);
          final user = Supabase.instance.client.auth.currentUser;
          final now = DateTime.now().toUtc();
          final list = (data as List<Map<String, dynamic>>).where((o) {
            if (o['status'] != 'preparing') return false;
            if (_passedPreparingIds.contains(o['id']?.toString())) return false;
            final cid = o['courier_id']?.toString();
            final claimedByOther = cid != null && cid.isNotEmpty && cid != user?.id;
            if (claimedByOther) return false;
            final min = int.tryParse(o['procena_min']?.toString() ?? '') ?? 99;
            if (min <= 15) return true;
            final accepted = o['accepted_at'] != null ? DateTime.tryParse(o['accepted_at']?.toString() ?? '') : null;
            if (accepted != null) {
              final elapsed = now.difference(accepted).inMinutes;
              return (min - elapsed) <= 15;
            }
            return false;
          }).toList();
          list.sort((a, b) {
            final aOver = _prepTimer(a).startsWith('Spremno');
            final bOver = _prepTimer(b).startsWith('Spremno');
            if (aOver && !bOver) return -1;
            if (!aOver && bOver) return 1;
            return (a['created_at']?.toString() ?? '').compareTo(b['created_at']?.toString() ?? '');
          });
          // Notify for newly appeared preparing orders
          for (final o in list) {
            final id = o['id']?.toString() ?? '';
            if (!_notifiedPreparingIds.contains(id)) {
              _notifiedPreparingIds.add(id);
              showInAppNotification('Nova porudžbina na raspolaganju', '');
            }
          }
          if (mounted) {
            setState(() { _preparingOrders = list; _syncLists(); });
            _verifyReadyFromDB();
          }
        });

    _transitSub = Supabase.instance.client
        .from('porudzbine')
        .stream(primaryKey: ['id'])
        .eq('status', 'in_transit')
        .listen((data) {
          final user = Supabase.instance.client.auth.currentUser;
          final list = (data as List<Map<String, dynamic>>).where((o) {
            if (o['status'] != 'in_transit') return false;
            final cid = o['courier_id']?.toString();
            return cid == null || cid.isEmpty || cid == user?.id;
          }).toList();
          list.sort((a, b) => (a['created_at']?.toString() ?? '').compareTo(b['created_at']?.toString() ?? ''));
          if (mounted) { setState(() { _inTransitOrders = list; _syncLists(); }); _verifyReadyFromDB(); }
        });
  }

  /// Uklanja porudžbine iz pogrešnih lista na osnovu njihovog stvarnog statusa.
  /// Svaka porudžbina sme biti samo u jednoj listi — onoj koja odgovara njenom statusu.
  /// Takođe uklanja isporučene/odbijene porudžbine iz svih lista.
  void _syncLists() {
    // Prati koje su porudžbine prošle preparing (u ready) — ne mogu nazad u preparing.
    for (final o in _readyOrders) {
      _passedPreparingIds.add(o['id']?.toString() ?? '');
    }
    // Prati koje su bile u tranzitu — ne mogu nazad u ready.
    for (final o in _inTransitOrders) {
      _passedPreparingIds.add(o['id']?.toString() ?? '');
      _wasInTransitIds.add(o['id']?.toString() ?? '');
    }

    final delivered = _deliveredIds;
    final passed = _passedPreparingIds;
    final wasTransit = _wasInTransitIds;
    final readyIds = _readyOrders.map((o) => o['id']).toSet();
    final transitIds = _inTransitOrders.map((o) => o['id']).toSet();
    // Svaka porudžbina sme biti samo u jednoj listi.
    // Prioritet: in_transit > ready > preparing
    _preparingOrders.removeWhere((o) =>
        o['status'] != 'preparing' ||
        o['delivered_at'] != null ||
        o['status'] == 'declined' ||
        delivered.contains(o['id']?.toString()) ||
        passed.contains(o['id']?.toString()) ||
        readyIds.contains(o['id']) ||
        transitIds.contains(o['id']));
    _readyOrders.removeWhere((o) =>
        o['status'] != 'ready' ||
        o['delivered_at'] != null ||
        o['status'] == 'declined' ||
        delivered.contains(o['id']?.toString()) ||
        wasTransit.contains(o['id']?.toString()) ||
        transitIds.contains(o['id']));
    _inTransitOrders.removeWhere((o) =>
        o['status'] != 'in_transit' ||
        o['delivered_at'] != null ||
        o['status'] == 'declined' ||
        delivered.contains(o['id']?.toString()));
  }

  /// Proverava direktno u bazi da li su sve porudžbine u spremnim zaista ready.
  /// Uklanja one koje je drugi kurir već preuzeo, a Realtime nije ažurirao.
  Future<void> _verifyReadyFromDB() async {
    if (!mounted) return;
    try {
      final fresh = await Supabase.instance.client
          .from('porudzbine')
          .select('id')
          .eq('status', 'ready');
      if (!mounted) return;
      final freshIds = (fresh as List).map((o) => o['id']).toSet();
      setState(() {
        _readyOrders.removeWhere((o) => !freshIds.contains(o['id']));
      });
    } catch (_) {}
  }

  Future<void> _load() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final profile = await Supabase.instance.client.from('profiles').select('courier_status').eq('id', user!.id).maybeSingle();
      final ready = await Supabase.instance.client.from('porudzbine').select('*').or('status.eq.ready,status.eq.preparing').order('created_at', ascending: true);
      // Load restaurant addresses
      final restaurants = await Supabase.instance.client.from('profiles').select('id, grad, adresa_restorana');
      final addrMap = <String, String>{};
      for (final r in (restaurants as List)) {
        final g = r['grad']?.toString() ?? '';
        final a = r['adresa_restorana']?.toString() ?? '';
        final id = r['id']?.toString() ?? '';
        final full = [g, a].where((s) => s.isNotEmpty).join(', ');
        if (full.isNotEmpty && id.isNotEmpty) addrMap[id] = full;
      }
      final inTransit = await Supabase.instance.client.from('porudzbine').select('*').eq('status', 'in_transit').order('created_at', ascending: true);
      final localNow = DateTime.now();
      final todayStart = DateTime(localNow.year, localNow.month, localNow.day).toUtc();
      final delivered = await Supabase.instance.client
          .from('porudzbine')
          .select('*')
          .eq('status', 'delivered')
          .gte('delivered_at', todayStart.toIso8601String())
          .order('created_at', ascending: true);
      if (mounted) {
        final user = Supabase.instance.client.auth.currentUser;
        final now = DateTime.now().toUtc();
        // Schedule precise timers for long-prep orders BEFORE the time filter.
        final allPreparing = (ready as List)
            .where((o) => o['status'] == 'preparing')
            .cast<Map<String, dynamic>>()
            .toList();
        _schedulePrepTimers(allPreparing);
        final allOrders = (ready as List).where((o) {
          final status = o['status']?.toString() ?? '';
          final cid = o['courier_id']?.toString();
          final claimedByOther = cid != null && cid.isNotEmpty && cid != user?.id;
          // Hide orders claimed by another courier
          if (claimedByOther) return false;
          if (status == 'ready') return true;
          final min = int.tryParse(o['procena_min']?.toString() ?? '') ?? 99;
          if (min <= 15) return true;
          final accepted = o['accepted_at'] != null ? DateTime.tryParse(o['accepted_at']?.toString() ?? '') : null;
          if (accepted != null) {
            final elapsed = now.difference(accepted).inMinutes;
            return (min - elapsed) <= 15;
          }
          return false;
        }).toList();
        final readyOnly = allOrders.where((o) => o['status'] == 'ready').toList();
        final preparingOnly = allOrders.where((o) => o['status'] == 'preparing').toList();
        preparingOnly.sort((a, b) {
          final aOver = _prepTimer(a).startsWith('Spremno');
          final bOver = _prepTimer(b).startsWith('Spremno');
          if (aOver && !bOver) return -1;
          if (!aOver && bOver) return 1;
          return (a['created_at']?.toString() ?? '').compareTo(b['created_at']?.toString() ?? '');
        });
        setState(() {
          _shiftStatus = profile?['courier_status']?.toString() ?? 'inactive';
          _restaurantAddrs = addrMap;
          _readyOrders = List<Map<String, dynamic>>.from(readyOnly);
          _preparingOrders = List<Map<String, dynamic>>.from(preparingOnly);
          _inTransitOrders = List<Map<String, dynamic>>.from((inTransit as List).where((o) {
            final cid = o['courier_id']?.toString();
            return cid == null || cid.isEmpty || cid == user?.id;
          }).toList());
          _deliveredCount = (delivered as List).where((o) {
            final cid = o['courier_id']?.toString();
            return cid == user?.id;
          }).length;
          _loading = false;
          _syncLists();
          if (!_initialLoadDone) {
            // First load: seed notified sets so existing orders don't re-notify
            for (final o in _readyOrders) {
              _notifiedReadyIds.add(o['id']?.toString() ?? '');
            }
            for (final o in _preparingOrders) {
              _notifiedPreparingIds.add(o['id']?.toString() ?? '');
            }
            _initialLoadDone = true;
          } else {
            // Subsequent loads (resume / periodic): notify for newly visible orders
            for (final o in _readyOrders) {
              final id = o['id']?.toString() ?? '';
              if (!_notifiedReadyIds.contains(id)) {
                _notifiedReadyIds.add(id);
                showInAppNotification('Nova porudžbina spremna', '');
              }
            }
            for (final o in _preparingOrders) {
              final id = o['id']?.toString() ?? '';
              if (!_notifiedPreparingIds.contains(id)) {
                _notifiedPreparingIds.add(id);
                showInAppNotification('Nova porudžbina na raspolaganju', '');
              }
            }
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmShift(String title, String status) async {
    final confirmed = await _showConfirm(title, status == 'active' ? 'Bićete vidljivi za nove porudžbine.' : 'Nećete dobijati nove porudžbine.');
    if (!confirmed) return;
    await _setShift(status);
  }

  Future<void> _endShift() async {
    final confirmed = await _showConfirm('Završiti smenu?', 'Više nećete biti na smeni i nećete dobijati porudžbine.');
    if (!confirmed) return;
    await _setShift('inactive');
  }

  Future<void> _toggleShift() async {
    final next = _shiftStatus == 'active' ? 'paused' : 'active';
    setState(() => _toggling = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      await Supabase.instance.client.from('profiles').update({'courier_status': next}).eq('id', user!.id);
      if (mounted) setState(() { _shiftStatus = next; _toggling = false; });
    } catch (_) {
      if (mounted) setState(() => _toggling = false);
    }
  }

  Future<void> _setShift(String status) async {
    setState(() => _toggling = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      await Supabase.instance.client.from('profiles').update({'courier_status': status}).eq('id', user!.id);
      if (mounted) setState(() { _shiftStatus = status; _toggling = false; });
    } catch (_) {
      if (mounted) setState(() => _toggling = false);
    }
  }

  Future<bool> _showConfirm(String title, String message) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 20, offset: const Offset(0, -4))],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(height: 10),
              Center(child: Container(width: 36, height: 5, decoration: BoxDecoration(color: Colors.grey[350], borderRadius: BorderRadius.circular(3)))),
              const SizedBox(height: 20),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(message, style: TextStyle(color: Colors.grey[500], fontSize: 14)),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(child: SizedBox(height: 48, child: OutlinedButton(onPressed: () => Navigator.pop(context), style: OutlinedButton.styleFrom(foregroundColor: Colors.grey[600], side: BorderSide(color: Colors.grey[300]!), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), child: const Text('Odustani', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15, letterSpacing: 0.5))))),
                                const SizedBox(width: 12),
                                Expanded(child: SizedBox(height: 48, child: ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F26), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), child: const Text('Potvrdi', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, letterSpacing: 0.5))))),
              ]),
              const SizedBox(height: 12),
            ]),
          ),
        ),
      ),
    );
    return result ?? false;
  }

  Future<void> _zaduziOrder(Map<String, dynamic> order) async {
    // Check if another courier already claimed it
    if (order['courier_id'] != null) {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (_) => Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(24)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 20, offset: const Offset(0, -4))]),
          child: SafeArea(child: Padding(padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20), child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircleAvatar(radius: 28, backgroundColor: Color(0xFFD32F26), child: Icon(Icons.warning_amber_rounded, color: Colors.white, size: 28)),
            const SizedBox(height: 16),
            const Text('Porudžbinu je već zadužio drugi dostavljač!', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16), textAlign: TextAlign.center),
            const SizedBox(height: 8),
          ]))),
        ),
      );
      return;
    }
    final ok = await _showConfirm('Zaduži porudžbinu', 'Potvrdite da preuzimate ovu porudžbinu.');
    if (!ok) return;
    try {
      final user = Supabase.instance.client.auth.currentUser;
      // Re-check courier_id in DB to prevent race condition
      final current = await Supabase.instance.client.from('porudzbine').select('courier_id').eq('id', order['id']).maybeSingle();
      if (current != null && current['courier_id'] != null) {
        showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (_) => Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(24)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 20, offset: const Offset(0, -4))]),
            child: SafeArea(child: Padding(padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20), child: Column(mainAxisSize: MainAxisSize.min, children: [
              const CircleAvatar(radius: 28, backgroundColor: Color(0xFFD32F26), child: Icon(Icons.warning_amber_rounded, color: Colors.white, size: 28)),
              const SizedBox(height: 16),
              const Text('Porudžbinu je već zadužio drugi dostavljač!', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16), textAlign: TextAlign.center),
              const SizedBox(height: 8),
            ]))),
          ),
        );
        return;
      }
      final ime = user?.userMetadata?['ime'] ?? '';
      final prezime = user?.userMetadata?['prezime'] ?? '';
      final courierName = '$ime $prezime'.trim();
      await Supabase.instance.client.from('porudzbine').update({'courier_id': user!.id, 'courier_name': courierName}).eq('id', order['id']).select();
      if (mounted) setState(() { order['courier_id'] = user.id; order['courier_name'] = courierName; _syncLists(); });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Porudžbina zadužena!'), duration: Duration(seconds: 1)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Greška: $e')));
    }
  }

  Future<void> _pickupOrder(Map<String, dynamic> order) async {
    final user = Supabase.instance.client.auth.currentUser;
    // Only the courier who claimed it can pick up
    final cid = order['courier_id']?.toString();
    if (cid != null && cid.isNotEmpty && cid != user?.id) {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (_) => Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(24)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 20, offset: const Offset(0, -4))]),
          child: SafeArea(child: Padding(padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20), child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircleAvatar(radius: 28, backgroundColor: Color(0xFFD32F26), child: Icon(Icons.warning_amber_rounded, color: Colors.white, size: 28)),
            const SizedBox(height: 16),
            const Text('Ovu porudžbinu je zadužio drugi dostavljač!', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16), textAlign: TextAlign.center),
            const SizedBox(height: 8),
          ]))),
        ),
      );
      return;
    }
    final ok = await _showConfirm('Preuzmi porudžbinu', 'Potvrdite da ste preuzeli porudžbinu iz restorana.');
    if (!ok) return;
    try {
      // Proveri u bazi da porudžbina nije već preuzeta od drugog kurira
      final current = await Supabase.instance.client.from('porudzbine').select('status').eq('id', order['id']).maybeSingle();
      if (current != null && current['status'] != 'ready') {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Porudžbinu je već preuzeo drugi dostavljač!')));
        return;
      }
      final ime = user?.userMetadata?['ime'] ?? '';
      final prezime = user?.userMetadata?['prezime'] ?? '';
      final courierName = '$ime $prezime'.trim();
      final res = await Supabase.instance.client.from('porudzbine').update({'status': 'in_transit', 'courier_id': user!.id, 'courier_name': courierName, 'picked_up_at': DateTime.now().toUtc().toIso8601String()}).eq('id', order['id']).select();
      if (res is List && res.isNotEmpty) {
        final updated = res.first as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _passedPreparingIds.add(order['id'].toString());
            _readyOrders.removeWhere((o) => o['id'] == order['id']);
            _preparingOrders.removeWhere((o) => o['id'] == order['id']);
            _inTransitOrders.insert(0, updated);
            _syncLists();
          });
        }
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Porudžbina preuzeta!'), duration: Duration(seconds: 1)));
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Greška: Nema dozvole za preuzimanje')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Greška: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final ime = user?.userMetadata?['ime'] ?? '';
    final prezime = user?.userMetadata?['prezime'] ?? '';
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final isActive = _shiftStatus == 'active';
    final isPaused = _shiftStatus == 'paused';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text('$ime $prezime', style: const TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.w600)),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: isActive ? const Color(0xFF4CAF50) : isPaused ? const Color(0xFFFFCC00) : Colors.grey)),
            const SizedBox(width: 5),
            Text(isActive ? 'Na smeni' : isPaused ? 'Pauza' : 'Van smene', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 12, color: isActive ? const Color(0xFF4CAF50) : isPaused ? const Color(0xFFFFCC00) : Colors.grey)),
          ]),
        ]),
        leading: IconButton(
          icon: const Icon(Icons.menu, color: Colors.black),
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => CourierMenuSheet(ime: ime),
            );
          },
        ),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4)]),
              child: Row(children: [
                const CircleAvatar(radius: 20, backgroundColor: Color(0xFF4CAF50), child: Icon(Icons.check, color: Colors.white, size: 20)),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$_deliveredCount', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF4CAF50))),
                  Text('Dostavljenih porudžbina', style: TextStyle(color: Colors.grey[600], fontSize: 11)),
                ]),
              ]),
            ),
          ]),
        ),
        // Order list
        Expanded(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _buildCourierSection('Zaduženo', _preparingOrders, 'preparing', const Color(0xFFD32F26))),
            const SizedBox(width: 8),
            Expanded(child: _buildCourierSection('Spremne', _readyOrders, 'ready', const Color(0xFFD32F26))),
            const SizedBox(width: 8),
            Expanded(child: _buildCourierSection('U putu', _inTransitOrders, 'in_transit', const Color(0xFFFFCC00))),
          ]),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            Expanded(
              child: SizedBox(
                height: 42,
                                child: _toggling
                    ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                    : TextButton(
                        onPressed: !isActive && !isPaused
                            ? () => _confirmShift('Započni smenu?', 'active')
                            : isActive
                                ? () => _confirmShift('Pauzirati smenu?', 'paused')
                                : () => _confirmShift('Nastaviti smenu?', 'active'),
                        style: TextButton.styleFrom(
                          backgroundColor: (!isActive && !isPaused || isPaused) ? const Color(0xFF4CAF50) : const Color(0xFFD32F26),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          !isActive && !isPaused ? 'Započni smenu' : isActive ? 'Pauza' : 'Nastavi smenu',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                      ),
              ),
            ),
            if (!isActive && !isPaused) const SizedBox.shrink() else ...[const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 42,
                                    child: OutlinedButton(
                    onPressed: _endShift,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Završi smenu', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  ),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  void _showOrderDetail(Map<String, dynamic> o, String status) {
    final items = (o['items'] as List?) ?? [];
    final phone = o['client_phone']?.toString() ?? '';
    final adresa = '${o['adresa'] ?? ''} ${o['broj'] ?? ''}, ${o['grad'] ?? ''}'.trim();
    final isAssigned = o['courier_id'] != null && o['courier_id'].toString() == Supabase.instance.client.auth.currentUser?.id;
    final restoran = (items.isNotEmpty && items.first['restaurant_name'] != null) ? items.first['restaurant_name'].toString() : '';
    final restoranAddr = _restaurantAddrs[o['restaurant_id']?.toString()] ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('#${o['id']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text(formatPrice(o['ukupno']), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Color(0xFFD32F26))),
              ]),
              if (restoran.isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFD32F26).withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [const Icon(Icons.store, size: 15, color: Color(0xFFD32F26)), const SizedBox(width: 6), Text(restoran, style: const TextStyle(color: Color(0xFFD32F26), fontWeight: FontWeight.w600, fontSize: 14))]),
                    if (restoranAddr.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(children: [const SizedBox(width: 21), Icon(Icons.pin_drop, size: 12, color: Colors.grey), const SizedBox(width: 4), Text(restoranAddr, style: TextStyle(color: Colors.grey[500], fontSize: 12))]),
                    ],
                  ]),
                ),
              ],
              if (status == 'preparing' && _prepTimer(o).isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFFFCC00).withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
                                    child: Row(children: [
                                      const Icon(Icons.timer, size: 16, color: Color(0xFFFFCC00)),
                                      const SizedBox(width: 6),
                                      Text(_prepTimer(o), style: const TextStyle(color: Color(0xFFFFCC00), fontWeight: FontWeight.w600, fontSize: 14)),
                  ]),
                ),
              ],
              if (o['client_name'] != null && o['client_name'].toString().trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Dostava za', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFD32F26))),
                const SizedBox(height: 6),
                Row(children: [Icon(Icons.person, size: 14, color: Colors.grey[500]), const SizedBox(width: 6), Text(o['client_name'], style: TextStyle(color: Colors.grey[600], fontSize: 14))]),
              ],
              if (adresa.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(children: [Icon(Icons.location_on, size: 14, color: Colors.grey[500]), const SizedBox(width: 6), Expanded(child: Text(adresa, style: TextStyle(color: Colors.grey[600], fontSize: 14)))]),
              ],
              if (phone.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(children: [Icon(Icons.phone, size: 14, color: Colors.grey[500]), const SizedBox(width: 6), Text(phone, style: TextStyle(color: Colors.grey[600], fontSize: 14))]),
              ],
              if (o['napomena_za_dostavljaca'] != null && o['napomena_za_dostavljaca'].toString().isNotEmpty) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFFFCC00).withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
                                    child: Row(children: [const Icon(Icons.note, size: 14, color: Color(0xFFFFCC00)), const SizedBox(width: 6), Expanded(child: Text(o['napomena_za_dostavljaca'], style: const TextStyle(color: Color(0xFFFFCC00), fontSize: 13)))]),
                ),
              ],
              if (_timeAgo(o['created_at']).isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(children: [
                  const Icon(Icons.access_time, size: 14, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text('Naručeno ${_timeAgo(o['created_at'])}', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                  if (_timeAgo(o['picked_up_at']).isNotEmpty) Text(' · Preuzeto ${_timeAgo(o['picked_up_at'])}', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                  if (_timeAgo(o['delivered_at']).isNotEmpty) Text(' · Isporučeno ${_timeAgo(o['delivered_at'])}', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
                ]),
              ],
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              const Text('Porudžbina', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFFD32F26))),
              const SizedBox(height: 8),
              if (items.isNotEmpty) ...[
                ...items.map((it) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Expanded(child: Text('${it['count'] ?? 1}x ${it['food_name']}', style: const TextStyle(fontSize: 14))),
                    if (it['dodaci'] != null && (it['dodaci'] as List).isNotEmpty)
                      Text(_formatDodaci(it['dodaci']), style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                  ]),
                )),
              ],
              const SizedBox(height: 16),
              // Action buttons
              if (status == 'preparing' && !isAssigned)
                SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: () { Navigator.pop(context); _zaduziOrder(o); }, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F26), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))), child: const Text('Zaduži', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16))))
              else if (status == 'ready')
                SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: () { Navigator.pop(context); _pickupOrder(o); }, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F26), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))), child: const Text('Preuzmi porudžbinu', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16))))
              else if (status == 'in_transit') ...[
                Row(children: [
                  Expanded(child: SizedBox(height: 44, child: OutlinedButton.icon(onPressed: phone.isNotEmpty ? () async { final uri = Uri.parse('tel:$phone'); try { await launchUrl(uri, mode: LaunchMode.externalApplication); } catch (_) {} } : null, icon: const Icon(Icons.phone, size: 18), label: const Text('Pozovi', style: TextStyle(fontSize: 14)), style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFD32F26), side: const BorderSide(color: Color(0xFFD32F26)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)))))),
                  const SizedBox(width: 8),
                  Expanded(child: SizedBox(height: 44, child: OutlinedButton.icon(onPressed: adresa.isNotEmpty ? () async { final encoded = Uri.encodeComponent(adresa); final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$encoded'); try { await launchUrl(uri, mode: LaunchMode.externalApplication); } catch (_) {} } : null, icon: const Icon(Icons.map, size: 18), label: const Text('Mape', style: TextStyle(fontSize: 14)), style: OutlinedButton.styleFrom(foregroundColor: Colors.blue, side: const BorderSide(color: Colors.blue), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)))))),
                ]),
                const SizedBox(height: 8),
                SizedBox(width: double.infinity, height: 48, child: ElevatedButton(onPressed: () { Navigator.pop(context); _deliverOrder(o); }, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4CAF50), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))), child: const Text('Dostavljeno', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)))),
              ],
              const SizedBox(height: 8),
            ]),
          ),
        ),
      ),
    );
  }

  String _formatDodaci(List dodaci) {
    return dodaci.where((d) => (d['count'] ?? 0) > 0).map((d) => '+${d['name']}').join(', ');
  }

  Widget _buildCourierSection(String title, List<Map<String, dynamic>> list, String status, Color accentColor) {
    // Osiguraj da se prikazuju samo porudžbine sa odgovarajućim statusom
    final filtered = list.where((o) => o['status'] == status).toList();
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Row(children: [
            Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: accentColor)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: accentColor, borderRadius: BorderRadius.circular(10)),
              child: Text('${filtered.length}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
        Expanded(
          child: _shiftStatus != 'active'
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(child: Column(children: [
                    Icon(Icons.pause_circle_outline, size: 32, color: Colors.grey[300]),
                    const SizedBox(height: 6),
                    Text(_shiftStatus == 'paused' ? 'Pauza' : 'Van smene', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                  ])),
                )
              : filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Center(child: Text('Nema porudžbina', style: TextStyle(color: Colors.grey[400], fontSize: 12))),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                      children: filtered.map((o) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: GestureDetector(
                          onTap: () => _showOrderDetail(o, status),
                          child: _buildOrderCard(o, status),
                        ),
                      )).toList(),
                    ),
        ),
      ]),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> o, String status) {
    final items = (o['items'] as List?) ?? [];
    final restoran = (items.isNotEmpty && items.first['restaurant_name'] != null) ? items.first['restaurant_name'].toString() : '';
    final phone = o['client_phone']?.toString() ?? '';
    final adresa = '${o['adresa'] ?? ''} ${o['broj'] ?? ''}, ${o['grad'] ?? ''}'.trim();
    final isAssigned = o['courier_id'] != null && o['courier_id'].toString() == Supabase.instance.client.auth.currentUser?.id;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      elevation: 0, color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (restoran.isNotEmpty) ...[
            Row(children: [
              const Icon(Icons.store, size: 12, color: Color(0xFFD32F26)),
              const SizedBox(width: 4),
              Flexible(child: Text(restoran, style: const TextStyle(color: Color(0xFFD32F26), fontWeight: FontWeight.w500, fontSize: 12), overflow: TextOverflow.ellipsis)),
            ]),
            if (_restaurantAddrs[o['restaurant_id']?.toString()] != null) ...[
              const SizedBox(height: 1),
              Row(children: [
                const SizedBox(width: 16),
                Icon(Icons.pin_drop, size: 11, color: Colors.grey[400]),
                const SizedBox(width: 4),
                Flexible(child: Text(_restaurantAddrs[o['restaurant_id']?.toString()]!, style: TextStyle(color: Colors.grey[500], fontSize: 10), overflow: TextOverflow.ellipsis)),
              ]),
            ],
            if (status == 'preparing' && _prepTimer(o).isNotEmpty) ...[
              const SizedBox(height: 3),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
                decoration: BoxDecoration(color: const Color(0xFFFFCC00).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                                child: Row(children: [
                                  Icon(Icons.timer, size: 11, color: const Color(0xFFFFCC00)),
                                  const SizedBox(width: 4),
                                  Text(_prepTimer(o), style: const TextStyle(color: Color(0xFFFFCC00), fontSize: 10, fontWeight: FontWeight.w600)),
                ]),
              ),
            ],
            const SizedBox(height: 4),
          ],
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Flexible(child: Text('#${o['id']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14), overflow: TextOverflow.ellipsis)),
            const SizedBox(width: 6),
            Text(formatPrice(o['ukupno']), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: Color(0xFFD32F26))),
          ]),
          if (o['client_name'] != null && o['client_name'].toString().trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(o['client_name'], style: TextStyle(color: Colors.grey[500], fontSize: 11), overflow: TextOverflow.ellipsis),
          ],
          const SizedBox(height: 4),
          if (items.isNotEmpty) ...[
            ...items.take(2).map((it) => Text('${it['count'] ?? 1}x ${it['food_name']}', style: TextStyle(color: Colors.grey[600], fontSize: 12), overflow: TextOverflow.ellipsis)),
            if (items.length > 2) Text('+${items.length - 2} još', style: TextStyle(color: Colors.grey[400], fontSize: 11)),
          ],
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.location_on_outlined, size: 12, color: Colors.grey),
            const SizedBox(width: 4),
            Flexible(child: Text('${o['grad']}, ${o['adresa']} ${o['broj']}${_spratStan(o)}', style: TextStyle(color: Colors.grey[500], fontSize: 11), overflow: TextOverflow.ellipsis)),
          ]),
          if (o['client_phone'] != null && o['client_phone'].toString().trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.phone, size: 12, color: Colors.grey),
              const SizedBox(width: 4),
              Flexible(child: Text(o['client_phone'], style: TextStyle(color: Colors.grey[500], fontSize: 11), overflow: TextOverflow.ellipsis)),
            ]),
          ],
          if (o['napomena_za_dostavljaca'] != null && o['napomena_za_dostavljaca'].toString().isNotEmpty) ...[
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.note, size: 12, color: Color(0xFFFFCC00)),
                            const SizedBox(width: 4),
                            Flexible(child: Text(o['napomena_za_dostavljaca'], style: TextStyle(color: const Color(0xFFFFCC00), fontSize: 11), overflow: TextOverflow.ellipsis)),
            ]),
          ],
          if (_timeAgo(o['created_at']).isNotEmpty) ...[
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.access_time, size: 11, color: Colors.grey),
              const SizedBox(width: 4),
              Text(_timeAgo(o['created_at']), style: TextStyle(color: Colors.grey[400], fontSize: 10)),
              if (_timeAgo(o['delivered_at']).isNotEmpty) Text(' · Isporučeno ${_timeAgo(o['delivered_at'])}', style: TextStyle(color: Colors.grey[400], fontSize: 10)),
            ]),
          ],
          const SizedBox(height: 10),
          if (status == 'preparing' && !isAssigned)
            SizedBox(
              width: double.infinity, height: 40,
              child: ElevatedButton(
                onPressed: () => _zaduziOrder(o),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F26), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
                child: const Text('Zaduži', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              ),
            )
          else if (status == 'preparing' && isAssigned)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFFFFCC00).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                            child: const Row(children: [
                              Icon(Icons.access_time, size: 12, color: Color(0xFFFFCC00)),
                              SizedBox(width: 4),
                              Flexible(child: Text('Čeka se restoran', style: TextStyle(color: Color(0xFFFFCC00), fontSize: 11, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
              ]),
            )
          else if (status == 'ready')
            SizedBox(
              width: double.infinity, height: 40,
              child: ElevatedButton(
                onPressed: () => _pickupOrder(o),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F26), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
                child: const Text('Preuzmi', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ),
            )
          else if (status == 'in_transit') ...[
            SizedBox(
              width: double.infinity, height: 36,
              child: ElevatedButton(
                onPressed: () => _deliverOrder(o),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4CAF50), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
                child: const Text('Dostavljeno', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  String _spratStan(Map<String, dynamic> o) {
    final sprat = o['sprat']?.toString();
    final stan = o['stan']?.toString();
    final parts = <String>[];
    if (sprat != null && sprat.isNotEmpty) parts.add('Sprat $sprat');
    if (stan != null && stan.isNotEmpty) parts.add('Stan $stan');
    return parts.isNotEmpty ? ', ${parts.join(', ')}' : '';
  }

  String _timeAgo(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final diff = DateTime.now().toUtc().difference(dt);
    if (diff.inSeconds < 60) return 'malopre';
    if (diff.inMinutes < 60) return 'pre ${diff.inMinutes}m';
    if (diff.inHours < 24) return 'pre ${diff.inHours}h';
    return 'pre ${diff.inDays}d';
  }

  String _prepTimer(Map<String, dynamic> o) {
    final min = int.tryParse(o['procena_min']?.toString() ?? '');
    final accepted = o['accepted_at'] != null ? DateTime.tryParse(o['accepted_at']?.toString() ?? '') : null;
    if (min == null || accepted == null) return '';
    final elapsed = DateTime.now().toUtc().difference(accepted).inMinutes;
    final remaining = min - elapsed;
    if (remaining > 0) return 'Još $remaining min';
    return 'Spremno';
  }

  Future<void> _deliverOrder(Map<String, dynamic> order) async {
    final ok = await _showConfirm('Dostavljeno', 'Potvrdite da je porudžbina dostavljena kupcu.');
    if (!ok) return;
    try {
      final res = await Supabase.instance.client.from('porudzbine').update({'status': 'delivered', 'delivered_at': DateTime.now().toUtc().toIso8601String()}).eq('id', order['id']).select();
      if (res is List && res.isNotEmpty) {
        if (mounted) {
          setState(() {
            _inTransitOrders.removeWhere((o) => o['id'] == order['id']);
            _deliveredCount++;
            _deliveredIds.add(order['id'].toString());
            _syncLists();
          });
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Isporučeno!'), duration: Duration(seconds: 1)));
        }
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Greška: Nije moguće označiti kao isporučeno.')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Greška: $e')));
    }
  }
}

class CourierMenuSheet extends StatelessWidget {
  final String ime;
  const CourierMenuSheet({super.key, required this.ime});

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final prezime = user?.userMetadata?['prezime'] ?? '';
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 10),
          Center(child: Container(width: 36, height: 5, decoration: BoxDecoration(color: Colors.grey[350], borderRadius: BorderRadius.circular(3)))),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              CircleAvatar(radius: 24, backgroundColor: const Color(0xFFD32F26), child: Text(ime[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18))),
              const SizedBox(width: 12),
              Text('$ime $prezime', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            ]),
          ),
          const SizedBox(height: 16),
          _MenuItem(icon: Icons.person_outline, title: 'Profil', onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const CourierProfileScreen())); }),
          _MenuItem(icon: Icons.receipt_long_outlined, title: 'Istorija porudžbina', onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const CourierOrderHistoryScreen())); }),
          const SizedBox(height: 4),
          const Divider(indent: 16, endIndent: 16),
          _MenuItem(icon: Icons.logout, title: 'Odjavi se', color: Colors.red, onTap: () async {
            Navigator.pop(context);
            await Supabase.instance.client.auth.signOut();
            if (context.mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LandingScreen()), (_) => false);
          }),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color? color;
  final VoidCallback onTap;
  const _MenuItem({required this.icon, required this.title, this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Theme(
        data: Theme.of(context).copyWith(
          splashColor: const Color(0x1AD32F26),
          highlightColor: const Color(0x0AD32F26),
        ),
        child: Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          child: ListTile(
            leading: Icon(icon, color: color ?? Colors.grey[700], size: 22),
            title: Text(title, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w500)),
            trailing: Icon(Icons.chevron_right, size: 18, color: Colors.grey[400]),
            onTap: onTap,
            dense: true,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ),
    );
  }
}

class CourierOrderHistoryScreen extends StatefulWidget {
  const CourierOrderHistoryScreen({super.key});

  @override
  State<CourierOrderHistoryScreen> createState() => _CourierOrderHistoryScreenState();
}

class _CourierOrderHistoryScreenState extends State<CourierOrderHistoryScreen> {
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final data = await Supabase.instance.client
          .from('porudzbine')
          .select('*')
          .eq('courier_id', user!.id)
          .eq('status', 'delivered')
          .order('delivered_at', ascending: false)
          .limit(50);
      if (mounted) setState(() { _orders = List<Map<String, dynamic>>.from(data); _loading = false; });
    } catch (e) {
      debugPrint('Load history error: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  String _timeAgo(String? ts) {
    if (ts == null) return '';
    try {
      final dt = DateTime.parse(ts).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'malopre';
      if (diff.inMinutes < 60) return 'pre ${diff.inMinutes}min';
      if (diff.inHours < 24) return 'pre ${diff.inHours}h';
      return '${dt.day}.${dt.month}.${dt.year}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        title: const Text('Istorija porudžbina', style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
              ? Center(child: Text('Nema završenih porudžbina', style: TextStyle(color: Colors.grey[400], fontSize: 14)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _orders.length,
                  itemBuilder: (_, i) {
                    final o = _orders[i];
                    final items = (o['items'] as List?) ?? [];
                    final restoran = items.isNotEmpty ? items.first['restaurant_name'] ?? '' : '';
                    final adresa = '${o['grad'] ?? ''}, ${o['adresa'] ?? ''} ${o['broj'] ?? ''}';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Flexible(child: Text('#${o['id']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14), overflow: TextOverflow.ellipsis)),
                            Text(formatPrice(o['ukupno']), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFFD32F26))),
                          ]),
                          if (restoran.isNotEmpty) ...[const SizedBox(height: 4), Row(children: [const Icon(Icons.store, size: 12, color: Color(0xFFD32F26)), const SizedBox(width: 4), Flexible(child: Text(restoran, style: const TextStyle(color: Color(0xFFD32F26), fontSize: 12), overflow: TextOverflow.ellipsis))])],
                          if (o['client_name'] != null && o['client_name'].toString().isNotEmpty) ...[const SizedBox(height: 2), Text(o['client_name'], style: TextStyle(color: Colors.grey[500], fontSize: 11))],
                          const SizedBox(height: 4),
                          Row(children: [const Icon(Icons.location_on_outlined, size: 12, color: Colors.grey), const SizedBox(width: 4), Flexible(child: Text(adresa, style: TextStyle(color: Colors.grey[500], fontSize: 11), overflow: TextOverflow.ellipsis))]),
                          if (_timeAgo(o['delivered_at']?.toString()).isNotEmpty) ...[const SizedBox(height: 4), Row(children: [const Icon(Icons.check_circle, size: 12, color: Colors.green), const SizedBox(width: 4), Text('Dostavljeno ${_timeAgo(o['delivered_at']?.toString())}', style: const TextStyle(color: Colors.green, fontSize: 11))])],
                        ]),
                      ),
                    );
                  },
                ),
    );
  }
}

class CourierProfileScreen extends StatelessWidget {
  const CourierProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final ime = user?.userMetadata?['ime'] ?? '';
    final prezime = user?.userMetadata?['prezime'] ?? '';
    final telefon = user?.userMetadata?['telefon'] ?? '';
    final email = user?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        title: const Text('Profil', style: TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: const Color(0xFFD32F26),
              child: Text(ime.isNotEmpty ? ime[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 32)),
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text('$ime $prezime', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700))),
          const SizedBox(height: 28),
          _buildInfoCard(Icons.email_outlined, 'Email', email),
          const SizedBox(height: 10),
          _buildInfoCard(Icons.phone_outlined, 'Telefon', telefon),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity, height: 48,
            child: OutlinedButton.icon(
              onPressed: () => _showPasswordDialog(context),
              icon: const Icon(Icons.lock_outline, size: 20),
              label: const Text('Promena šifre'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFD32F26),
                side: const BorderSide(color: Color(0xFFD32F26)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildInfoCard(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4)],
      ),
      child: Row(children: [
        Icon(icon, color: Colors.grey[600], size: 22),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
          const SizedBox(height: 2),
          Text(value.isNotEmpty ? value : '-', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
        ]),
      ]),
    );
  }

  void _showPasswordDialog(BuildContext context) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const _PasswordChangePage()));
  }
}

class _PasswordChangePage extends StatefulWidget {
  const _PasswordChangePage();

  @override
  State<_PasswordChangePage> createState() => _PasswordChangePageState();
}

class _PasswordChangePageState extends State<_PasswordChangePage> {
  final _formKey = GlobalKey<FormState>();
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;

  Future<void> _change() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final email = Supabase.instance.client.auth.currentUser!.email!;
      await Supabase.instance.client.auth.signInWithPassword(email: email, password: _oldCtrl.text.trim());
      await Supabase.instance.client.auth.updateUser(UserAttributes(password: _newCtrl.text.trim()));
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Šifra uspešno promenjena')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Greška. Proverite trenutnu šifru.')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 20),
              Text('Brzzi', style: GoogleFonts.roboto(fontSize: 28, fontWeight: FontWeight.w800, fontStyle: FontStyle.italic, color: Color(0xFFD32F26))),
              const SizedBox(height: 16),
              const Text('Promena šifre', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Unesite trenutnu i novu šifru', style: TextStyle(fontSize: 14, color: Colors.grey[500])),
              const SizedBox(height: 40),
              TextFormField(
                controller: _oldCtrl, obscureText: true,
                validator: (v) => v == null || v.trim().isEmpty ? 'Unesite trenutnu šifru' : null,
                decoration: InputDecoration(
                  hintText: 'Trenutna šifra', isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  prefixIcon: Icon(Icons.lock_outline, color: Colors.grey[500]),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFD32F26), width: 2)),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _newCtrl, obscureText: true,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Unesite novu šifru';
                  if (v.length < 6) return 'Minimum 6 karaktera';
                  return null;
                },
                decoration: InputDecoration(
                  hintText: 'Nova šifra', isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  prefixIcon: Icon(Icons.lock, color: Colors.grey[500]),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFD32F26), width: 2)),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirmCtrl, obscureText: true,
                validator: (v) => v != _newCtrl.text ? 'Šifre se ne poklapaju' : null,
                decoration: InputDecoration(
                  hintText: 'Potvrdi novu šifru', isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  prefixIcon: Icon(Icons.lock, color: Colors.grey[500]),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey[300]!)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFD32F26), width: 2)),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 52,
                child: ElevatedButton(
                  onPressed: _loading ? null : _change,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD32F26), foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                  child: _loading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Promeni šifru', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
