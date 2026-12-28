import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/cloud/google_drive_backup_service.dart';
import 'core/storage/hive_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_lock_wrapper.dart';
import 'features/home/main_shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: AppInitializer()));
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  late Future<void> _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = HiveStorage.init();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _initFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: Colors.black,
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.credit_card, size: 60, color: AppTheme.primaryColor),
                    SizedBox(height: 20),
                    CircularProgressIndicator(color: AppTheme.primaryColor),
                  ],
                ),
              ),
            ),
          );
        }
        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: Colors.black,
              body: Center(
                child: Text('Error initializing database: ${snapshot.error}', style: const TextStyle(color: Colors.red)),
              ),
            ),
          );
        }
        return const CardVaultApp();
      },
    );
  }
}

class CardVaultApp extends ConsumerWidget {
  const CardVaultApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Initialize listener once WITHOUT rebuilding the entire MaterialApp on sync state changes
    ref.read(cloudSyncProvider);
    return MaterialApp(
      title: 'VaultX',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme, // Default to dark theme for premium feel
      builder: (context, child) => AppLockWrapper(child: child!),
      home: const MainShellScreen(),
    );
  }
}
