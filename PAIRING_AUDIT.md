# PAIRING AUDIT REPORT

**Generated**: March 5, 2026  
**Auditor**: Code Auditor  
**Project**: SmartScreens Kids (Flutter Child App)

---

## 1. App Overview

### Framework & Language
- **Framework**: Flutter (Dart SDK ^3.9.2)
- **Platform Support**: Android, iOS, Web, Windows, macOS, Linux

### State Management Solution
- **Provider** (v6.1.1) - `ChangeNotifier` pattern used
- Main state holder: `AuthService` (extends `ChangeNotifier`)
- Providers are registered in `main.dart` via `MultiProvider`

### HTTP Client
- **Dio** (v5.4.0) - Modern HTTP client for Dart
- Configured via singleton `DioClient` class
- Base URL: `http://10.0.2.2:3000` (Android emulator default)
- Timeout: 30 seconds (connect & receive)
- Content type: JSON

### Device Identity Storage
After successful pairing, the following are stored:

| Data | Storage Type | Storage Key |
|------|--------------|-------------|
| Access Token | Flutter Secure Storage | `device_access_token` |
| Refresh Token | Flutter Secure Storage | `device_refresh_token` |
| Child Profile (JSON) | Shared Preferences | `child_profile` |

**Note**: `deviceId` is returned from the pairing API but is **NOT currently stored** separately. It is only present in the `PairingResponse` object and then discarded. The device is identified via its access/refresh tokens.

### Persisted Keys/Values

**Secure Storage (flutter_secure_storage)**:
- `device_access_token` → JWT access token
- `device_refresh_token` → JWT refresh token

**Shared Preferences**:
- `child_profile` → JSON string containing:
  - `id` (child ID)
  - `name` (child's name)
  - `age` (child's age)
  - `avatarId` (avatar identifier)
  - `status` (account status)
  - `createdAt` (timestamp)
  - `parentId` (parent's ID)
- `onboarding_complete` → Boolean flag (whether intro was shown)

### Folder/Module Structure

```
lib/
├── main.dart                    # App entry point
├── app.dart                     # Root widget with routing logic
├── core/
│   ├── api/
│   │   ├── dio_client.dart      # HTTP client singleton
│   │   ├── api_endpoints.dart   # Endpoint constants
│   │   └── api_interceptor.dart # Request/response interceptors
│   ├── constants/
│   │   └── app_constants.dart   # App-wide constants (API base URL, storage keys)
│   ├── models/
│   │   ├── pairing_response.dart # Pairing API response model
│   │   ├── child_profile.dart    # Child profile model
│   │   └── api_error.dart        # API error model
│   ├── services/
│   │   ├── auth_service.dart     # Authentication state management
│   │   ├── pairing_service.dart  # Pairing API calls
│   │   ├── storage_service.dart  # Secure storage & SharedPrefs wrapper
│   │   └── onboarding_service.dart # Onboarding state
│   ├── theme/
│   └── widgets/
└── features/
    ├── pairing/
    │   └── child_pairing_screen.dart # Pairing UI
    ├── onboarding/
    │   └── onboarding_page.dart      # First-time intro
    └── home/
        └── home_screen.dart          # Main app screen
```

---

## 2. App Entry Point & Routing Logic

### First Screen on Cold Launch

The app shows a **loading screen** while checking auth state, then routes to either:
1. **Pairing Screen** (if not authenticated)
2. **Home Screen** (if authenticated)

### Routing Decision Logic

**File**: `lib/app.dart`

The routing decision is made in the `Consumer<AuthService>` widget builder:

1. If `authService.isLoading == true` → Show loading spinner
2. If `authService.isAuthenticated == true` → Navigate to `HomePage`
3. If `authService.isAuthenticated == false` → Navigate to `ChildPairingScreen`

`authService.isAuthenticated` is determined by:
- Checking if **both** `accessToken` (from secure storage) **and** `childProfile` (from shared prefs) exist
- This check happens in `AuthService.initialize()` called from `main.dart`

### Exact Routing Code

```dart
// File: lib/app.dart
@override
Widget build(BuildContext context) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'SmartScreens Kids',
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: ThemeMode.light,
    home: Consumer<AuthService>(
      builder: (context, authService, child) {
        // Show loading screen while checking auth state
        if (authService.isLoading) {
          return Scaffold(
            body: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.gradientStart,
                    AppTheme.gradientEnd,
                  ],
                ),
              ),
              child: const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                ),
              ),
            ),
          );
        }
        
        // Show pairing screen if not authenticated
        // Show home screen if authenticated
        return authService.isAuthenticated
            ? const HomePage()
            : const ChildPairingScreen();
      },
    ),
  );
}
```

**Auth Check Code** (called on app startup):

```dart
// File: lib/core/services/auth_service.dart
Future<void> initialize() async {
  _isLoading = true;
  notifyListeners();
  
  try {
    final accessToken = await _storageService.getAccessToken();
    final childProfile = await _storageService.getChildProfile();
    
    if (accessToken != null && childProfile != null) {
      _isAuthenticated = true;
      _childProfile = childProfile;
    } else {
      _isAuthenticated = false;
      _childProfile = null;
    }
  } catch (e) {
    debugPrint('Error initializing auth: $e');
    _isAuthenticated = false;
    _childProfile = null;
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}
```

---

## 3. Pairing-Related Files

### Complete File Inventory

| File Path | Purpose | Exposed Functions/Methods |
|-----------|---------|---------------------------|
| **lib/main.dart** | App entry point; initializes services | `main()` |
| **lib/app.dart** | Root widget; routing logic | `SmartChildhoodApp` widget |
| **lib/core/constants/app_constants.dart** | App constants (API URL, storage keys, timeouts) | Static constants only |
| **lib/core/api/dio_client.dart** | HTTP client singleton initialization | `DioClient.initialize()`, `DioClient.instance` |
| **lib/core/api/api_endpoints.dart** | API endpoint constants | `ApiEndpoints.completePairing`, `ApiEndpoints.refreshToken` |
| **lib/core/api/api_interceptor.dart** | Adds auth headers to requests; logs API calls | `AuthInterceptor`, `LoggingInterceptor` |
| **lib/core/models/pairing_response.dart** | Pairing API response model | `PairingResponse.fromJson()`, `.toJson()` |
| **lib/core/models/child_profile.dart** | Child profile data model | `ChildProfile.fromJson()`, `.toJson()` |
| **lib/core/models/api_error.dart** | API error model with user-friendly messages | `ApiError.fromJson()`, `.userFriendlyMessage` |
| **lib/core/services/storage_service.dart** | Wrapper for secure storage & shared prefs | `saveAccessToken()`, `getAccessToken()`, `saveRefreshToken()`, `getRefreshToken()`, `saveChildProfile()`, `getChildProfile()`, `clearAll()` |
| **lib/core/services/pairing_service.dart** | Pairing API calls | `completePairing()`, `refreshTokens()` |
| **lib/core/services/auth_service.dart** | Authentication state & token management | `initialize()`, `authenticate()`, `ensureValidToken()`, `refreshAccessToken()`, `logout()` |
| **lib/core/services/onboarding_service.dart** | Onboarding state tracking | `isOnboardingComplete()`, `markOnboardingComplete()`, `resetOnboarding()` |
| **lib/features/pairing/child_pairing_screen.dart** | Pairing UI screen | `ChildPairingScreen` widget, `_submitCode()` |

### Detailed File Descriptions

#### **lib/core/services/pairing_service.dart**
- Makes HTTP POST to `/pairing/complete` with `childId` + `code`
- Parses response into `PairingResponse` model
- Makes HTTP POST to `/device/refresh` to refresh tokens
- Handles network errors and API errors

**Exposed Methods**:
```dart
Future<PairingResponse> completePairing({required String childId, required String code})
Future<Map<String, String>> refreshTokens(String refreshToken)
```

#### **lib/core/services/auth_service.dart**
- Manages authentication state (authenticated/loading/logged out)
- Calls `PairingService.completePairing()` on pairing
- Stores tokens and child profile after successful pairing
- Implements JWT expiration check and token refresh logic
- Notifies listeners on state changes (Provider pattern)

**Exposed Methods**:
```dart
Future<void> initialize()
Future<void> authenticate({required String childId, required String code})
Future<void> ensureValidToken()
Future<void> refreshAccessToken()
Future<void> logout()
```

#### **lib/core/services/storage_service.dart**
- Wraps `flutter_secure_storage` for token storage (encrypted)
- Wraps `shared_preferences` for profile + settings
- Provides `clearAll()` to wipe all data on logout

**Exposed Methods**:
```dart
Future<void> saveAccessToken(String token)
Future<String?> getAccessToken()
Future<void> saveRefreshToken(String token)
Future<String?> getRefreshToken()
Future<void> saveChildProfile(ChildProfile profile)
Future<ChildProfile?> getChildProfile()
Future<void> deleteTokens()
Future<void> deleteChildProfile()
Future<void> clearAll()
```

#### **lib/features/pairing/child_pairing_screen.dart**
- Full-screen pairing UI with step tracker
- Child ID text input + 6-digit OTP-style code input
- Auto-advances focus between OTP boxes
- Auto-submits when all 6 digits entered
- Displays error banners for API errors
- Navigates to onboarding or home screen after success

**Exposed Methods**:
```dart
Future<void> _submitCode() // Internal method, called on button press
```

---

## 4. API Layer — Pairing Call

### HTTP Method & URL

**Method**: `POST`  
**Endpoint**: `/pairing/complete`  
**Full URL**: `{baseUrl}/pairing/complete`  
**Default Base URL**: `http://10.0.2.2:3000` (Android emulator)

### Request Headers

| Header | Value | Added By |
|--------|-------|----------|
| `Content-Type` | `application/json` | Dio BaseOptions |
| ~~Authorization~~ | ~~(none)~~ | **Explicitly skipped** by `AuthInterceptor` for pairing endpoint |

### Request Body

**Format**: JSON

```json
{
  "childId": "string (child's unique ID from parent app)",
  "code": "string (6-digit pairing code)"
}
```

**Example**:
```json
{
  "childId": "child_abc123",
  "code": "123456"
}
```

### Response Consumption

**Expected Response** (HTTP 200):
```json
{
  "accessToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "refreshToken": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "deviceId": "device_xyz789",
  "childProfile": {
    "id": "child_abc123",
    "name": "Emma",
    "age": 8,
    "avatarId": "avatar1",
    "status": "active",
    "createdAt": "2026-03-01T10:30:00Z",
    "parentId": "parent_def456"
  }
}
```

**Response Processing**:

1. Response parsed into `PairingResponse` model using `json_serializable`
2. `accessToken` → Stored in secure storage under key `device_access_token`
3. `refreshToken` → Stored in secure storage under key `device_refresh_token`
4. `deviceId` → **NOT STORED** (⚠️ potential issue)
5. `childProfile` → Serialized to JSON string, stored in SharedPrefs under key `child_profile`
6. `AuthService` state updated: `_isAuthenticated = true`, `_childProfile = response.childProfile`
7. UI notified via `notifyListeners()`

### What is Stored After Success

| Field | Storage Location | Storage Key |
|-------|------------------|-------------|
| `accessToken` | Flutter Secure Storage | `device_access_token` |
| `refreshToken` | Flutter Secure Storage | `device_refresh_token` |
| `deviceId` | ❌ **NOT STORED** | N/A |
| `childProfile` object | SharedPreferences (as JSON string) | `child_profile` |

### Error Handling

**Network Errors**:
- Caught as `DioException` with `e.response == null`
- Returns generic message: "Network error. Please check your internet connection."

**API Errors** (HTTP 4xx/5xx):
- Parsed into `ApiError` model from response body
- Error codes mapped to user-friendly messages in `ApiError.userFriendlyMessage`:

| Error Code | HTTP Status (expected) | User Message |
|------------|------------------------|--------------|
| `PAIRING_SESSION_NOT_FOUND` | 404 | "No active pairing session found. Please ask your parent to start pairing again." |
| `PAIRING_CODE_EXPIRED` | 410 | "This code has expired. Please ask your parent for a new code." |
| `PAIRING_CODE_INVALID` | 400 | "Invalid code. Please check the code and try again." |
| (other) | (varies) | Original error message from API |

**Error Display**:
- Error message shown in red banner below code input
- Loading state cleared (`_isLoading = false`)
- User can retry without leaving screen

### Code Reference

**File**: `lib/core/services/pairing_service.dart`

```dart
Future<PairingResponse> completePairing({
  required String childId,
  required String code,
}) async {
  try {
    final response = await _dio.post(
      ApiEndpoints.completePairing,
      data: {
        'childId': childId,
        'code': code,
      },
    );
    
    if (response.statusCode == 200) {
      return PairingResponse.fromJson(response.data as Map<String, dynamic>);
    } else {
      throw ApiError.fromJson(response.data as Map<String, dynamic>);
    }
  } on DioException catch (e) {
    if (e.response != null) {
      throw ApiError.fromJson(e.response!.data as Map<String, dynamic>);
    } else {
      throw ApiError(
        statusCode: 0,
        message: 'Network error. Please check your internet connection.',
        code: 'NETWORK_ERROR',
      );
    }
  }
}
```

---

## 5. Pairing Screen / UI

### Screen Details

**Component Name**: `ChildPairingScreen`  
**File Path**: `lib/features/pairing/child_pairing_screen.dart`  
**Type**: StatefulWidget (with `SingleTickerProviderStateMixin` for animations)

### What It Renders

1. **Hero Banner** - Gradient card with app branding and welcome message
2. **Step Tracker** (3 steps):
   - Step 1: "SmartScreens Kids is ready" ✅ (pre-completed)
   - Step 2: "Get the code from the parent app" (info card with instructions)
   - Step 3: "Enter the pairing code" (input fields)
3. **Child ID Input** - Single text field for child's unique ID
4. **6-Digit Code Input** - OTP-style input (6 separate boxes, auto-advance)
5. **QR Code Button** - Outlined button (currently shows "coming soon" snackbar)
6. **Submit Button** - Primary action button ("Connect to Parent")
7. **Error Banner** - Red alert box (shown on API errors)

**Visual Design**:
- Color scheme: Purple/violet primary (#7A5AF8), light tints, white background
- Animated entry (fade + slide up)
- Step tracker with vertical connector lines
- Auto-focus on first OTP box
- Auto-submit when all 6 digits entered

### User Actions Handled

1. **Type Child ID** → Clears error message, enables validation
2. **Type Code Digits** → Auto-advances to next box, clears error
3. **Auto-Submit** → When 6th digit entered, calls `_submitCode()`
4. **Tap "Connect to Parent"** → Calls `_submitCode()` (if all fields valid)
5. **Tap "Scan QR Code"** → Shows snackbar "QR scanning coming soon!"

### Submit Function Flow

**Function**: `_submitCode()`

```dart
Future<void> _submitCode() async {
  final code = _getOtpCode();
  final childId = _childIdController.text.trim();
  
  // Validation
  if (childId.isEmpty) {
    setState(() {
      _errorMessage = 'Please enter your Child ID';
    });
    return;
  }
  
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

  try {
    // Call pairing API via AuthService
    final authService = context.read<AuthService>();
    await authService.authenticate(childId: childId, code: code);
    
    if (!mounted) return;
    
    // Check if onboarding is complete
    final hasCompletedOnboarding = await _onboardingService.isOnboardingComplete();
    
    // Navigate to appropriate screen
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => hasCompletedOnboarding
            ? const HomePage()
            : const OnboardingPage(),
      ),
    );
  } on ApiError catch (error) {
    // API error with user-friendly message
    if (mounted) {
      setState(() {
        _errorMessage = error.userFriendlyMessage;
        _isLoading = false;
      });
    }
  } catch (error) {
    // Unexpected error
    if (mounted) {
      setState(() {
        _errorMessage = 'An unexpected error occurred. Please try again.';
        _isLoading = false;
      });
    }
  }
}
```

### What Happens After Success

1. `AuthService.authenticate()` completes successfully
2. Tokens and child profile stored (see section 4)
3. `AuthService` state updated → `isAuthenticated = true`
4. App checks if onboarding was completed via `OnboardingService`
5. Navigation:
   - If onboarding completed → Navigate to `HomePage`
   - If onboarding NOT completed → Navigate to `OnboardingPage`
6. Navigation uses `pushReplacement` → User cannot go back to pairing screen

### What Happens After Each Error Case

#### **Wrong Code** (API returns `PAIRING_CODE_INVALID` / 400)
- Red error banner shown: "Invalid code. Please check the code and try again."
- Loading state cleared
- Code inputs remain filled
- User can edit code and retry
- Screen stays mounted

#### **Expired Code** (API returns `PAIRING_CODE_EXPIRED` / 410)
- Red error banner shown: "This code has expired. Please ask your parent for a new code."
- Loading state cleared
- User must get new code from parent app
- Screen stays mounted

#### **Network Error** (No internet / timeout)
- Red error banner shown: "Network error. Please check your internet connection."
- Loading state cleared
- User can retry when connection restored
- Screen stays mounted

#### **No Pairing Session** (API returns `PAIRING_SESSION_NOT_FOUND` / 404)
- Red error banner shown: "No active pairing session found. Please ask your parent to start pairing again."
- Parent must initiate pairing flow first
- Screen stays mounted

#### **Missing Child ID** (Client-side validation)
- Red error banner shown: "Please enter your Child ID"
- No API call made
- User must fill Child ID field

#### **Incomplete Code** (Client-side validation)
- Red error banner shown: "Please enter all 6 digits"
- No API call made
- User must fill all 6 digits

---

## 6. Known Issues — Explicit Checks

### ❌ Issue 1: Pairing Endpoint Body Format

**Question**: Is the pairing endpoint called as `POST /pairing/complete` with ONLY `{ "code": "XXXXXX" }` in the body?

**Answer**: **NO** ❌

**Explanation**: The current implementation sends **both** `childId` and `code` in the request body:

```json
{
  "childId": "child_abc123",
  "code": "123456"
}
```

**Location**: `lib/core/services/pairing_service.dart:18-22`

**Impact**: If the backend expects only `{ "code": "XXXXXX" }`, this will fail. The app currently requires the parent app to provide a Child ID separately, which may not align with the intended "code-only" pairing flow.

---

### ✅ Issue 2: Token & Profile Storage

**Question**: After successful pairing, are ALL FOUR of these fields stored: `accessToken`, `refreshToken`, `deviceId`, `childProfile`?

**Answer**: **PARTIALLY** ⚠️

**Stored**:
- ✅ `accessToken` → Secure storage (`device_access_token`)
- ✅ `refreshToken` → Secure storage (`device_refresh_token`)
- ✅ `childProfile` → SharedPreferences (`child_profile`)

**NOT Stored**:
- ❌ `deviceId` → Parsed from response but never persisted

**Location**: `lib/core/services/auth_service.dart:55-59`

**Impact**: The `deviceId` is returned from the API but discarded. If the backend requires `deviceId` for future API calls or device management, it will not be available. The device is currently identified solely by its access/refresh tokens.

---

### ✅ Issue 3: Authorization Header

**Question**: Is `accessToken` attached as `Authorization: Bearer <token>` on all post-pairing API calls?

**Answer**: **YES** ✅

**Explanation**: The `AuthInterceptor` automatically adds the `Authorization` header to **all** requests except the pairing endpoint:

```dart
// File: lib/core/api/api_interceptor.dart
@override
void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
  // Skip adding token for pairing endpoint
  if (options.path == ApiEndpoints.completePairing) {
    return handler.next(options);
  }
  
  // Add access token for authenticated endpoints
  final accessToken = await _storageService.getAccessToken();
  if (accessToken != null) {
    options.headers['Authorization'] = 'Bearer $accessToken';
  }
  
  handler.next(options);
}
```

**Format**: `Authorization: Bearer <accessToken>`

---

### ✅ Issue 4: Token Refresh Flow

**Question**: Is there a token refresh flow implemented? If yes, describe it briefly.

**Answer**: **YES** ✅

**Implementation Summary**:

1. **JWT Expiration Check**: `AuthService._shouldRefreshToken()` decodes the JWT (without verification) and checks if it expires in < 5 minutes.

2. **Proactive Refresh**: The method `AuthService.ensureValidToken()` can be called before API requests to refresh if needed.

3. **Refresh API Call**: `PairingService.refreshTokens()` makes a POST to `/device/refresh` with the refresh token in the `Authorization` header.

4. **Token Rotation**: On successful refresh, **new** `accessToken` and `refreshToken` are stored, replacing the old ones.

5. **Logout on Failure**: If refresh fails (e.g., refresh token expired), the user is logged out automatically.

**Code Reference** (`lib/core/services/auth_service.dart:100-112`):
```dart
Future<void> refreshAccessToken() async {
  final refreshToken = await _storageService.getRefreshToken();
  if (refreshToken == null) {
    await logout();
    return;
  }
  
  try {
    final tokens = await _pairingService.refreshTokens(refreshToken);
    
    // Store new tokens (old refresh token is now invalid)
    await _storageService.saveAccessToken(tokens['accessToken']!);
    await _storageService.saveRefreshToken(tokens['refreshToken']!);
    
    notifyListeners();
  } catch (e) {
    // Refresh failed - logout
    await logout();
    rethrow;
  }
}
```

**Note**: `ensureValidToken()` is defined but **not currently called** anywhere in the codebase. It should be called before making authenticated API requests.

---

### ✅ Issue 5: Pairing Screen Guard

**Question**: Is there a guard that prevents showing the pairing screen if the device is already linked?

**Answer**: **YES** ✅

**Explanation**: The app checks for stored tokens and child profile on startup. If both exist, `AuthService.isAuthenticated` is set to `true`, and the app routes directly to `HomePage`, bypassing `ChildPairingScreen`.

**Location**: `lib/app.dart:46-50`

```dart
return authService.isAuthenticated
    ? const HomePage()
    : const ChildPairingScreen();
```

**Startup Check** (`lib/core/services/auth_service.dart:19-33`):
```dart
Future<void> initialize() async {
  _isLoading = true;
  notifyListeners();
  
  try {
    final accessToken = await _storageService.getAccessToken();
    final childProfile = await _storageService.getChildProfile();
    
    if (accessToken != null && childProfile != null) {
      _isAuthenticated = true;
      _childProfile = childProfile;
    } else {
      _isAuthenticated = false;
      _childProfile = null;
    }
  } catch (e) {
    debugPrint('Error initializing auth: $e');
    _isAuthenticated = false;
    _childProfile = null;
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}
```

---

### ⚠️ Issue 6: Error Code Handling

**Question**: Are error codes `PAIRING_CODE_INVALID` (400) and `PAIRING_CODE_EXPIRED` (410) handled with distinct user-facing messages?

**Answer**: **YES, but HTTP status codes are not checked** ⚠️

**Explanation**:

The app **does** have distinct messages for both error codes:

```dart
// File: lib/core/models/api_error.dart:31-34
case 'PAIRING_CODE_EXPIRED':
  return 'This code has expired. Please ask your parent for a new code.';
case 'PAIRING_CODE_INVALID':
  return 'Invalid code. Please check the code and try again.';
```

**However**, the implementation relies entirely on the `code` field from the API response, not the HTTP status code. The HTTP status is stored in `statusCode` but **never used** for error handling.

**Potential Issue**: If the backend sends the same `code` for both errors, or omits the `code` field, the user will see a generic error message instead of the specific one.

**Recommendation**: Add fallback logic based on HTTP status codes (400, 410) if `code` is missing.

---

### ❌ Issue 7: Hardcoded URLs

**Question**: Are there any hardcoded IP addresses or base URLs? List them all.

**Answer**: **YES** ❌

**Hardcoded Base URL**:
```dart
// File: lib/core/constants/app_constants.dart:3-8
static const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:3000', // Android emulator accessing localhost
  // Use 'http://localhost:3000' for iOS simulator
  // Use 'http://192.168.x.x:3000' for physical devices (replace with your IP)
);
```

**Default Value**: `http://10.0.2.2:3000`

**Environment Variable Support**: The app supports `API_BASE_URL` environment variable via `--dart-define`, but defaults to the hardcoded value.

**Impact**:
- Works for Android emulator out of the box
- Requires recompilation or environment variable for iOS simulator (`http://localhost:3000`)
- Requires user to manually set IP for physical devices (`http://192.168.x.x:3000`)
- Production builds must override with `--dart-define=API_BASE_URL=https://api.production.com`

**Other Hardcoded Values**:
- `/pairing/complete` - Endpoint path (not configurable)
- `/device/refresh` - Endpoint path (not configurable)

---

## 7. Raw Code Snippets

### 7.1. Pairing Endpoint Call Function

**File**: `lib/core/services/pairing_service.dart`

```dart
import 'package:dio/dio.dart';
import '../api/dio_client.dart';
import '../api/api_endpoints.dart';
import '../models/pairing_response.dart';
import '../models/api_error.dart';

class PairingService {
  final Dio _dio = DioClient.instance;
  
  /// Complete device pairing with childId + 6-digit code
  /// Returns PairingResponse on success, throws ApiError on failure
  Future<PairingResponse> completePairing({
    required String childId,
    required String code,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.completePairing,
        data: {
          'childId': childId,
          'code': code,
        },
      );
      
      if (response.statusCode == 200) {
        return PairingResponse.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw ApiError.fromJson(response.data as Map<String, dynamic>);
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw ApiError.fromJson(e.response!.data as Map<String, dynamic>);
      } else {
        throw ApiError(
          statusCode: 0,
          message: 'Network error. Please check your internet connection.',
          code: 'NETWORK_ERROR',
        );
      }
    }
  }
  
  /// Refresh device tokens
  Future<Map<String, String>> refreshTokens(String refreshToken) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.refreshToken,
        options: Options(
          headers: {
            'Authorization': 'Bearer $refreshToken',
          },
        ),
      );
      
      if (response.statusCode == 200) {
        return {
          'accessToken': response.data['accessToken'] as String,
          'refreshToken': response.data['refreshToken'] as String,
        };
      } else {
        throw ApiError.fromJson(response.data as Map<String, dynamic>);
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw ApiError.fromJson(e.response!.data as Map<String, dynamic>);
      } else {
        throw ApiError(
          statusCode: 0,
          message: 'Network error. Please check your internet connection.',
          code: 'NETWORK_ERROR',
        );
      }
    }
  }
}
```

---

### 7.2. Pairing Screen Component (Full Source)

**File**: `lib/features/pairing/child_pairing_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/onboarding_service.dart';
import '../../core/models/api_error.dart';
import '../onboarding/onboarding_page.dart';
import '../home/home_screen.dart';

/// Child App Pairing Screen
/// First screen shown when launching SmartScreens Kids
/// Allows child to connect their device to parent's account
class ChildPairingScreen extends StatefulWidget {
  const ChildPairingScreen({super.key});

  @override
  State<ChildPairingScreen> createState() => _ChildPairingScreenState();
}

class _ChildPairingScreenState extends State<ChildPairingScreen> with SingleTickerProviderStateMixin {
  // Color Palette
  static const Color primaryViolet = Color(0xFF7A5AF8);
  static const Color lightVioletTint = Color(0xFFEFEBFD);
  static const Color pageBackground = Color(0xFFFFFFFF);
  static const Color surfaceBackground = Color(0xFFF6F5FA);
  static const Color borderColor = Color(0xFFECEAF5);
  static const Color darkText = Color(0xFF2D1B69);
  static const Color mutedText = Color(0xFF9893B4);
  static const Color successGreen = Color(0xFF388E3C);
  static const Color errorRed = Color(0xFFD32F2F);
  static const Color errorTint = Color(0xFFFFEBEE);

  // OTP Input State
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  final TextEditingController _childIdController = TextEditingController();
  final OnboardingService _onboardingService = OnboardingService();
  
  String? _errorMessage;
  bool _isLoading = false;

  // Entry Animation
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    
    // Initialize entry animation
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOut));
    
    // Start animation
    _animationController.forward();
    
    // Auto-focus first OTP box
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _childIdController.dispose();
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _onOtpChanged(int index, String value) {
    // Clear error when user starts typing
    if (_errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }

    if (value.isNotEmpty) {
      // Move to next box
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        // All boxes filled, auto-submit
        _focusNodes[index].unfocus();
        _submitCode();
      }
    }
  }

  String _getOtpCode() {
    return _controllers.map((controller) => controller.text).join();
  }

  Future<void> _submitCode() async {
    final code = _getOtpCode();
    final childId = _childIdController.text.trim();
    
    if (childId.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter your Child ID';
      });
      return;
    }
    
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

    try {
      // Call real API
      final authService = context.read<AuthService>();
      await authService.authenticate(childId: childId, code: code);
      
      if (!mounted) return;
      
      // Check if onboarding is complete
      final hasCompletedOnboarding = await _onboardingService.isOnboardingComplete();
      
      // Navigate to appropriate screen
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => hasCompletedOnboarding
              ? const HomePage()
              : const OnboardingPage(),
        ),
      );
    } on ApiError catch (error) {
      // API error with user-friendly message
      if (mounted) {
        setState(() {
          _errorMessage = error.userFriendlyMessage;
          _isLoading = false;
        });
      }
    } catch (error) {
      // Unexpected error
      if (mounted) {
        setState(() {
          _errorMessage = 'An unexpected error occurred. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  void _showQrComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('QR scanning coming soon!'),
        backgroundColor: mutedText,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    _buildHeroBanner(),
                    const SizedBox(height: 28),
                    _buildStepTracker(),
                    const SizedBox(height: 24),
                    
                    // "Or" Divider
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 0),
                      child: Row(
                        children: [
                          const Expanded(child: Divider(color: borderColor)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'or',
                              style: TextStyle(
                                fontSize: 13,
                                color: mutedText,
                              ),
                            ),
                          ),
                          const Expanded(child: Divider(color: borderColor)),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // QR Code Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _showQrComingSoon,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: primaryViolet,
                          side: const BorderSide(color: primaryViolet, width: 2),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          minimumSize: const Size(double.infinity, 52),
                        ),
                        icon: const Icon(Icons.qr_code_scanner, size: 22),
                        label: const Text(
                          'Scan QR Code from parent app',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Primary Action Button
                    _buildPrimaryButton(),
                    
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [lightVioletTint, Color(0xFFF5F3FE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SmartScreens',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: primaryViolet,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: primaryViolet,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Kids',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: pageBackground,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Welcome to\nSmartScreens Kids',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Connect with your parent\'s app to get started.',
                      style: TextStyle(
                        fontSize: 13,
                        color: mutedText,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: pageBackground.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.phone_android,
                  size: 30,
                  color: primaryViolet,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 3,
                decoration: BoxDecoration(
                  color: primaryViolet,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 6,
                height: 3,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 6,
                height: 3,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepTracker() {
    return Column(
      children: [
        _buildStep(
          stepNumber: 1,
          title: 'SmartScreens Kids is ready',
          subtitle: 'You\'ve already installed this app — great!',
          isCompleted: true,
          hasConnector: true,
        ),
        _buildStep(
          stepNumber: 2,
          title: 'Get the code from the parent app',
          subtitle: null,
          isCompleted: false,
          hasConnector: true,
          content: _buildInfoCard(),
        ),
        _buildStep(
          stepNumber: 3,
          title: 'Enter the pairing code',
          subtitle: null,
          isCompleted: false,
          hasConnector: false,
          content: _buildPairingInput(),
        ),
      ],
    );
  }

  Widget _buildStep({
    required int stepNumber,
    required String title,
    String? subtitle,
    required bool isCompleted,
    required bool hasConnector,
    Widget? content,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step number and connector
          Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isCompleted ? successGreen : lightVioletTint,
                  shape: BoxShape.circle,
                  border: isCompleted ? null : Border.all(color: primaryViolet, width: 2),
                ),
                child: Center(
                  child: isCompleted
                      ? const Icon(Icons.check, color: pageBackground, size: 18)
                      : Text(
                          '$stepNumber',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: primaryViolet,
                          ),
                        ),
                ),
              ),
              if (hasConnector)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    color: isCompleted ? lightVioletTint : borderColor,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          // Step content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: hasConnector ? 20 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: darkText,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: mutedText,
                      ),
                    ),
                  ],
                  if (content != null) ...[
                    const SizedBox(height: 12),
                    content,
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: surfaceBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: lightVioletTint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.info_outline,
              color: primaryViolet,
              size: 16,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Ask your parent to open SmartScreens and go to your profile to find the 6-digit pairing code.',
              style: TextStyle(
                fontSize: 13,
                color: darkText,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPairingInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Child ID Input
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: surfaceBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1.5),
          ),
          child: TextField(
            controller: _childIdController,
            style: const TextStyle(
              fontSize: 14,
              color: darkText,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              hintText: 'Enter Child ID from parent app',
              hintStyle: TextStyle(
                color: mutedText,
                fontSize: 13,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              prefixIcon: Icon(
                Icons.person_outline,
                color: primaryViolet,
                size: 20,
              ),
            ),
            onChanged: (value) {
              if (_errorMessage != null) {
                setState(() {
                  _errorMessage = null;
                });
              }
            },
          ),
        ),
        
        // Label for pairing code
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '6-Digit Pairing Code',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
        ),
        
        // OTP Input Boxes
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int i = 0; i < 6; i++) ...[
              _buildOtpBox(i),
              if (i < 5) const SizedBox(width: 6),
            ]
          ],
        ),
        
        // Error Banner
        if (_errorMessage != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: errorTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: errorRed),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: errorRed, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: errorRed,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOtpBox(int index) {
    return Container(
      width: 42,
      height: 52,
      decoration: BoxDecoration(
        color: _controllers[index].text.isEmpty ? pageBackground : lightVioletTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _focusNodes[index].hasFocus
              ? primaryViolet
              : (_errorMessage != null ? errorRed : borderColor),
          width: _focusNodes[index].hasFocus ? 2 : 1.5,
        ),
        boxShadow: _focusNodes[index].hasFocus
            ? [
                BoxShadow(
                  color: primaryViolet.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : [],
      ),
      child: TextField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: darkText,
        ),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(
          border: InputBorder.none,
          counterText: '',
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (value) => _onOtpChanged(index, value),
      ),
    );
  }

  Widget _buildPrimaryButton() {
    final allFilled = _controllers.every((controller) => controller.text.isNotEmpty);
    
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading || !allFilled ? null : _submitCode,
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryViolet,
          foregroundColor: pageBackground,
          disabledBackgroundColor: borderColor,
          disabledForegroundColor: mutedText,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(pageBackground),
                ),
              )
            : const Text(
                'Connect to Parent',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
```

---

### 7.3. Startup/Routing Logic (Pairing vs Main App)

**File**: `lib/app.dart`

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/services/auth_service.dart';
import 'features/pairing/child_pairing_screen.dart';
import 'features/home/home_screen.dart';

/// Main application widget
/// Educational app with professional theming and onboarding flow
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
      home: Consumer<AuthService>(
        builder: (context, authService, child) {
          // Show loading screen while checking auth state
          if (authService.isLoading) {
            return Scaffold(
              body: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.gradientStart,
                      AppTheme.gradientEnd,
                    ],
                  ),
                ),
                child: const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                  ),
                ),
              ),
            );
          }
          
          // Show pairing screen if not authenticated
          // Show home screen if authenticated
          return authService.isAuthenticated
              ? const HomePage()
              : const ChildPairingScreen();
        },
      ),
    );
  }
}
```

**Auth Initialization** (called from `main.dart`):

**File**: `lib/core/services/auth_service.dart`

```dart
/// Initialize auth state on app startup
Future<void> initialize() async {
  _isLoading = true;
  notifyListeners();
  
  try {
    final accessToken = await _storageService.getAccessToken();
    final childProfile = await _storageService.getChildProfile();
    
    if (accessToken != null && childProfile != null) {
      _isAuthenticated = true;
      _childProfile = childProfile;
    } else {
      _isAuthenticated = false;
      _childProfile = null;
    }
  } catch (e) {
    debugPrint('Error initializing auth: $e');
    _isAuthenticated = false;
    _childProfile = null;
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}
```

---

### 7.4. Token Storage/Retrieval Functions

**File**: `lib/core/services/storage_service.dart`

```dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/child_profile.dart';
import '../constants/app_constants.dart';

class StorageService {
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  
  // ── Secure Storage (Tokens) ─────────────────────────────────────────────
  
  Future<void> saveAccessToken(String token) async {
    await _secureStorage.write(
      key: AppConstants.accessTokenKey,
      value: token,
    );
  }
  
  Future<String?> getAccessToken() async {
    return await _secureStorage.read(key: AppConstants.accessTokenKey);
  }
  
  Future<void> saveRefreshToken(String token) async {
    await _secureStorage.write(
      key: AppConstants.refreshTokenKey,
      value: token,
    );
  }
  
  Future<String?> getRefreshToken() async {
    return await _secureStorage.read(key: AppConstants.refreshTokenKey);
  }
  
  Future<void> deleteTokens() async {
    await _secureStorage.delete(key: AppConstants.accessTokenKey);
    await _secureStorage.delete(key: AppConstants.refreshTokenKey);
  }
  
  // ── Shared Preferences (Child Profile & Settings) ───────────────────────
  
  Future<void> saveChildProfile(ChildProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(profile.toJson());
    await prefs.setString(AppConstants.childProfileKey, json);
  }
  
  Future<ChildProfile?> getChildProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(AppConstants.childProfileKey);
    if (json == null) return null;
    
    try {
      final Map<String, dynamic> map = jsonDecode(json);
      return ChildProfile.fromJson(map);
    } catch (e) {
      return null;
    }
  }
  
  Future<void> deleteChildProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.childProfileKey);
  }
  
  // ── Clear All Data ────────────────────────────────────────────────────────
  
  Future<void> clearAll() async {
    await _secureStorage.deleteAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
```

---

## Summary of Findings

### ✅ What Works Well
1. Clean architecture with separation of concerns (services, models, UI)
2. Secure token storage using `flutter_secure_storage`
3. Token refresh flow implemented (though not actively used)
4. User-friendly error messages for common pairing failures
5. Guard prevents showing pairing screen when already authenticated
6. Authorization header automatically added to authenticated requests

### ⚠️ Issues Requiring Attention
1. **Pairing API body includes `childId`** - May not match backend expectation of code-only pairing
2. **`deviceId` not stored** - Returned from API but discarded after pairing
3. **Hardcoded base URL** - Requires recompilation for different environments
4. **Token refresh not called proactively** - `ensureValidToken()` exists but unused
5. **Error handling relies on `code` field** - No fallback to HTTP status codes

### 🔴 Critical Issues
None. The app has a solid foundation but needs alignment with backend specifications.

---

**END OF AUDIT REPORT**
