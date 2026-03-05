# Unity Transparent Background Setup

To make your Unity character render with a transparent background (no black box), you need to configure your Unity project's camera.

## Quick Setup (Recommended)

### 1. Add the Script to Unity

1. Copy the file `TransparentCameraController.cs` from this project root
2. In Unity, paste it into your `Assets/Scripts/` folder (create the folder if needed)
3. Select the **Main Camera** in the Hierarchy
4. Click **Add Component** and add the `TransparentCameraController` script
5. The camera will automatically use transparent background!

### 2. Rebuild for Android

In Unity:
1. **File → Build Settings → Android**
2. Make sure **Export Project** is checked
3. Click **Export** and replace your `android/unityLibrary` folder

### 3. Rebuild Flutter App

```bash
flutter clean
flutter run
```

---

## Manual Setup (If you prefer not using the script)

### Configure the Main Camera Manually

1. Select the **Main Camera** in the Hierarchy
2. In the Inspector, find the **Camera** component
3. Change these settings:
   - **Clear Flags**: Set to `Solid Color`
   - **Background**: Click the color picker and set:
     - R: 0
     - G: 0  
     - B: 0
     - **A: 0** (This is the important part - Alpha = 0 for transparency)

### Then rebuild as described above

---

## What the Flutter App Now Does

The Flutter app has been updated to:
- ✅ Position character at **bottom of screen** (feet align with floor)
- ✅ Make character **60% of screen height** (full body visible)
- ✅ Enable **Android view transparency** (removes black background)
- ✅ Send transparency command to Unity camera (if script is attached)

## Expected Result

After Unity export + Flutter rebuild:
- ✅ Character renders with **transparent background**
- ✅ Character positioned at **bottom**, feet on the floor
- ✅ **Full body visible** (head to toe)
- ✅ **Background scene shows through** perfectly
- ✅ No black rectangle!

## Troubleshooting

**Still seeing black background?**
1. Verify `TransparentCameraController.cs` is attached to Main Camera in Unity
2. Check Unity console for "✅ Camera background set to transparent" message
3. Make sure you rebuilt the Unity export (android/unityLibrary)
4. Run `flutter clean` then `flutter run`

**Character not aligned with floor?**
- You can adjust the character height in [home_screen.dart](lib/features/home/home_screen.dart#L130)
- Change `final characterHeight = size.height * 0.6;` to a different value (0.5 to 0.7)

**Character too small/large?**
- Adjust the scale in Unity or the height multiplier (0.6) in the Flutter code
