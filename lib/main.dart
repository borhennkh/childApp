import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'core/api/dio_client.dart';
import 'core/services/auth_service.dart';
import 'core/services/character_service.dart';
import 'features/fitness/presentation/view_models/fitness_view_model.dart';
import 'features/bonding/data/bonding_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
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
        ChangeNotifierProvider(create: (_) => BondingRepository()),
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
