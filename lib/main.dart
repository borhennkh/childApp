import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'core/api/dio_client.dart';
import 'core/services/auth_service.dart';
import 'core/services/character_service.dart';
import 'core/utils/emulator_detector.dart';
import 'features/fitness/presentation/view_models/fitness_view_model.dart';
import 'features/bonding/data/bonding_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  print('🚀 App starting...');
  
  // Detect emulator BEFORE anything else so widgets can read it synchronously.
  await EmulatorDetector.init();
  if (EmulatorDetector.isEmulator) {
    print('🤖 Running on emulator — fitness tap-mode enabled');
  }
  
  // Restore persisted character choice before any screen mounts
  await CharacterService.load();

  // Initialize HTTP client
  DioClient.initialize();
  print('✅ DioClient initialized');
  
  // Initialize auth service
  final authService = AuthService();
  
  // Run app first, then initialize auth in background
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authService),
        ChangeNotifierProvider(create: (_) => FitnessViewModel()),
        // BondingRepository binds its identity from the authenticated child
        // profile. The child profile id doubles as the gamification pairing id
        // (pairing_id == child_id on the backend), so the child fetches the
        // same vault/kudos/streaks the parent created. Without this wiring the
        // repo never learns its pairing id and every screen stays empty.
        ChangeNotifierProxyProvider<AuthService, BondingRepository>(
          // lazy:false → instantiate immediately and re-run `update` whenever
          // AuthService notifies (e.g. after initialize() loads the stored
          // profile). Without this the repo only binds when a consumer first
          // reads it, which is fragile across hot-reload and navigation timing.
          lazy: false,
          create: (_) => BondingRepository(),
          update: (_, auth, repo) {
            final repository = repo ?? BondingRepository();
            final profile = auth.childProfile;
            if (profile != null) {
              debugPrint('🔗 Binding BondingRepository identity: pairingId=${profile.id}');
              repository.bindIdentity(
                pairingId: profile.id,
                childId: profile.id,
              );
            } else {
              debugPrint('🔗 BondingRepository update: childProfile still null');
            }
            return repository;
          },
        ),
      ],
      child: const SmartChildhoodApp(),
    ),
  );
  
  // Initialize auth after app starts to avoid blocking
  print('⏳ Initializing AuthService...');
  try {
    await authService.initialize();
    print('✅ AuthService initialized');
  } catch (e) {
    print('❌ AuthService initialization failed: $e');
  }
}
