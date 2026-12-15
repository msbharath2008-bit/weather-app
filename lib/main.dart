import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const weatherKey = String.fromEnvironment('OPENWEATHER_API_KEY');
const ink = Color(0xff153b55);
const blue = Color(0xff247ba0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (_) {
    // App still opens; Firebase features show setup guidance until configured.
  }
  runApp(WeatherApp(firebaseReady: firebaseReady));
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key, required this.firebaseReady});
  final bool firebaseReady;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Skyline Weather',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: blue),
      scaffoldBackgroundColor: const Color(0xfff1f6f9),
      useMaterial3: true,
    ),
    home: firebaseReady ? const AuthGate() : const SetupPage(),
  );
}

class SetupPage extends StatelessWidget {
  const SetupPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_sync, size: 76, color: blue),
            const SizedBox(height: 18),
            Text(
              'Connect Firebase',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: ink, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'The weather app is ready. Add your Firebase platform configuration to enable sign in, cloud sync, and saved searches.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'In the project terminal run:\n\n dart pub global activate flutterfire_cli\n flutterfire configure\n\nThen update main() to initialize Firebase with the generated firebase_options.dart file.',
                  textAlign: TextAlign.left,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'For weather data, add an OpenWeather API key using --dart-define=OPENWEATHER_API_KEY=YOUR_KEY.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting)
        return const LoadingPage();
      return snapshot.data == null ? const LoginPage() : const WeatherHome();
    },
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final keyForm = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  bool registering = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!keyForm.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (registering) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(
        () => error = e.message ?? 'Sign in failed. Check your details.',
      );
    } catch (_) {
      setState(
        () => error = 'Could not connect. Check your internet and try again.',
      );
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: keyForm,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.wb_cloudy, size: 68, color: blue),
              const SizedBox(height: 14),
              Text(
                'Skyline Weather',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(color: ink, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                registering
                    ? 'Create your account to save your cities'
                    : 'Sign in to see your local forecast',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 26),
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || !v.contains('@')
                    ? 'Enter a valid email'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password (6+ characters)',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.length < 6
                    ? 'Use at least 6 characters'
                    : null,
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: busy ? null : submit,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: busy
                      ? const CircularProgressIndicator()
                      : Text(registering ? 'Create account' : 'Sign in'),
                ),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        registering = !registering;
                        error = null;
                      }),
                child: Text(
                  registering
                      ? 'Already registered? Sign in'
                      : 'New here? Create an account',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class Forecast {
  Forecast({
    required this.city,
    required this.country,
    required this.temp,
    required this.feels,
    required this.humidity,
    required this.description,
    required this.icon,
  });
  final String city, country, description, icon;
  final double temp, feels;
  final int humidity;
  factory Forecast.fromJson(Map<String, dynamic> j) => Forecast(
    city: j['name'] as String? ?? 'Unknown',
    country: j['sys']?['country'] as String? ?? '',
    temp: (j['main']['temp'] as num).toDouble(),
    feels: (j['main']['feels_like'] as num).toDouble(),
    humidity: j['main']['humidity'] as int,
    description: j['weather'][0]['description'] as String,
    icon: j['weather'][0]['icon'] as String,
  );
}

Future<Forecast> fetchWeather(String city) async {
  if (weatherKey.isEmpty)
    throw Exception(
      'Add an OpenWeather API key with --dart-define=OPENWEATHER_API_KEY=YOUR_KEY.',
    );
  final uri = Uri.https('api.openweathermap.org', '/data/2.5/weather', {
    'q': city,
    'appid': weatherKey,
    'units': 'metric',
  });
  final response = await http.get(uri).timeout(const Duration(seconds: 15));
  final data = jsonDecode(response.body) as Map<String, dynamic>;
  if (response.statusCode != 200)
    throw Exception(data['message'] ?? 'Could not load weather.');
  return Forecast.fromJson(data);
}

class WeatherHome extends StatefulWidget {
  const WeatherHome({super.key});
  @override
  State<WeatherHome> createState() => _WeatherHomeState();
}

class _WeatherHomeState extends State<WeatherHome> {
  final search = TextEditingController();
  String city = 'Bengaluru';
  Future<Forecast>? forecast;
  List<String> saved = [];
  bool saving = false;
  @override
  void initState() {
    super.initState();
    _loadSaved();
    _load('Bengaluru');
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => saved = p.getStringList('saved_cities') ?? []);
  }

  void _load(String value) {
    final c = value.trim();
    if (c.isEmpty) return;
    setState(() {
      city = c;
      forecast = fetchWeather(c);
    });
  }

  Future<void> _saveCity() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => saving = true);
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('cities')
          .doc(city.toLowerCase())
          .set({'name': city, 'updatedAt': FieldValue.serverTimestamp()});
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('City saved to your account')),
        );
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save city. Check Firestore setup.'),
          ),
        );
    }
    if (mounted) setState(() => saving = false);
  }

  Future<void> _rememberCity(String value) async {
    final p = await SharedPreferences.getInstance();
    saved = [
      value,
      ...saved.where((c) => c.toLowerCase() != value.toLowerCase()),
    ].take(8).toList();
    await p.setStringList('saved_cities', saved);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Skyline Weather',
        style: TextStyle(fontWeight: FontWeight.bold, color: ink),
      ),
      actions: [
        IconButton(
          tooltip: 'Sign out',
          onPressed: () => FirebaseAuth.instance.signOut(),
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        TextField(
          controller: search,
          textInputAction: TextInputAction.search,
          onSubmitted: (v) {
            _load(v);
            _rememberCity(v.trim());
          },
          decoration: InputDecoration(
            hintText: 'Search city',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              icon: const Icon(Icons.arrow_forward),
              onPressed: () {
                _load(search.text);
                _rememberCity(search.text.trim());
              },
            ),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
          ),
        ),
        if (saved.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Wrap(
              spacing: 8,
              children: saved
                  .map(
                    (c) => ActionChip(
                      label: Text(c),
                      onPressed: () {
                        search.text = c;
                        _load(c);
                      },
                    ),
                  )
                  .toList(),
            ),
          ),
        const SizedBox(height: 18),
        FutureBuilder<Forecast>(
          future: forecast,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting)
              return const SizedBox(
                height: 360,
                child: Center(child: CircularProgressIndicator()),
              );
            if (snap.hasError)
              return _ErrorCard(
                message: snap.error.toString().replaceFirst('Exception: ', ''),
                retry: () => _load(city),
              );
            if (!snap.hasData) return const SizedBox.shrink();
            final f = snap.data!;
            return Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xff247ba0), Color(0xff70c1b3)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${f.city}, ${f.country}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Image.network(
                        'https://openweathermap.org/img/wn/${f.icon}@2x.png',
                        width: 110,
                        height: 95,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.cloud,
                          size: 76,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '${f.temp.round()}°',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 68,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        f.description.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _Metric(
                            icon: Icons.thermostat,
                            label: 'Feels like',
                            value: '${f.feels.round()}°',
                          ),
                          _Metric(
                            icon: Icons.water_drop_outlined,
                            label: 'Humidity',
                            value: '${f.humidity}%',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: saving ? null : _saveCity,
                  icon: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_upload_outlined),
                  label: const Text('Save city to Firebase'),
                ),
                const SizedBox(height: 18),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Forecast details',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: ink,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.location_city, color: blue),
                    title: const Text('Current city'),
                    subtitle: Text(f.city),
                  ),
                ),
              ],
            );
          },
        ),
        const Padding(
          padding: EdgeInsets.only(top: 16),
          child: Text(
            'Weather data provided by OpenWeather',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ),
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: Colors.white70),
      const SizedBox(width: 6),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
        ],
      ),
    ],
  );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.retry});
  final String message;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        children: [
          const Icon(Icons.cloud_off, size: 48, color: blue),
          const SizedBox(height: 12),
          const Text(
            'Weather unavailable',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
