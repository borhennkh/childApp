# Smart Childhood - Project Architecture Documentation

**Last Updated:** February 5, 2026  
**Flutter Version:** SDK ^3.9.2  
**Project Status:** Early Development - Onboarding Complete

---

## 1. Project Overview

### Purpose of the App
Smart Childhood is an educational mobile application designed to provide interactive learning experiences for young children through storytelling, art creation, and physical activities.

### Target Users
- **Primary Users:** Children (ages 4-8)
- **Secondary Users:** Parents/Guardians (monitoring progress, managing settings)

### Main Experience Concept
The app aims to deliver a **game-like educational experience** with three core pillars:
1. **Story Creation** - AI-generated magical stories personalized for each child
2. **Art & Drawing** - Transform children's drawings into interactive digital art
3. **Physical Activities** - Fun movement challenges (jumping, stretching, dancing)

The experience emphasizes:
- Playful, animated UI to maintain child engagement
- Professional, production-ready code quality
- Clean, gradient-based visual design with purple theme
- Smooth animations and haptic feedback

---

## 2. Navigation & Flow

### App Entry Point
```
main.dart 
  ↓
SmartChildhoodApp (MaterialApp)
  ↓
OnboardingPage (initial route)
```

### Onboarding Flow
The app starts with a **3-screen swipeable onboarding** sequence:

#### Screen 1: "Create Your Stories"
- **Image:** `books.png`
- **Title:** "Create Your Stories"
- **Subtitle:** "New magical stories made just for you"
- **Purpose:** Introduce the storytelling feature

#### Screen 2: "Create Your Art"
- **Image:** `draw.png`
- **Title:** "Create Your Art"
- **Subtitle:** "Turn your drawings into magical pictures"
- **Purpose:** Showcase the drawing/art creation feature

#### Screen 3: "Move Your Body"
- **Image:** `sport.png`
- **Title:** "Move Your Body"
- **Subtitle:** "Fun challenges to jump, stretch, and play"
- **Purpose:** Highlight physical activity challenges

### Navigation Controls
- **Skip Button:** Available on all screens, navigates directly to home
- **Next Button:** Advances to the next screen
- **Done Button:** Appears on the last screen (shows checkmark icon), navigates to home
- **Swipe Gesture:** Users can swipe left/right to navigate between screens
- **Navigation Type:** `pushReplacement` (prevents back navigation to onboarding)

### What Happens After Onboarding
After completing or skipping onboarding, users land on the **HomePage** (currently a placeholder screen).

### Current Home Page Status
The home page exists as a **basic placeholder** with:
- Gradient background matching the theme
- Home icon
- "Home Screen" title text
- "Main app content goes here" subtitle

**Location:** `lib/features/home/home_screen.dart`

---

## 3. Folder & File Structure

### High-Level Folder Tree
```
lib/
├── main.dart                    # App entry point
├── app.dart                     # Root MaterialApp widget
├── assets/                      # Image assets
│   ├── books.png               # Onboarding screen 1
│   ├── draw.png                # Onboarding screen 2
│   └── sport.png               # Onboarding screen 3
├── core/                        # Shared/reusable code
│   ├── animations/
│   │   └── animated_background.dart  # Gradient animation widget
│   ├── theme/
│   │   └── app_theme.dart      # Complete Material Design 3 theme
│   ├── unity/
│   │   └── unity_controller.dart     # (Empty - planned Unity integration)
│   └── widgets/
│       └── .gitkeep            # Placeholder for shared widgets
└── features/                    # Feature-based modules
    ├── onboarding/
    │   └── onboarding_page.dart # Fully implemented animated onboarding
    └── home/
        ├── home_screen.dart    # Placeholder home screen
        └── home_view_model.dart # (Empty - planned state management)
```

### Key Folders Explained

#### `/lib/core/`
Contains **shared, reusable components** used across multiple features:
- **`theme/`** - Centralized theme configuration (colors, typography, button styles)
- **`animations/`** - Reusable animation widgets and utilities
- **`widgets/`** - Common UI components (currently empty, prepared for future widgets)
- **`unity/`** - Unity integration layer (planned, not implemented)

#### `/lib/features/`
**Feature-based architecture** where each major feature has its own folder:
- **`onboarding/`** - Self-contained onboarding experience
- **`home/`** - Main home screen (placeholder, needs full implementation)
- **Future features:** Could include `/story_creation`, `/drawing`, `/activities`, etc.

#### `/lib/assets/`
Stores all local image assets (PNG files for onboarding illustrations).

### Where Navigation is Handled
- **Onboarding → Home:** Handled directly in `onboarding_page.dart` using `Navigator.pushReplacement()`
- **Future navigation:** Not yet implemented (no routing framework like GoRouter or Navigator 2.0)

---

## 4. UI & Screens Implemented

### Onboarding Screens (FULLY IMPLEMENTED)

#### Visual Design
- **Background:** Linear gradient from `#6366F1` (indigo) to `#8B5CF6` (purple)
- **Typography:** 
  - **Headings:** Google Fonts - Nunito (bold, high emphasis)
  - **Body Text:** Google Fonts - Inter (medium emphasis)
- **Layout:** Centered content with image, title, subtitle, progress dots, and navigation buttons

#### Animations Implemented
The onboarding features **8 distinct animation layers** for a playful, game-like feel:

1. **Image Scale Animation**
   - Elastic bounce effect on entry
   - Duration: 800ms
   - Curve: `Curves.elasticOut`

2. **Image Rotation Animation**
   - Subtle rotation from -0.2 to 0.0 radians
   - Curve: `Curves.easeOutBack`

3. **Image Fade-In**
   - Opacity: 0.0 → 1.0
   - Interval: First 60% of animation

4. **Image Slide-In**
   - Slides from top (-0.5 offset)
   - Curve: `Curves.easeOutCubic`

5. **Text Animations** (staggered 400ms after image)
   - Title fade + slide from bottom
   - Subtitle fade + slide (delayed 30% for stagger)
   - Duration: 600ms

6. **Continuous Floating Animation**
   - Image floats up/down (-10 to +10 pixels)
   - Repeats infinitely with `reverse: true`
   - Duration: 2000ms

7. **Particle/Sparkle Effects**
   - 8 floating particles around the screen
   - Circular motion with sine/cosine calculations
   - Opacity pulses based on animation progress
   - Duration: 3000ms loop

8. **Progress Dots Animation**
   - Active dot expands to 24px width
   - Inactive dots are 8px
   - Smooth color transitions with 400ms duration
   - Curve: `Curves.easeOutBack`

#### Interactive Elements
- **Skip Button**
  - White border, transparent background
  - Scale animation on press (0.9x scale)
  - Haptic feedback: `lightImpact`

- **Next/Done Button**
  - Circular button (56x56)
  - Shows arrow icon (screens 1-2) or checkmark (screen 3)
  - Scale + rotation animation on press
  - Shadow effect when not pressed
  - Haptic feedback: `mediumImpact`

- **Swipe Gesture**
  - `PageView.builder` with `BouncingScrollPhysics`
  - Smooth page transitions (400ms)
  - Prevents page bleeding with `Clip.hardEdge`

#### Assets Used
- `lib/assets/books.png` (Screen 1)
- `lib/assets/draw.png` (Screen 2)
- `lib/assets/sport.png` (Screen 3)

### Custom Widgets
All onboarding UI is self-contained in `onboarding_page.dart` with private methods:
- `_buildProgressDots()` - Animated page indicators
- `_buildSkipButton()` - Skip navigation button
- `_buildNextButton()` - Next/Done navigation button
- `_buildFloatingParticles()` - Decorative particle system

### What Is Finished vs Placeholder

#### ✅ Fully Implemented
- Onboarding flow (3 screens with complete animations)
- Theme system (light & dark themes with Material Design 3)
- Navigation from onboarding to home
- Gradient background system
- Haptic feedback integration

#### ⚠️ Placeholder / Minimal Implementation
- **Home Screen** - Only shows title and icon
- **Unity Controller** - Empty file (no integration)
- **Home View Model** - Empty file (no state management)
- **Shared Widgets** - Folder exists but no widgets created

---

## 5. State Management & Logic

### Current State Management Approach
- **No formal state management solution** implemented yet
- Uses **StatefulWidget** with local state in `OnboardingPage`
- State variables:
  - `_currentPage` (int) - Tracks active onboarding screen (0-2)
  - `_isSkipPressed` / `_isNextPressed` (bool) - Button press states for animations
  - `AnimationControllers` - Manage all animation timings

### How Onboarding Completion is Tracked
**Currently NOT tracked.** The app does not persist whether the user has completed onboarding.

**Implication:** Users will see onboarding every time they launch the app.

### Persistence
**No persistence layer implemented.**

Capabilities needed:
- Store onboarding completion status
- Save user preferences
- Cache story/art data
- Track activity progress

**Recommended:** `shared_preferences` or `flutter_secure_storage` packages

---

## 6. What Is NOT Implemented Yet

### Home Page / Main App
- **Status:** Basic placeholder only
- **Needed:**
  - Navigation menu/tabs
  - Feature entry points (stories, art, activities)
  - User profile section
  - Progress/achievements display

### Story Creation Feature
- **Status:** Not started
- **Needed:**
  - Story generation UI
  - AI/API integration for content
  - Story library/history
  - Audio narration support

### Art & Drawing Feature
- **Status:** Not started
- **Needed:**
  - Drawing canvas implementation
  - Image processing/transformation
  - Gallery of created art
  - Sharing functionality

### Physical Activities / Challenges
- **Status:** Not started
- **Needed:**
  - Activity selection interface
  - Video/animation demonstrations
  - Motion tracking (optional)
  - Completion tracking

### Character / Unity Integration
- **Status:** Placeholder file only (`unity_controller.dart` is empty)
- **Needed:**
  - Unity widget integration
  - 3D character rendering
  - Character interaction logic
  - Asset pipeline setup

### User Data & Persistence
- **Status:** Not implemented
- **Needed:**
  - Onboarding completion flag
  - User profile data
  - Progress tracking
  - Achievement system
  - Parental controls

### Authentication & Profiles
- **Status:** Not implemented
- **Needed:**
  - User account system (optional)
  - Multiple child profiles
  - Parent dashboard
  - Content recommendations based on age/progress

### Backend Integration
- **Status:** Not implemented
- **Needed:**
  - API client setup
  - Story generation service
  - Image processing service
  - Analytics tracking

---

## 7. Technical Decisions & Constraints

### Flutter Version
- **SDK:** `^3.9.2`
- **Language:** Dart
- **UI Framework:** Material Design 3 (`useMaterial3: true`)

### Platform Targets
Based on standard Flutter project structure:
- ✅ **Android** (build.gradle.kts configured)
- ✅ **iOS** (Xcode project present)
- ✅ **Web** (index.html present)
- ✅ **Windows** (CMakeLists.txt present)
- ✅ **Linux** (CMakeLists.txt present)
- ✅ **macOS** (Xcode project present)

**Primary Targets:** Android & iOS (mobile-first design)

### Dependencies & Plugins

#### Production Dependencies
```yaml
dependencies:
  flutter: sdk
  cupertino_icons: ^1.0.8      # iOS-style icons
  flutter_svg: ^2.0.10         # SVG rendering support
  google_fonts: ^6.2.1         # Typography (Nunito, Inter)
```

#### Development Dependencies
```yaml
dev_dependencies:
  flutter_test: sdk
  flutter_lints: ^5.0.0        # Code quality linting
```

### Theme System
- **Light Theme:** Fully configured with gradient background, typography, button styles
- **Dark Theme:** Configured but not actively used (app runs in `ThemeMode.light`)
- **Color Palette:** Purple gradient (`#6366F1` → `#8B5CF6`) as primary brand colors
- **Typography:**
  - **Nunito** - Headings, emphasis text
  - **Inter** - Body text, UI components

### Code Architecture Decisions
1. **Feature-Based Structure** - Scalable organization by feature domain
2. **Material Design 3** - Modern component system with better accessibility
3. **Animation-Heavy UI** - Emphasis on engaging, game-like interactions for kids
4. **Direct Navigation** - Uses basic `Navigator.push/pop` (no routing package yet)
5. **No State Management** - Deferred decision until app complexity increases

### Build Configuration
- **Version:** 1.0.0+1
- **Private Package:** `publish_to: 'none'`
- **Assets:** All in `lib/assets/` folder
- **Linting:** Enabled with `flutter_lints: ^5.0.0`

---

## 8. Open Questions / Known Issues

### Architectural Questions

#### 1. State Management Strategy
**Question:** Which state management solution should be adopted?

**Options:**
- **Provider** - Simple, Flutter team recommended
- **Riverpod** - Modern, compile-safe provider
- **Bloc** - Event-driven, testable, verbose
- **GetX** - All-in-one, opinionated
- **None (Vanilla)** - Continue with StatefulWidget for simple use cases

**Recommendation:** Start with **Provider** or **Riverpod** when implementing features with shared state.

---

#### 2. Navigation Architecture
**Question:** Should we implement a formal routing system?

**Current:** Direct `Navigator.push()` calls  
**Alternatives:**
- **GoRouter** - Declarative routing with deep linking support
- **AutoRoute** - Code generation for type-safe routes
- **Navigator 2.0** - Manual declarative routing

**Recommendation:** Implement **GoRouter** when adding multiple features to support deep linking and cleaner navigation logic.

---

#### 3. Unity Integration Approach
**Question:** How will Unity 3D characters integrate with Flutter?

**Challenges:**
- Platform-specific embedding (native views)
- Performance optimization
- Communication between Flutter ↔ Unity
- Asset size management

**Options:**
- **flutter_unity_widget** package
- **Custom platform channels** with Unity exported libraries
- **Rive animations** as lightweight alternative

**Status:** Placeholder file exists (`unity_controller.dart`), no implementation yet.

---

#### 4. Onboarding Persistence
**Question:** How should we track onboarding completion?

**Options:**
- `shared_preferences` - Simple key-value storage
- `hive` - Lightweight NoSQL database
- `sqflite` - SQLite for complex data

**Recommendation:** Use `shared_preferences` for simple boolean flag.

---

#### 5. Backend Architecture
**Question:** Where will story generation and data storage occur?

**Options:**
- **Firebase** - Complete backend-as-a-service (Auth, Firestore, Functions)
- **Supabase** - Open-source Firebase alternative
- **Custom REST API** - Full control, requires backend development
- **AWS Amplify** - AWS-powered BaaS

**Status:** No backend integration exists yet.

---

#### 6. Content Generation Strategy
**Question:** How will stories and art transformations be generated?

**For Stories:**
- OpenAI GPT API (external service)
- Custom LLM hosting
- Pre-generated template library

**For Art:**
- Stable Diffusion API
- Image processing libraries (flutter_image_filters)
- Cloud-based processing (Firebase Functions)

**Status:** Not decided or implemented.

---

### Known Issues

#### 1. Onboarding Always Shows
**Issue:** No persistence of onboarding completion status  
**Impact:** Users see onboarding on every app launch  
**Priority:** HIGH  
**Solution:** Implement `shared_preferences` to store `hasCompletedOnboarding` flag

---

#### 2. Empty ViewModel and Controller Files
**Issue:** `home_view_model.dart` and `unity_controller.dart` are empty placeholders  
**Impact:** Code structure suggests MVVM pattern but it's not implemented  
**Priority:** MEDIUM  
**Solution:** Remove unused files or implement proper architecture when features are built

---

#### 3. No Error Handling
**Issue:** Navigation assumes HomePage exists; no error boundaries  
**Impact:** App could crash if navigation fails  
**Priority:** MEDIUM  
**Solution:** Add try-catch blocks and error screens

---

#### 4. Hard-Coded Content
**Issue:** Onboarding titles/subtitles are hard-coded strings  
**Impact:** No localization support, difficult to update content  
**Priority:** LOW (for now)  
**Solution:** Migrate to `flutter_localizations` / `intl` package for i18n support

---

#### 5. No Testing
**Issue:** `test/widget_test.dart` exists but is likely outdated  
**Impact:** No automated validation of features  
**Priority:** MEDIUM  
**Solution:** Write widget tests for onboarding flow, integration tests for navigation

---

#### 6. Theme Not Fully Utilized
**Issue:** Dark theme is configured but never used  
**Impact:** Wasted code, unclear if dark mode is a feature  
**Priority:** LOW  
**Solution:** Either remove dark theme or implement theme switcher

---

#### 7. Assets Folder Location
**Issue:** Assets are in `lib/assets/` instead of root-level `assets/`  
**Impact:** Non-standard Flutter convention  
**Priority:** LOW  
**Solution:** Move to `assets/` at project root and update `pubspec.yaml`

---

### Performance Concerns

#### Animation Performance
**Question:** Will 8 simultaneous animations impact performance on low-end devices?

**Current Approach:** All animations use `vsync` and proper controllers  
**Recommendation:** Test on budget Android devices; consider reducing particles count on low-end devices

---

#### Image Asset Optimization
**Question:** Are PNG assets optimized for mobile?

**Current:** PNGs with unknown compression/resolution  
**Recommendation:** 
- Compress images with tools like TinyPNG
- Consider WebP format for better compression
- Provide @2x and @3x variants for different screen densities

---

### Security & Privacy

#### Data Privacy
**Question:** How will child data be protected?

**Considerations:**
- COPPA compliance (Children's Online Privacy Protection Act)
- GDPR compliance (if targeting EU)
- Parental consent flows
- Data encryption

**Status:** Not addressed yet; critical for production launch

---

### Deployment

#### App Store Readiness
**Blockers for release:**
- [ ] Privacy policy required
- [ ] App icons not set (default Flutter icon)
- [ ] Splash screens not customized
- [ ] App name might conflict ("project" is too generic)
- [ ] Bundle IDs not configured properly
- [ ] Store screenshots not created
- [ ] Feature set incomplete

---

## Next Steps Recommendations

### Immediate Priorities (Sprint 1)
1. ✅ **Onboarding Persistence** - Implement `shared_preferences` to skip onboarding after first view
2. ✅ **Home Screen Design** - Create actual home screen layout with feature navigation
3. ✅ **Choose State Management** - Select and implement Provider/Riverpod for home screen

### Short-Term (Sprint 2-3)
4. ✅ **Implement One Feature** - Start with Story Creation or Drawing to validate architecture
5. ✅ **Set Up Routing** - Implement GoRouter for scalable navigation
6. ✅ **Backend Integration** - Connect to story generation API or set up Firebase

### Mid-Term (Sprint 4-6)
7. ✅ **Complete Core Features** - Finish stories, art, and activities modules
8. ✅ **Unity Integration** - Implement character system if required
9. ✅ **User Profiles** - Add authentication and multi-profile support
10. ✅ **Testing** - Write widget, integration, and unit tests

### Pre-Launch
11. ✅ **Polish UI/UX** - Accessibility, error handling, loading states
12. ✅ **Privacy Compliance** - COPPA/GDPR compliance implementation
13. ✅ **Store Preparation** - Icons, splash screens, screenshots, descriptions
14. ✅ **Performance Optimization** - Profile and optimize animations/loading

---

## Conclusion

**Current State:** The project has a **solid, production-quality onboarding foundation** with professional animations and theming. The architecture is well-organized with a feature-based structure that will scale as new features are added.

**Key Strengths:**
- Clean, maintainable code structure
- Comprehensive theme system
- Engaging, kid-friendly animations
- Clear separation of concerns (features vs core)

**Primary Gaps:**
- No actual app functionality beyond onboarding
- Missing state management and persistence
- No backend integration
- Placeholder home screen

**Verdict:** The project is in **early-stage development** with excellent UI/UX foundations but requires significant feature development before launch. The next developer should focus on implementing one complete feature (Story Creation recommended) to establish patterns for state management, data flow, and backend integration that can be replicated across other features.

---

**Document End**
