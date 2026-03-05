# Character Display Debug Report
**Date:** February 7, 2026  
**Project:** Smart Childhood (Flutter + Unity Integration)  
**Issue:** Character not displaying properly with transparent background

---

## 📋 EXECUTIVE SUMMARY

This Flutter application integrates a Unity-rendered 3D character that should appear with a transparent background over a purple gradient. The character is supposed to be positioned at the bottom 60% of the screen. The setup includes Unity-side transparency configuration and Flutter-side platform view integration, but the character is not displaying as expected.

---

## 🎯 EXPECTED BEHAVIOR

- **Character Rendering:** Unity 3D character should render in the bottom 60% of the screen
- **Background:** Character should have a **transparent background** (not black/solid color)
- **Positioning:** Character's feet should align with the bottom of the screen
- **Size:** Character should be approximately 60% of screen height (full body visible)
- **Backdrop:** Flutter's purple gradient background should show through behind the character
- **Animation:** Character should wave when the home page loads

---

## ⚙️ UNITY CONFIGURATION

### Unity Script: TransparentCameraController.cs

**Location:** `TransparentCameraController.cs` (root directory)  
**Purpose:** Sets the Unity camera to render with a transparent background

**Key Configuration:**
```csharp
public void SetTransparentBackground()
{
    if (mainCamera != null)
    {
        // Use Skybox mode with null skybox = renders nothing in background
        mainCamera.clearFlags = CameraClearFlags.Skybox;
        RenderSettings.skybox = null; // No skybox = transparent
        
        // Ensure camera renders with alpha
        mainCamera.backgroundColor = new Color(0, 0, 0, 0);
        
        Debug.Log("✅ Camera set to Skybox mode with null skybox (transparent)");
    }
}
```

**How it Works:**
1. Script should be attached to the **Main Camera** in Unity
2. On `Start()`, it automatically calls `SetTransparentBackground()`
3. Can also receive commands from Flutter via `UnitySendMessage()`
4. Sets camera to Skybox mode with `null` skybox (renders nothing = transparent)
5. Sets background color alpha to 0

**Required Unity Setup Steps:**
1. ✅ Place `TransparentCameraController.cs` in Unity `Assets/Scripts/` folder
2. ✅ Attach the script to **Main Camera** game object
3. ✅ Export Unity project to Android (File → Build Settings → Export)
4. ✅ Replace `android/unityLibrary` folder with exported Unity project

**Unity Build Settings:**
- Platform: **Android**
- Export Project: **✓ Checked**
- Target output: `android/unityLibrary`

---

## 📱 FLUTTER CONFIGURATION

### Home Screen: lib/features/home/home_screen.dart

**Component Structure:**
```
Scaffold (transparent background)
└── Container (purple gradient background)
    └── SafeArea
        └── Stack
            ├── Top Navigation Bar (60px high, transparent)
            └── Unity Character View (bottom 60% of screen)
                └── UnityPlayerWidget (when Unity is ready)
```

**Key Implementation Details:**

#### 1. Transparent Scaffolding
```dart
Scaffold(
  backgroundColor: Colors.transparent, // Transparent scaffold
  body: Container(
    decoration: AppTheme.gradientBackground, // Purple gradient
    ...
  )
)
```

#### 2. Unity Character Positioning
```dart
Positioned(
  bottom: 0,
  left: 0,
  right: 0,
  height: MediaQuery.of(context).size.height * 0.6, // 60% of screen
  child: Container(
    color: Colors.transparent, // CRITICAL: Transparent container
    child: const UnityPlayerWidget(),
  ),
)
```

#### 3. Unity Ready Check
The app waits for Unity to initialize before displaying:
```dart
Future<void> _checkUnityReady() async {
  await Future.delayed(const Duration(milliseconds: 500));
  final ready = await platform.invokeMethod<bool>('isReady');
  
  if (ready == true) {
    setState(() => _isUnityReady = true);
    _setTransparentBackground(); // Send transparency command to Unity
    _triggerWaveAnimation(); // Trigger character wave
  }
}
```

#### 4. Method Channel Communication
**Channel Name:** `com.DefaultCompany.project/unity`

**Commands Sent to Unity:**
```dart
// 1. Transparency Command
platform.invokeMethod('postMessage', {
  'gameObject': 'Main Camera',
  'methodName': 'SetTransparentBackground',
  'message': '',
});

// 2. Wave Animation
platform.invokeMethod('postMessage', {
  'gameObject': 'CharacterRoot',
  'methodName': 'Wave',
  'message': '',
});
```

### Unity Widget: lib/core/unity/unity_widget.dart

**Simple AndroidView wrapper:**
```dart
class UnityPlayerWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const AndroidView(
      viewType: 'unity-view', // Matches VIEW_TYPE in MainActivity
      creationParams: <String, dynamic>{},
      creationParamsCodec: StandardMessageCodec(),
    );
  }
}
```

---

## 🤖 ANDROID NATIVE INTEGRATION

### MainActivity.kt

**Package:** `com.DefaultCompany.project`  
**Location:** `android/app/src/main/kotlin/com/DefaultCompany/project/MainActivity.kt`

**Key Setup:**
```kotlin
companion object {
    private const val CHANNEL = "com.DefaultCompany.project/unity"
    private const val VIEW_TYPE = "unity-view"
}
```

**Lifecycle:**
1. `onCreate()`: Pre-initializes Unity using `UnityPlayerSingleton.getOrCreate(this)`
2. `configureFlutterEngine()`: Registers Unity PlatformView factory and MethodChannel
3. Handles method calls: `postMessage`, `pause`, `resume`, `isReady`

**MethodChannel Handler:**
```kotlin
"postMessage" -> {
    val gameObject = call.argument<String>("gameObject") ?: ""
    val methodName = call.argument<String>("methodName") ?: ""
    val message = call.argument<String>("message") ?: ""
    UnityPlayerSingleton.postMessage(gameObject, methodName, message)
    result.success(null)
}
```

### UnityPlayerSingleton.kt

**Purpose:** Manages a single UnityPlayer instance (Unity only allows ONE player per process)

**Key Features:**
- Singleton pattern ensures only one Unity instance
- Implements `IUnityPlayerLifecycleEvents`
- Provides `isReady()` check for Flutter
- Forwards messages to Unity via `UnityPlayer.UnitySendMessage()`

**Message Forwarding:**
```kotlin
fun postMessage(gameObject: String, methodName: String, message: String) {
    if (isInitialized) {
        Log.d(TAG, "📤 Sending message: $gameObject.$methodName('$message')")
        UnityPlayer.UnitySendMessage(gameObject, methodName, message)
    }
}
```

### UnityPlatformView.kt

**Purpose:** Wraps UnityPlayer as a Flutter PlatformView

**CRITICAL Transparency Configuration:**
```kotlin
// Get the first child (SurfaceView) of UnityPlayer
val surfaceView = player.getChildAt(0)
if (surfaceView is android.view.SurfaceView) {
    surfaceView.setZOrderOnTop(true) // Render on top
    surfaceView.setZOrderMediaOverlay(true) // Allow transparency
    surfaceView.holder.setFormat(android.graphics.PixelFormat.TRANSPARENT)
    Log.d(TAG, "🎨 SurfaceView transparency configured")
}
```

**This code:**
1. Extracts Unity's SurfaceView (the rendering surface)
2. Sets Z-order to render on top
3. Enables media overlay mode for transparency
4. **Sets pixel format to TRANSPARENT** ← This is critical!

---

## 🔍 WHAT SHOULD BE HAPPENING

### Communication Flow

```
Flutter (home_screen.dart)
    ↓
[MethodChannel: com.DefaultCompany.project/unity]
    ↓
MainActivity.kt (handles 'postMessage')
    ↓
UnityPlayerSingleton.kt (forwards message)
    ↓
Unity C# (TransparentCameraController.SetTransparentBackground())
    ↓
Unity Camera renders with transparent background
    ↓
UnityPlatformView.kt (SurfaceView with TRANSPARENT pixel format)
    ↓
Flutter sees Unity character with no background
    ↓
Purple gradient shows through
```

### Initialization Sequence

1. **App Start:** `MainActivity.onCreate()` pre-initializes Unity
2. **Flutter Navigates to Home:** HomeScreen widget builds
3. **Unity Ready Check:** Flutter calls `platform.invokeMethod('isReady')`
4. **Wait Loop:** Retries every 500ms until Unity is ready
5. **Unity Ready:** `_isUnityReady = true` triggers UI update
6. **Display Unity Widget:** `UnityPlayerWidget()` shown in positioned container
7. **Send Transparency Command:** Flutter sends `SetTransparentBackground` to Unity camera
8. **Send Wave Command:** Flutter sends `Wave` to CharacterRoot

---

## ❓ POTENTIAL PROBLEMS & DEBUGGING CHECKLIST

### Unity Side Issues

#### ❌ TransparentCameraController Not Attached
**Problem:** Script not attached to Main Camera in Unity  
**Symptom:** Camera still has blue/black background  
**Check:** In Unity, select Main Camera → Inspector → verify script is attached  
**Debug:** Check Unity console for "✅ Camera background set to transparent" message

#### ❌ Unity Export Not Up-to-Date
**Problem:** Exported `android/unityLibrary` doesn't have latest changes  
**Symptom:** Old camera settings being used  
**Fix:** Re-export Unity project and replace `android/unityLibrary`

#### ❌ GameObject Name Mismatch
**Problem:** Camera is not named "Main Camera"  
**Symptom:** `UnitySendMessage` can't find the target GameObject  
**Flutter sends to:** `"Main Camera"`  
**Check:** Unity hierarchy shows exact GameObject name

#### ❌ Character GameObject Missing
**Problem:** No GameObject named "CharacterRoot"  
**Symptom:** Wave animation command fails  
**Flutter sends to:** `"CharacterRoot"`  
**Check:** Unity hierarchy has this GameObject with Wave() method

### Android Platform View Issues

#### ❌ SurfaceView Transparency Not Applied
**Problem:** Try-catch block silently fails when setting transparency  
**Symptom:** Black background despite Unity camera being transparent  
**Check:** Android Logcat for `"🎨 SurfaceView transparency configured"` or `"⚠️ Could not set transparency"`

**Current code has try-catch:**
```kotlin
try {
    val surfaceView = player.getChildAt(0)
    if (surfaceView is android.view.SurfaceView) {
        surfaceView.setZOrderOnTop(true)
        surfaceView.setZOrderMediaOverlay(true)
        surfaceView.holder.setFormat(android.graphics.PixelFormat.TRANSPARENT)
    }
} catch (e: Exception) {
    Log.w(TAG, "⚠️ Could not set transparency: ${e.message}")
}
```

**If this fails:** The SurfaceView won't have transparent format, resulting in black background

#### ❌ Z-Order Issues
**Problem:** Z-order settings preventing proper transparency  
**Try:** Remove `setZOrderOnTop(true)` or adjust the combination of Z-order flags

### Flutter Side Issues

#### ❌ Unity Widget Container Not Transparent
**Problem:** Container wrapping UnityPlayerWidget has solid background  
**Current code:** `Container(color: Colors.transparent)` ✅ Looks correct  
**Verify:** No other containers have opaque colors

#### ❌ Method Channel Name Mismatch
**Problem:** Flutter and Android using different channel names  
**Flutter:** `com.DefaultCompany.project/unity` ✅  
**Android:** `com.DefaultCompany.project/unity` ✅  
**Status:** Names match correctly

#### ❌ Unity Never Becomes Ready
**Problem:** `isReady()` returns false indefinitely  
**Symptom:** Loading spinner shows forever  
**Check:** Android Logcat for Unity initialization messages  
**Debug:** Add timeout to `_checkUnityReady()` after ~10 seconds

### Build & Compilation Issues

#### ❌ Flutter Build Cache
**Problem:** Old compiled code being used  
**Fix:** Run `flutter clean` then rebuild

#### ❌ Gradle Build Cache
**Problem:** Android cached builds  
**Fix:** `cd android && ./gradlew clean`

#### ❌ Unity Library Changes Not Picked Up
**Problem:** Changed Unity export but Flutter doesn't see it  
**Fix:** 
```bash
flutter clean
cd android
./gradlew clean
cd ..
flutter run
```

---

## 🔧 DEBUGGING COMMANDS

### Check Android Logs
```bash
# Filter for Unity-related logs
adb logcat | grep -i unity

# Filter for specific components
adb logcat | grep "UnityPlayerSingleton\|UnityPlatformView\|MainActivity"

# Filter for transparency logs
adb logcat | grep "transparent\|SurfaceView"
```

### Flutter Logs
```bash
flutter run --verbose
# Look for console.log messages from Dart code:
# - ✅ Unity is ready
# - 📷 Transparent camera command sent
# - ✅ Wave message sent to CharacterRoot
```

### Unity Console
When running in Unity Editor:
- Look for "✅ Camera background set to transparent"
- Check for any error messages from TransparentCameraController

---

## 📊 EXPECTED LOG SEQUENCE (Successful Case)

### Android Logcat:
```
UnityPlayerSingleton: Creating new UnityPlayer instance with lifecycle events
UnityPlayerSingleton: ✅ UnityPlayer created successfully
UnityPlatformView: 🎬 Initializing UnityPlatformView (id: 0)
UnityPlatformView: 🎨 SurfaceView transparency configured
UnityPlatformView: ✅ UnityPlayer attached and resumed (visibility: 0, alpha: 1.0)
UnityPlayerSingleton: 📤 Sending message: Main Camera.SetTransparentBackground('')
UnityPlayerSingleton: 📤 Sending message: CharacterRoot.Wave('')
```

### Flutter Console:
```
✅ Unity is ready, starting page animations
📷 Transparent camera command sent
✅ Wave message sent to CharacterRoot
```

### Unity Console:
```
✅ Camera set to Skybox mode with null skybox (transparent)
```

---

## 🎨 VISUAL ARCHITECTURE

```
┌─────────────────────────────────────────┐
│  Scaffold (transparent)                 │
│  ┌───────────────────────────────────┐  │
│  │ Container (Purple Gradient)       │  │
│  │ ┌─────────────────────────────┐   │  │
│  │ │ SafeArea                    │   │  │
│  │ │ ┌─────────────────────────┐ │   │  │
│  │ │ │ Stack                   │ │   │  │
│  │ │ │                         │ │   │  │
│  │ │ │ [Top Nav - 60px]        │ │   │  │
│  │ │ │ ┌────┬────┬────┐        │ │   │  │
│  │ │ │ │📖 │🎨 │⚽ │        │ │   │  │
│  │ │ │ └────┴────┴────┘        │ │   │  │
│  │ │ │                         │ │   │  │
│  │ │ │ GRADIENT SHOWS HERE     │ │   │  │
│  │ │ │                         │ │   │  │
│  │ │ │ ┌─────────────────────┐ │ │   │  │
│  │ │ │ │ Unity Character     │ │ │   │  │
│  │ │ │ │ (60% screen height) │ │ │   │  │
│  │ │ │ │                     │ │ │   │  │
│  │ │ │ │   👤 Character      │ │ │   │  │
│  │ │ │ │   with transparent  │ │ │   │  │
│  │ │ │ │   background        │ │ │   │  │
│  │ │ │ │                     │ │ │   │  │
│  │ │ │ └─────────────────────┘ │ │   │  │
│  │ │ │ ▲ Bottom = 0           │ │   │  │
│  │ │ └─────────────────────────┘ │   │  │
│  │ └─────────────────────────────┘   │  │
│  └───────────────────────────────────┘  │
└─────────────────────────────────────────┘
```

---

## 📝 QUICK DIAGNOSTIC QUESTIONS

To help diagnose the issue, answer these:

1. **What do you currently see?**
   - [ ] Black rectangle where character should be
   - [ ] Character with black background
   - [ ] Loading spinner forever
   - [ ] Nothing (blank area)
   - [ ] App crashes
   - [ ] Character visible but not transparent

2. **Unity Setup Status:**
   - [ ] TransparentCameraController.cs is in Unity project
   - [ ] Script is attached to Main Camera
   - [ ] Unity project exported to android/unityLibrary
   - [ ] Main Camera name is exactly "Main Camera"
   - [ ] CharacterRoot GameObject exists

3. **Build Status:**
   - [ ] Ran `flutter clean`
   - [ ] Ran Android gradle clean
   - [ ] Rebuilt Flutter app
   - [ ] Unity library export is recent (not outdated)

4. **Log Analysis:**
   - [ ] Can see "✅ UnityPlayer created successfully" in logcat
   - [ ] Can see "🎨 SurfaceView transparency configured" in logcat
   - [ ] Can see "✅ Unity is ready" in Flutter console
   - [ ] Can see transparency messages being sent
   - [ ] No error messages in logs

---

## 🚀 RECOMMENDED NEXT STEPS

1. **Run the app with logging:**
   ```bash
   flutter run --verbose
   # In another terminal:
   adb logcat | grep -E "Unity|Transparent|SurfaceView"
   ```

2. **Capture the log output** and check for:
   - UnityPlayer initialization success
   - SurfaceView transparency configuration
   - Message delivery to Unity
   - Any error messages

3. **Take screenshots** of:
   - What you currently see on the device
   - Unity hierarchy showing Main Camera with script attached
   - Unity Inspector showing TransparentCameraController component

4. **Check Unity build:**
   - Open Unity project
   - Verify Main Camera has TransparentCameraController attached
   - Run in Unity Editor and check console for transparency message
   - Re-export to Android if needed

5. **Verify Flutter code** hasn't changed:
   - `home_screen.dart` container colors are transparent
   - Method channel name matches Android side
   - GameObject names match Unity hierarchy

---

## 📞 INFORMATION NEEDED FOR DEBUGGING

Please provide:

1. **Log output** from `adb logcat` during app startup
2. **Flutter console output** when loading home screen
3. **Screenshot** of what you're seeing on device
4. **Unity screenshot** showing Main Camera inspector with script
5. **Confirmation:** Did you export Unity project to `android/unityLibrary`?
6. **Confirmation:** Did you run `flutter clean` and rebuild?

---

## 🎯 MOST LIKELY ISSUES (In Order)

Based on the code review, here are the most probable causes:

### 1. **UnityPlatformView SurfaceView Configuration Failing**
**Likelihood: HIGH**  
The try-catch block might be silently failing. The SurfaceView may not be the first child, or the transparency settings aren't being applied correctly.

**Test:** Add more diagnostic logging, remove try-catch temporarily to see actual error.

### 2. **Unity Camera Script Not Attached**
**Likelihood: HIGH**  
If TransparentCameraController isn't attached to Main Camera in Unity, the camera will use default settings (solid color background).

**Test:** Open Unity, select Main Camera, verify script is in Inspector.

### 3. **Unity Export Out of Date**
**Likelihood: MEDIUM**  
The `android/unityLibrary` folder might contain an old Unity export without the transparency script.

**Test:** Check timestamps, re-export Unity project.

### 4. **GameObject Name Mismatch**
**Likelihood: MEDIUM**  
Flutter sends messages to "Main Camera" and "CharacterRoot" - if these names don't match Unity GameObjects exactly, messages won't be received.

**Test:** Print all GameObject names in Unity, verify exact match (case-sensitive).

### 5. **Build Cache Issues**
**Likelihood: LOW-MEDIUM**  
Flutter or Android build might be using cached files.

**Test:** Run `flutter clean`, `gradle clean`, rebuild completely.

---

*End of Debug Report*
