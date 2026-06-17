# MY Listener 📖

A **private digital diary and journaling app** built with Flutter — your personal space to write daily thoughts, memories, and reflections. Fully offline, beautifully designed, and completely private.

---

## ✨ Features (Foundation)

| Screen | Description |
|---|---|
| 🌅 Splash | Animated brand intro with auth check |
| 🎨 Onboarding | 3-page illustrated intro with page indicator |
| 🔐 Login | Email/password login with form validation |
| 📝 Register | Account creation with confirm-password check |
| 🏠 Home | App bar with greeting, FAB, empty state |
| 📅 Calendar | Placeholder for future date browsing |
| ⚙️ Settings | Theme toggle, app info, logout |

---

## 🏗 Architecture

```
lib/
├── core/
│   ├── constants/          # AppConstants, AppRoutes
│   ├── extensions/         # BuildContext, String extensions
│   ├── router/             # GoRouter with auth-aware redirect
│   └── theme/              # Material 3 light/dark themes
├── data/
│   ├── database/           # Drift AppDatabase, tables
│   ├── models/             # Data models
│   └── repositories/       # AuthRepositoryImpl
├── domain/
│   ├── entities/           # Pure domain objects
│   ├── repositories/       # Abstract contracts
│   └── usecases/           # Business logic (future)
└── presentation/
    ├── providers/          # Riverpod state management
    ├── screens/            # All screens
    └── widgets/            # Reusable UI components
```

---

## 🛠 Tech Stack

| Technology | Purpose |
|---|---|
| Flutter | UI Framework |
| Riverpod 2 | State Management |
| GoRouter | Navigation & Routing |
| Drift + SQLite | Local Database |
| Google Fonts (Nunito) | Typography |
| flutter_animate | Micro-animations |
| SharedPreferences | Session & Settings persistence |

---

## 🚀 Getting Started

```bash
# Install dependencies
flutter pub get

# Generate Drift code
dart run build_runner build --delete-conflicting-outputs

# Run on Android
flutter run
```

---

## 🎨 Design System

- **Primary**: `#6C63FF` (Indigo Violet)
- **Secondary**: `#FFB347` (Warm Amber)
- **Accent**: `#26C6DA` (Teal)
- **Typography**: Nunito (weights 400–800)
- **Material 3** with full light/dark theme

---

## 📋 Roadmap

- [ ] Diary entry creation & editing
- [ ] Calendar view with entry dots
- [ ] Search & filter entries
- [ ] Biometric lock
- [ ] Tags & mood tracking
