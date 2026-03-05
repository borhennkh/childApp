# Child App Frontend - Comprehensive Overview

**Generated:** March 3, 2026  
**Project:** SmartScreens Kids  
**Framework:** Flutter 3.9.2

---

## 1. Project Structure & Technology Stack

### Framework & Core Technologies
- **Framework:** Flutter 3.9.2
- **Language:** Dart (SDK ^3.9.2)
- **UI Framework:** Material Design 3 (Material 3 enabled)
- **Project Name:** `project` (SmartScreens Kids)

### Key Dependencies

#### Production Dependencies
```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8      # iOS-style icons
  flutter_svg: ^2.0.10         # SVG rendering support
  google_fonts: ^6.2.1          # Custom font support (Nunito, Inter)
  rive: ^0.14.2                 # Rive animations (mascot character)
```

#### Development Dependencies
```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0         # Code quality linting
```

### State Management Solution
- **Current State:** **None implemented** - Using StatefulWidget local state management
- **Architecture:** Simple widget-level state (no Provider, Bloc, Riverpod, or GetX)
- **Ready for Integration:** Yes - can easily integrate any state management solution
- **Recommendation:** Consider adding:
  - `provider` for simple state management
  - `flutter_bloc` for more complex state logic
  - `riverpod` for modern reactive state management

### HTTP Client/API Service Setup
- **Current Status:** **NOT IMPLEMENTED**
- **No HTTP client library installed** (no `http`, `dio`, or `retrofit`)
- **Mock API calls:** Currently using `Future.delayed()` for simulation
- **Needs Implementation:**
  - Install `dio` or `http` package
  - Create API service classes
  - Configure base URL and endpoints
  - Implement HTTP interceptors
  - Add token management

### Navigation/Routing Library
- **Current Implementation:** Basic `Navigator.push()` and `Navigator.pushReplacement()`
- **No router package:** Not using `go_router`, `auto_route`, or `beamer`
- **Navigation Type:** Imperative navigation with `MaterialPageRoute`
- **Ready for Router:** Yes - structure supports adding `go_router` or similar

### Storage Mechanism
- **Current Status:** **NOT IMPLEMENTED**
- **No storage package installed:**
  - No `shared_preferences` for local storage
  - No `flutter_secure_storage` for secure token storage
  - No `hive` or `sqflite` for local database
- **Needs Implementation:**
  - Add `shared_preferences` for simple key-value storage
  - Add `flutter_secure_storage` for tokens/credentials
  - Consider `hive` for offline data caching

### Assets Configuration
```yaml
assets:
  - assets/mascots.riv                      # Rive mascot animation
  - lib/assets/                             # General assets
  - lib/assets/backgrounds/day/             # Background images
```

**Asset Files:**
- `assets/mascots.riv` - Rive animated mascot character
- `lib/assets/books.png` - Onboarding page 1 image
- `lib/assets/draw.png` - Onboarding page 2 image
- `lib/assets/sport.png` - Onboarding page 3 image
- `lib/assets/backgrounds/day/day_room_bg.png` - Home screen background
- `lib/assets/backgrounds/day/day_bottom_carpet.png` - Home screen carpet overlay

---

## 2. Pairing/Authentication Flow

### Entry Screen Location
**File:** `lib/features/pairing/child_pairing_screen.dart`

**Initial Route:** This is the first screen shown when the app launches (set as `home` in MaterialApp)

```dart
// lib/app.dart
home: const ChildPairingScreen(),
```

### Pairing Code Input Implementation

#### UI Component Details
- **Widget Type:** StatefulWidget
- **Code Format:** 6-digit numeric code (OTP-style)
- **Input Method:** 6 separate TextField widgets with individual TextEditingControllers

#### Code Structure
```dart
class _ChildPairingScreenState extends State<ChildPairingScreen> {
  // 6 text controllers for each digit
  final List<TextEditingController> _controllers = 
      List.generate(6, (_) => TextEditingController());
  
  // Focus nodes for keyboard navigation
  final List<FocusNode> _focusNodes = 
      List.generate(6, (_) => FocusNode());
  
  String? _errorMessage;
  bool _isLoading = false;
}
```

#### Validation Logic
```dart
void _onOtpChanged(int index, String value) {
  // Clear error when user starts typing
  if (_errorMessage != null) {
    setState(() {
      _errorMessage = null;
    });
  }

  if (value.isNotEmpty) {
    // Auto-advance to next box
    if (index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else {
      // All boxes filled, auto-submit
      _focusNodes[index].unfocus();
      _submitCode();
    }
  }
}

Future<void> _submitCode() async {
  final code = _getOtpCode(); // Concatenates all 6 digits
  
  if (code.length != 6) {
    setState(() {
      _errorMessage = 'Please enter all 6 digits';
    });
    return;
  }

  setState(() {
    _isLoading = true;
    _errorMessage = null;
  });

  // **TODO: Replace with actual API call**
  await Future.delayed(const Duration(seconds: 2));

  // Mock validation (currently hardcoded)
  if (code == '123456') {
    // Success - navigate to child home screen
    // **TODO: Replace with actual home screen navigation**
  } else {
    setState(() {
      _errorMessage = 'Invalid or expired code. Please check and try again.';
      _isLoading = false;
    });
  }
}
```

### API Service Integration Points

**Current Status:** Mock implementation with `Future.delayed()`

**Required Implementation:**
```dart
// TODO: Create API service
class PairingApiService {
  Future<PairingResponse> verifyPairingCode(String code) async {
    // POST /api/child/pair
    // Body: { "pairingCode": "123456" }
    // Response: { "accessToken": "...", "refreshToken": "...", "childProfile": {...} }
  }
}
```

### Authentication State Management

**Current Status:** Not implemented

**Required Implementation:**
- Create `AuthService` class
- Store authentication state
- Manage access/refresh tokens
- Handle token expiration
- Provide authentication status stream

**Suggested Structure:**
```dart
// lib/core/services/auth_service.dart
class AuthService {
  String? _accessToken;
  String? _refreshToken;
  
  Future<void> authenticate(String pairingCode) async {
    // Call pairing API
    // Store tokens securely
    // Update authentication state
  }
  
  bool get isAuthenticated => _accessToken != null;
  
  Future<void> logout() async {
    // Clear tokens
    // Clear stored data
  }
}
```

### Token Storage Location

**Required Implementation:**
- Install `flutter_secure_storage` package
- Create token storage service

```dart
// lib/core/services/secure_storage_service.dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  final _storage = const FlutterSecureStorage();
  
  Future<void> saveAccessToken(String token) async {
    await _storage.write(key: 'access_token', value: token);
  }
  
  Future<String?> getAccessToken() async {
    return await _storage.read(key: 'access_token');
  }
  
  Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: 'refresh_token', value: token);
  }
  
  Future<String?> getRefreshToken() async {
    return await _storage.read(key: 'refresh_token');
  }
  
  Future<void> deleteAllTokens() async {
    await _storage.deleteAll();
  }
}
```

### Additional Features
- **QR Code Scanning:** Button present but shows "coming soon" message
- **Step Tracker:** Visual 3-step progress indicator showing pairing flow
- **Error Display:** Red error banner below OTP input with icon
- **Auto-focus:** First OTP box receives focus on load
- **Auto-submit:** Automatically submits when all 6 digits are entered

---

## 3. Onboarding Screens

### Onboarding Component Location
**File:** `lib/features/onboarding/onboarding_page.dart`

**Current Status:** Fully implemented but **NOT currently in navigation flow** (pairing screen is shown first)

### Screen Structure

#### Total Pages: 3
Each page features:
- Animated image with floating/bouncing effect
- Title text with slide-in animation
- Subtitle text with delayed fade-in
- Progress dots at bottom
- Skip button (navigate to home immediately)
- Next/Check button (advance to next page or complete)

### Onboarding Pages Content

#### Page 1: Create Your Stories
```dart
Title: "Create Your Stories"
Subtitle: "New magical stories made just for you"
Image: lib/assets/books.png
```

#### Page 2: Create Your Art
```dart
Title: "Create Your Art"
Subtitle: "Turn your drawings into magical pictures"
Image: lib/assets/draw.png
```

#### Page 3: Move Your Body
```dart
Title: "Move Your Body"
Subtitle: "Fun challenges to jump, stretch, and play"
Image: lib/assets/sport.png
```

### Navigation Flow

#### Current Implementation
```dart
// Skip button action
void _handleSkip() {
  Navigator.of(context).pushReplacement(
    MaterialPageRoute(
      builder: (context) => const HomePage(),
    ),
  );
}

// Next button action
void _handleNext() {
  if (_currentPage < _totalPages - 1) {
    // Advance to next page
    _pageController.animateToPage(_currentPage + 1, ...);
  } else {
    // Last page - navigate to home
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => const HomePage(),
      ),
    );
  }
}
```

#### PageView Configuration
- **Controller:** `PageController(initialPage: 0)`
- **Physics:** `BouncingScrollPhysics()` (swipe enabled)
- **Platform Gestures:** Yes - users can swipe between pages

### Data Collection

**Current Status:** **No data collection implemented**

The onboarding screens are purely informational/presentational. No input fields or data collection occurs.

**Potential Future Enhancements:**
- Collect child's name
- Select favorite activities
- Set preferences (theme, difficulty level)
- Avatar/profile picture selection

### Onboarding Completion Tracking

**Current Status:** **NOT IMPLEMENTED**

**Required Implementation:**
```dart
// lib/core/services/onboarding_service.dart
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingService {
  static const String _onboardingCompleteKey = 'onboarding_complete';
  
  Future<bool> isOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingCompleteKey) ?? false;
  }
  
  Future<void> markOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingCompleteKey, true);
  }
  
  Future<void> resetOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_onboardingCompleteKey);
  }
}
```

**Integration Point:**
```dart
// lib/main.dart or app.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final onboardingService = OnboardingService();
  final isOnboardingComplete = await onboardingService.isOnboardingComplete();
  
  runApp(SmartChildhoodApp(
    initialRoute: isOnboardingComplete ? '/home' : '/onboarding',
  ));
}
```

### Animation Details

The onboarding page features sophisticated animation controllers:

#### Animation Controllers (5 total)
1. **Image Controller** (800ms) - Scale, rotation, fade, slide
2. **Text Controller** (600ms) - Title and subtitle animations
3. **Floating Controller** (2000ms) - Continuous up/down float effect
4. **Particle Controller** (3000ms) - Background particles/sparkles

#### Animation Specifications
- **Entry Animation:** Staggered (image first, text after 400ms delay)
- **Page Transition:** Animations reset and replay on page change
- **Interaction Feedback:** Haptic feedback on button press
- **Gesture Support:** Swipe between pages with bounce physics

---

## 4. Home Page

### Home Page Location
**File:** `lib/features/home/home_screen.dart`  
**Associated ViewModel:** `lib/features/home/home_view_model.dart` (currently empty)

### Current Implementation

#### Rive Animation Integration
The home page features an animated mascot character using Rive:

```dart
class HomePage extends StatefulWidget {
  const HomePage({super.key});
}
```

**Key Features:**
- **Rive File:** `assets/mascots.riv`
- **State Machine:** `Animations`
- **Data Binding:** Uses Rive's ViewModel Data Binding (AutoBind)

#### Available Mascot Animations
```dart
// ViewModel triggers loaded from Rive file
ViewModelInstanceTrigger? _waveTrigger;    // anim_wave
ViewModelInstanceTrigger? _happyTrigger;   // anim_happy
ViewModelInstanceTrigger? _sadTrigger;     // anim_sad
ViewModelInstanceTrigger? _angryTrigger;   // anim_angry
ViewModelInstanceTrigger? _idleTrigger;    // anim_idle
```

**Mascot Behavior:**
- Auto-triggers "wave" animation on first load
- Returns to idle state after wave completes (2.5s delay)
- Tap on mascot triggers wave animation
- All trigger references loaded via ViewModel Data Binding

### Display Data

**Current Status:** Static visual layout, no dynamic data

**Home Screen Layers:**
1. **Background Image:** `lib/assets/backgrounds/day/day_room_bg.png` (full screen)
2. **Mascot Character:** Positioned at 35% from bottom, centered
3. **Bottom Carpet Overlay:** `lib/assets/backgrounds/day/day_bottom_carpet.png` (fixed at bottom)

**Mascot Sizing:**
- Width: 322px (15% bigger than original 280px)
- Height: 322px
- Position: Centered horizontally, 35% from bottom

### Initial Load Requirements

**Current Implementation:**
1. Load Rive animation file (`assets/mascots.riv`)
2. Initialize state machine (`Animations`)
3. Bind ViewModel triggers via AutoBind
4. Load background images from assets
5. Auto-trigger wave animation

**Future API Integration Requirements:**
```dart
// Required data from backend
class HomeData {
  final ChildProfile childProfile;
  final List<Activity> availableActivities;
  final DailyProgress progress;
  final List<Achievement> recentAchievements;
  final ParentalControls controls;
}

// Load on home screen initialization
Future<void> _loadHomeData() async {
  final homeData = await homeApiService.getHomeData();
  setState(() {
    // Update UI with loaded data
  });
}
```

### ViewModel Structure

**File:** `lib/features/home/home_view_model.dart` (currently empty)

**Suggested Implementation:**
```dart
import 'package:flutter/foundation.dart';

class HomeViewModel extends ChangeNotifier {
  bool _isLoading = true;
  String? _errorMessage;
  HomeData? _homeData;
  
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  HomeData? get homeData => _homeData;
  
  Future<void> loadHomeData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    
    try {
      _homeData = await homeApiService.getHomeData();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }
  
  void triggerMascotAnimation(String animationType) {
    // Logic to trigger mascot animations based on interactions
  }
}
```

### Expandability

The home page is designed as a landing point and can be extended to include:
- Navigation to activities (Stories, Art, Movement)
- Daily progress/rewards display
- Parent messages or notifications
- Quick access menu
- Time remaining indicator
- Activity recommendations

---

## 5. Navigation & Routing

### Current Navigation Implementation

**Type:** Imperative Navigation (Basic Flutter Navigator)

**No Routing Configuration File** - navigation is done inline within screens using:
- `Navigator.of(context).push()`
- `Navigator.of(context).pushReplacement()`

### Current Navigation Flow

```
App Launch
    ↓
ChildPairingScreen (lib/features/pairing/child_pairing_screen.dart)
    ↓ [After successful pairing]
HomePage (lib/features/home/home_screen.dart)
```

**Alternative Flow (not currently active):**
```
OnboardingPage (lib/features/onboarding/onboarding_page.dart)
    ↓ [Skip or Complete]
HomePage (lib/features/home/home_screen.dart)
```

### MaterialApp Configuration

**File:** `lib/app.dart`

```dart
class SmartChildhoodApp extends StatelessWidget {
  const SmartChildhoodApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SmartScreens Kids',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      home: const ChildPairingScreen(), // Initial route
    );
  }
}
```

### Route Definitions

**Current Status:** **No named routes defined**

**Required Implementation for Proper Routing:**

```dart
// lib/core/router/app_router.dart
class AppRouter {
  static const String pairing = '/pairing';
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String activity = '/activity';
  static const String profile = '/profile';
  
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case pairing:
        return MaterialPageRoute(builder: (_) => const ChildPairingScreen());
      case onboarding:
        return MaterialPageRoute(builder: (_) => const OnboardingPage());
      case home:
        return MaterialPageRoute(builder: (_) => const HomePage());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
}
```

**Integration with MaterialApp:**
```dart
MaterialApp(
  // ...
  initialRoute: AppRouter.pairing,
  onGenerateRoute: AppRouter.generateRoute,
);
```

### Navigation Guards/Middleware

**Current Status:** **NOT IMPLEMENTED**

**Required for Authentication Flow:**

```dart
// lib/core/router/auth_guard.dart
class AuthGuard {
  static Route<dynamic> guardRoute(RouteSettings settings, AuthService authService) {
    final isAuthenticated = authService.isAuthenticated;
    final requestedRoute = settings.name;
    
    // Protected routes
    const protectedRoutes = ['/home', '/activity', '/profile'];
    
    if (protectedRoutes.contains(requestedRoute) && !isAuthenticated) {
      // Redirect to pairing if not authenticated
      return MaterialPageRoute(builder: (_) => const ChildPairingScreen());
    }
    
    return AppRouter.generateRoute(settings);
  }
}
```

### Recommended Router Package

For a more robust routing solution, consider adding **go_router**:

```yaml
dependencies:
  go_router: ^latest_version
```

**Benefits:**
- Declarative routing
- Deep linking support
- URL-based navigation
- Route guards/redirects
- Nested navigation
- Type-safe routing

**Example Implementation:**
```dart
final router = GoRouter(
  initialLocation: '/pairing',
  redirect: (context, state) {
    final isAuthenticated = authService.isAuthenticated;
    final isGoingToPairing = state.location == '/pairing';
    
    if (!isAuthenticated && !isGoingToPairing) {
      return '/pairing';
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/pairing',
      builder: (context, state) => const ChildPairingScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingPage(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomePage(),
    ),
  ],
);
```

---

## 6. API Integration Readiness

### Current Status: ❌ NOT READY

**No API infrastructure is currently implemented.** The app uses mock data and `Future.delayed()` to simulate API calls.

### Required Dependencies

**Add to pubspec.yaml:**
```yaml
dependencies:
  dio: ^5.4.0                    # HTTP client
  retrofit: ^4.0.0               # Type-safe REST client
  json_annotation: ^4.8.1        # JSON serialization
  shared_preferences: ^2.2.2     # Local storage
  flutter_secure_storage: ^9.0.0 # Secure token storage

dev_dependencies:
  build_runner: ^2.4.7           # Code generation
  retrofit_generator: ^8.0.0     # Retrofit code generation
  json_serializable: ^6.7.1      # JSON code generation
```

### Suggested API Service Structure

```
lib/
├── core/
│   ├── api/
│   │   ├── api_client.dart          # Dio configuration
│   │   ├── api_interceptor.dart     # HTTP interceptor (auth, logging)
│   │   ├── api_constants.dart       # Base URLs, endpoints
│   │   └── api_response.dart        # Generic API response wrapper
│   ├── models/
│   │   ├── child_profile.dart
│   │   ├── pairing_response.dart
│   │   ├── activity.dart
│   │   └── error_response.dart
│   └── services/
│       ├── auth_service.dart        # Authentication logic
│       ├── pairing_service.dart     # Pairing API
│       ├── home_service.dart        # Home data API
│       └── storage_service.dart     # Local/secure storage
```

### Base URL Configuration

**Create:** `lib/core/api/api_constants.dart`

```dart
class ApiConstants {
  // Environment-based base URL
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.smartscreens.com/v1',
  );
  
  // Alternative: Use flavor-based configuration
  static String get baseUrl {
    switch (Environment.current) {
      case Environment.development:
        return 'https://dev-api.smartscreens.com/v1';
      case Environment.staging:
        return 'https://staging-api.smartscreens.com/v1';
      case Environment.production:
        return 'https://api.smartscreens.com/v1';
    }
  }
  
  // API Endpoints
  static const String pairChild = '/child/pair';
  static const String getHomeData = '/child/home';
  static const String getActivities = '/child/activities';
  static const String submitActivity = '/child/activities/{id}/submit';
  static const String getProgress = '/child/progress';
  static const String refreshToken = '/auth/refresh';
}
```

### HTTP Client Setup (Dio)

**Create:** `lib/core/api/api_client.dart`

```dart
import 'package:dio/dio.dart';
import 'api_constants.dart';
import 'api_interceptor.dart';

class ApiClient {
  static late Dio _dio;
  
  static void initialize() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        responseType: ResponseType.json,
        contentType: Headers.jsonContentType,
      ),
    );
    
    // Add interceptors
    _dio.interceptors.add(AuthInterceptor());
    _dio.interceptors.add(LoggingInterceptor());
  }
  
  static Dio get instance => _dio;
}
```

### HTTP Interceptor Setup

**Create:** `lib/core/api/api_interceptor.dart`

```dart
import 'package:dio/dio.dart';
import '../services/storage_service.dart';
import 'api_constants.dart';

class AuthInterceptor extends Interceptor {
  final StorageService _storageService = StorageService();
  
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    // Add access token to headers
    final accessToken = await _storageService.getAccessToken();
    if (accessToken != null) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }
    
    handler.next(options);
  }
  
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // Handle token expiration (401 Unauthorized)
    if (err.response?.statusCode == 401) {
      // Try to refresh token
      final refreshToken = await _storageService.getRefreshToken();
      if (refreshToken != null) {
        try {
          final newTokens = await _refreshAccessToken(refreshToken);
          await _storageService.saveAccessToken(newTokens.accessToken);
          await _storageService.saveRefreshToken(newTokens.refreshToken);
          
          // Retry original request with new token
          final opts = err.requestOptions;
          opts.headers['Authorization'] = 'Bearer ${newTokens.accessToken}';
          final response = await Dio().fetch(opts);
          return handler.resolve(response);
        } catch (e) {
          // Refresh failed - logout user
          await _storageService.clearAll();
          // Navigate to pairing screen
          return handler.reject(err);
        }
      }
    }
    
    handler.next(err);
  }
  
  Future<TokenResponse> _refreshAccessToken(String refreshToken) async {
    final response = await Dio().post(
      '${ApiConstants.baseUrl}${ApiConstants.refreshToken}',
      data: {'refreshToken': refreshToken},
    );
    return TokenResponse.fromJson(response.data);
  }
}

class LoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    print('📤 REQUEST[${options.method}] => ${options.uri}');
    print('Headers: ${options.headers}');
    print('Body: ${options.data}');
    handler.next(options);
  }
  
  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    print('📥 RESPONSE[${response.statusCode}] => ${response.requestOptions.uri}');
    print('Data: ${response.data}');
    handler.next(response);
  }
  
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    print('❌ ERROR[${err.response?.statusCode}] => ${err.requestOptions.uri}');
    print('Message: ${err.message}');
    print('Data: ${err.response?.data}');
    handler.next(err);
  }
}
```

### Error Handling Approach

**Create:** `lib/core/api/api_response.dart`

```dart
class ApiResponse<T> {
  final T? data;
  final String? error;
  final bool success;
  
  ApiResponse.success(this.data)
      : success = true,
        error = null;
  
  ApiResponse.error(this.error)
      : success = false,
        data = null;
}
```

**Create:** `lib/core/models/error_response.dart`

```dart
import 'package:json_annotation/json_annotation.dart';

part 'error_response.g.dart';

@JsonSerializable()
class ErrorResponse {
  final int code;
  final String message;
  final String? detail;
  final Map<String, dynamic>? errors;
  
  ErrorResponse({
    required this.code,
    required this.message,
    this.detail,
    this.errors,
  });
  
  factory ErrorResponse.fromJson(Map<String, dynamic> json) => 
      _$ErrorResponseFromJson(json);
  
  Map<String, dynamic> toJson() => _$ErrorResponseToJson(this);
}
```

### API Service Example

**Create:** `lib/core/services/pairing_service.dart`

```dart
import 'package:dio/dio.dart';
import '../api/api_client.dart';
import '../api/api_constants.dart';
import '../api/api_response.dart';
import '../models/pairing_response.dart';
import '../models/error_response.dart';

class PairingService {
  final Dio _dio = ApiClient.instance;
  
  Future<ApiResponse<PairingResponse>> verifyPairingCode(String code) async {
    try {
      final response = await _dio.post(
        ApiConstants.pairChild,
        data: {
          'pairingCode': code,
        },
      );
      
      final pairingResponse = PairingResponse.fromJson(response.data);
      return ApiResponse.success(pairingResponse);
      
    } on DioException catch (e) {
      if (e.response != null) {
        final errorResponse = ErrorResponse.fromJson(e.response!.data);
        return ApiResponse.error(errorResponse.message);
      } else {
        return ApiResponse.error('Network error: ${e.message}');
      }
    } catch (e) {
      return ApiResponse.error('Unexpected error: $e');
    }
  }
}
```

### Model Example

**Create:** `lib/core/models/pairing_response.dart`

```dart
import 'package:json_annotation/json_annotation.dart';

part 'pairing_response.g.dart';

@JsonSerializable()
class PairingResponse {
  final String accessToken;
  final String refreshToken;
  final ChildProfile childProfile;
  
  PairingResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.childProfile,
  });
  
  factory PairingResponse.fromJson(Map<String, dynamic> json) => 
      _$PairingResponseFromJson(json);
  
  Map<String, dynamic> toJson() => _$PairingResponseToJson(this);
}

@JsonSerializable()
class ChildProfile {
  final String id;
  final String name;
  final int age;
  final String? avatarUrl;
  
  ChildProfile({
    required this.id,
    required this.name,
    required this.age,
    this.avatarUrl,
  });
  
  factory ChildProfile.fromJson(Map<String, dynamic> json) => 
      _$ChildProfileFromJson(json);
  
  Map<String, dynamic> toJson() => _$ChildProfileToJson(this);
}
```

### Integration Steps

1. **Add dependencies to pubspec.yaml**
2. **Run code generation:**
   ```bash
   flutter pub get
   flutter pub run build_runner build --delete-conflicting-outputs
   ```
3. **Initialize API client in main.dart:**
   ```dart
   void main() async {
     WidgetsFlutterBinding.ensureInitialized();
     ApiClient.initialize();
     runApp(const SmartChildhoodApp());
   }
   ```
4. **Replace mock calls in pairing screen:**
   ```dart
   Future<void> _submitCode() async {
     final code = _getOtpCode();
     
     setState(() {
       _isLoading = true;
       _errorMessage = null;
     });
     
     final pairingService = PairingService();
     final response = await pairingService.verifyPairingCode(code);
     
     if (response.success && response.data != null) {
       // Store tokens
       final storageService = StorageService();
       await storageService.saveAccessToken(response.data!.accessToken);
       await storageService.saveRefreshToken(response.data!.refreshToken);
       
       // Navigate to home
       Navigator.of(context).pushReplacement(
         MaterialPageRoute(builder: (_) => const HomePage()),
       );
     } else {
       setState(() {
         _errorMessage = response.error ?? 'Unknown error occurred';
         _isLoading = false;
       });
     }
   }
   ```

---

## 7. Key Files Reference

### Main Entry Point
- **File:** `lib/main.dart`
- **Purpose:** App initialization, runs SmartChildhoodApp widget
- **Lines:** 7 lines (very minimal)

### App Configuration
- **File:** `lib/app.dart`
- **Purpose:** MaterialApp configuration, theme setup, initial route
- **Key Configs:**
  - Theme: `AppTheme.lightTheme` / `AppTheme.darkTheme`
  - Initial Route: `ChildPairingScreen`
  - Title: "SmartScreens Kids"

### Theme Configuration
- **File:** `lib/core/theme/app_theme.dart`
- **Purpose:** Complete theme specifications for light and dark modes
- **Lines:** 791 lines
- **Key Exports:**
  - `AppTheme.lightTheme`
  - `AppTheme.darkTheme`
  - `AppTheme.gradientBackground`
  - Color constants (gradientStart, gradientEnd, primary colors, etc.)
  - Typography system (Google Fonts - Nunito, Inter)
  - Component themes (buttons, cards, app bar, etc.)

### Feature Files

#### Pairing Feature
- **Main Screen:** `lib/features/pairing/child_pairing_screen.dart`
- **Lines:** 644 lines
- **Purpose:** 6-digit code entry, validation, pairing logic
- **Dependencies:** flutter/material, flutter/services
- **Current Navigation Target:** Home screen (on success)

#### Onboarding Feature
- **Main Screen:** `lib/features/onboarding/onboarding_page.dart`
- **Lines:** 600 lines
- **Purpose:** 3-page swipeable onboarding with animations
- **Dependencies:** flutter/material, flutter/services, dart:math
- **Current Status:** Not in active navigation flow

#### Home Feature
- **Main Screen:** `lib/features/home/home_screen.dart`
- **Lines:** ~150 lines
- **Purpose:** Rive mascot animation display, main hub
- **Dependencies:** flutter/material, rive package
- **ViewModel:** `lib/features/home/home_view_model.dart` (empty, ready for implementation)

### Core Files

#### Animations
- **File:** `lib/core/animations/animated_background.dart`
- **Purpose:** Gradient background animation (8-second transition)
- **Usage:** Can be used in any screen requiring animated background

#### Widgets
- **Folder:** `lib/core/widgets/`
- **Current Status:** Empty (contains only .gitkeep)
- **Purpose:** Reusable custom widgets would go here

### Environment/Configuration Files

**Current Status:** **NO ENVIRONMENT FILES**

**Required Implementation:**

#### 1. Create Environment Configuration
**File:** `lib/core/config/environment.dart`

```dart
enum Environment {
  development,
  staging,
  production,
}

class EnvironmentConfig {
  static Environment _current = Environment.development;
  
  static Environment get current => _current;
  
  static void setEnvironment(Environment env) {
    _current = env;
  }
  
  static String get apiBaseUrl {
    switch (_current) {
      case Environment.development:
        return 'https://dev-api.smartscreens.com/v1';
      case Environment.staging:
        return 'https://staging-api.smartscreens.com/v1';
      case Environment.production:
        return 'https://api.smartscreens.com/v1';
    }
  }
  
  static bool get isProduction => _current == Environment.production;
  static bool get enableLogging => _current != Environment.production;
}
```

#### 2. Create Constants File
**File:** `lib/core/config/app_constants.dart`

```dart
class AppConstants {
  // App Info
  static const String appName = 'SmartScreens Kids';
  static const String appVersion = '1.0.0';
  
  // Pairing
  static const int pairingCodeLength = 6;
  static const Duration pairingTimeout = Duration(seconds: 30);
  
  // Storage Keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String childProfileKey = 'child_profile';
  static const String onboardingCompleteKey = 'onboarding_complete';
  
  // Animation Durations
  static const Duration shortAnimation = Duration(milliseconds: 300);
  static const Duration mediumAnimation = Duration(milliseconds: 600);
  static const Duration longAnimation = Duration(milliseconds: 1000);
  
  // Mascot Animations
  static const Duration mascotWaveDuration = Duration(milliseconds: 2500);
  static const Duration mascotIdleDelay = Duration(milliseconds: 100);
  
  // API Timeouts
  static const Duration apiConnectTimeout = Duration(seconds: 30);
  static const Duration apiReceiveTimeout = Duration(seconds: 30);
  
  // URLs
  static const String privacyPolicyUrl = 'https://smartscreens.com/privacy';
  static const String termsOfServiceUrl = 'https://smartscreens.com/terms';
  static const String supportUrl = 'https://smartscreens.com/support';
}
```

### Auth Service/Session Management

**Current Status:** **NOT IMPLEMENTED**

**Required Implementation:**

**File:** `lib/core/services/auth_service.dart`

```dart
import 'package:flutter/foundation.dart';
import '../models/child_profile.dart';
import 'storage_service.dart';
import 'pairing_service.dart';

class AuthService extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  final PairingService _pairingService = PairingService();
  
  String? _accessToken;
  String? _refreshToken;
  ChildProfile? _childProfile;
  bool _isAuthenticated = false;
  
  bool get isAuthenticated => _isAuthenticated;
  ChildProfile? get childProfile => _childProfile;
  
  /// Initialize auth service - check for existing tokens
  Future<void> initialize() async {
    _accessToken = await _storageService.getAccessToken();
    _refreshToken = await _storageService.getRefreshToken();
    
    if (_accessToken != null) {
      // TODO: Validate token with backend
      _isAuthenticated = true;
      // TODO: Load child profile
    }
    
    notifyListeners();
  }
  
  /// Authenticate with pairing code
  Future<bool> authenticate(String pairingCode) async {
    try {
      final response = await _pairingService.verifyPairingCode(pairingCode);
      
      if (response.success && response.data != null) {
        _accessToken = response.data!.accessToken;
        _refreshToken = response.data!.refreshToken;
        _childProfile = response.data!.childProfile;
        _isAuthenticated = true;
        
        // Save to secure storage
        await _storageService.saveAccessToken(_accessToken!);
        await _storageService.saveRefreshToken(_refreshToken!);
        await _storageService.saveChildProfile(_childProfile!);
        
        notifyListeners();
        return true;
      }
      
      return false;
    } catch (e) {
      debugPrint('Authentication error: $e');
      return false;
    }
  }
  
  /// Logout and clear all data
  Future<void> logout() async {
    _accessToken = null;
    _refreshToken = null;
    _childProfile = null;
    _isAuthenticated = false;
    
    await _storageService.clearAll();
    
    notifyListeners();
  }
  
  /// Check if token is expired (requires jwt_decoder package)
  bool isTokenExpired() {
    if (_accessToken == null) return true;
    // TODO: Implement JWT expiration check
    return false;
  }
}
```

---

## 8. Project Architecture Summary

### Current Architecture Pattern
**Pattern:** **Simple Widget-Based Architecture**
- No formal architecture pattern (MVC, MVVM, Clean Architecture, etc.)
- State managed within StatefulWidget classes
- Direct widget-to-widget navigation
- No separation of concerns (UI + Logic mixed)

### Recommended Architecture Evolution

#### Phase 1: Add State Management
- Integrate `provider` package
- Create ViewModels for each feature
- Separate business logic from UI

#### Phase 2: Add Services Layer
- Create service classes for API calls
- Implement repository pattern for data management
- Add local storage abstraction

#### Phase 3: Implement MVVM Pattern
```
lib/
├── core/
│   ├── api/          # API client, interceptors
│   ├── models/       # Data models
│   ├── services/     # Business logic services
│   ├── repositories/ # Data repositories
│   └── utils/        # Helper functions
├── features/
│   ├── pairing/
│   │   ├── models/
│   │   ├── views/
│   │   ├── viewmodels/
│   │   └── widgets/
│   ├── onboarding/
│   └── home/
└── main.dart
```

---

## 9. Development Roadmap for Backend Integration

### Priority 1: Essential Infrastructure (Week 1)
1. ✅ Add `dio`, `shared_preferences`, `flutter_secure_storage` packages
2. ✅ Create API client and interceptor setup
3. ✅ Implement secure storage service
4. ✅ Create auth service
5. ✅ Add environment configuration

### Priority 2: Pairing Flow Integration (Week 1-2) #### Tasks:
- Create pairing API service
- Implement pairing response model
- Replace mock validation with real API call
- Add token storage after successful pairing
- Implement error handling and retry logic
- Add loading states and error messages

### Priority 3: Navigation & State Management (Week 2)
- Add `provider` or `flutter_bloc` package
- Implement proper routing (consider `go_router`)
- Add authentication guards
- Create navigation based on auth state
- Implement onboarding completion tracking

### Priority 4: Home Screen Data Integration (Week 3)
- Create home API service
- Define home data models
- Implement home ViewModel
- Add pull-to-refresh
- Add offline caching
- Implement mascot animation triggers based on data

### Priority 5: Additional Features (Week 4+)
- Activity screens
- Progress tracking
- Notifications
- Settings page
- Profile management
- Parent messaging

---

## 10. Critical Code Snippets

### Current Pairing Submission Logic
**Location:** `lib/features/pairing/child_pairing_screen.dart:105-137`

```dart
Future<void> _submitCode() async {
  final code = _getOtpCode();
  
  if (code.length != 6) {
    setState(() {
      _errorMessage = 'Please enter all 6 digits';
    });
    return;
  }

  setState(() {
    _isLoading = true;
    _errorMessage = null;
  });

  // Simulate API call
  await Future.delayed(const Duration(seconds: 2));

  // Mock validation (replace with actual API call)
  if (code == '123456') {
    // Success - navigate to child home screen
    if (mounted) {
      // TODO: Replace with actual home screen navigation
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Successfully paired!'),
          backgroundColor: successGreen,
        ),
      );
    }
  } else {
    // Error - show error message
    setState(() {
      _errorMessage = 'Invalid or expired code. Please check and try again.';
      _isLoading = false;
    });
  }
}
```

**Integration Points:**
1. Line 114: Replace `Future.delayed()` with API call
2. Line 117: Replace hardcoded validation
3. Line 119-126: Add navigation to home screen
4. Line 119: Store tokens before navigation
5. Line 128-133: Parse error from API response

### App Entry Point
**Location:** `lib/main.dart:1-7`

```dart
import 'package:flutter/material.dart';
import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SmartChildhoodApp());
}
```

**Future Enhancements:**
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize API client
  ApiClient.initialize();
  
  // Initialize services
  final authService = AuthService();
  await authService.initialize();
  
  final onboardingService = OnboardingService();
  final hasCompletedOnboarding = await onboardingService.isOnboardingComplete();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authService),
        Provider.value(value: onboardingService),
      ],
      child: const SmartChildhoodApp(),
    ),
  );
}
```

### Theme Gradient Configuration
**Location:** `lib/core/theme/app_theme.dart:652-673`

```dart
static BoxDecoration get gradientBackground => const BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF6366F1), // Deep indigo
      Color(0xFF8B5CF6), // Purple
    ],
    stops: [0.0, 1.0],
  ),
);
```

---

## 11. Testing Recommendations

### Current Testing Status
**Test Files:** `test/widget_test.dart` (default Flutter test)

**Current Coverage:** None (0%)

### Recommended Test Structure

```
test/
├── unit/
│   ├── services/
│   │   ├── auth_service_test.dart
│   │   ├── pairing_service_test.dart
│   │   └── storage_service_test.dart
│   ├── viewmodels/
│   │   ├── home_viewmodel_test.dart
│   │   └── pairing_viewmodel_test.dart
│   └── utils/
├── widget/
│   ├── pairing/
│   │   └── child_pairing_screen_test.dart
│   ├── onboarding/
│   │   └── onboarding_page_test.dart
│   └── home/
│       └── home_screen_test.dart
└── integration/
    ├── pairing_flow_test.dart
    ├── onboarding_flow_test.dart
    └── authentication_flow_test.dart
```

### Testing Packages to Add
```yaml
dev_dependencies:
  mockito: ^5.4.4
  mocktail: ^1.0.2
  integration_test:
    sdk: flutter
  flutter_test:
    sdk: flutter
```

---

## 12. Security Considerations

### Current Security Status: ⚠️ NEEDS ATTENTION

#### Issues to Address:
1. **No Token Security:** Tokens not currently stored (when implemented, must use flutter_secure_storage)
2. **No Certificate Pinning:** API calls should implement SSL pinning
3. **No Code Obfuscation:** Production builds should enable obfuscation
4. **No Root Detection:** Should detect jailbroken/rooted devices
5. **Hardcoded Validation:** Pairing code validation is currently client-side only

#### Security Implementation Checklist:
- [ ] Install `flutter_secure_storage` for token storage
- [ ] Implement SSL certificate pinning
- [ ] Add ProGuard rules for Android
- [ ] Enable code obfuscation for release builds
- [ ] Add root/jailbreak detection
- [ ] Implement token refresh mechanism
- [ ] Add request signing
- [ ] Implement rate limiting on client side
- [ ] Add biometric authentication option
- [ ] Sanitize all user inputs

---

## 13. Performance Optimizations

### Current Performance Considerations:

#### Assets:
- **Rive Animation:** `assets/mascots.riv` (check file size, should be < 500KB)
- **Background Images:** PNG format (consider WebP for better compression)
- **SVG Support:** Available but not currently used

#### Recommended Optimizations:
1. **Image Optimization:**
   - Convert PNGs to WebP format
   - Add different resolutions for various screen densities
   - Implement lazy loading for images

2. **Animation Performance:**
   - Monitor Rive animation performance on low-end devices
   - Consider reducing animation complexity for older devices
   - Use `RepaintBoundary` for isolated animations

3. **Code Optimization:**
   - Implement const constructors where possible
   - Use `ListView.builder` for scrollable lists (when implemented)
   - Add pagination for API data

4. **State Management:**
   - Implement proper state management to prevent unnecessary rebuilds
   - Use `ValueListenableBuilder` for targeted updates

5. **API Performance:**
   - Implement request caching
   - Add request deduplication
   - Use GraphQL for flexible data fetching (optional)

---

## Conclusion

The SmartScreens Kids app has a solid foundation with well-designed UI components and animations. However, it currently lacks backend integration, state management, and API connectivity. The architecture is ready for these additions without requiring significant refactoring.

### Next Steps:
1. **Immediate:** Add necessary dependencies (dio, storage packages)
2. **Week 1:** Implement API services and authentication flow
3. **Week 2:** Add state management and routing
4. **Week 3:** Integrate backend data into home screen
5. **Week 4+:** Build out additional features

The codebase is clean, well-organized, and follows Flutter best practices, making backend integration straightforward.

---

**Document Version:** 1.0  
**Last Updated:** March 3, 2026  
**Author:** GitHub Copilot  
**Contact:** For questions about this document or the codebase, refer to the project team.
