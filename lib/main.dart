import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'core/api/dio_client.dart';
import 'core/network/dev_http_overrides.dart';
import 'core/services/auth_service.dart';
import 'core/services/character_service.dart';
import 'features/bonding/data/bonding_repository.dart';
import 'features/fitness/presentation/view_models/fitness_view_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Trust the gateway's self-signed cert in debug builds (see class doc).
  DevHttpOverrides.installForDev();

  print('🚀 App starting...');
  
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
        // same vault/kudos/streaks the parent created. lazy:false ensures
        // bindIdentity fires as soon as AuthService loads the stored profile.
        ChangeNotifierProxyProvider<AuthService, BondingRepository>(
          lazy: false,
          create: (_) => BondingRepository(),
          update: (_, auth, repo) {
            final repository = repo ?? BondingRepository();
            final profile = auth.childProfile;
            if (profile != null) {
              repository.bindIdentity(
                pairingId: profile.id,
                childId: profile.id,
              );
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
