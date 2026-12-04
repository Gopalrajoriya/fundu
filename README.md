# Fundu — Flutter Android App

> **Sell Old Phone for Instant Cash · Buy Refurbished · Doorstep Repair**

A complete, production-quality Flutter Android application cloning [thefundu.com](https://www.thefundu.com).

---

## 🏗️ Architecture

```
lib/
├── core/
│   ├── constants/      # App-wide constants, API base URL, brands, repair issues
│   ├── error/          # Sealed AppError hierarchy + DioException mapper
│   ├── network/        # ApiClient (Dio-based, auth token interceptor)
│   ├── router/         # GoRouter with protected routes & redirect
│   ├── theme/          # FunduColors palette, AppTheme (Material 3)
│   ├── utils/          # Formatters (INR currency, date), Validators
│   └── widgets/        # FunduAppBar, MainScaffold (bottom nav), CommonWidgets
│
└── features/
    ├── auth/           # Login (Email/Password + OTP), Register, AuthNotifier (Riverpod)
    ├── home/           # Hero carousel, quick actions, stats bar, featured products
    ├── sell/           # Sell flow: brand → model → storage/condition → quote/booking
    ├── buy/            # Buy phones, product detail, buy laptops
    ├── repair/         # Repair flow: issue/brand → model → book slot
    ├── cart/           # Cart (local persistence), Checkout, Order Success
    ├── profile/        # User profile, order history, logout
    ├── brand/          # Brand hub directory
    ├── search/         # Full-text product search
    ├── spare_parts/    # Spare parts inventory listing
    ├── articles/       # Articles & guides
    ├── recycle/        # Device recycling flow
    ├── partner/        # Partnership application form
    ├── contact/        # Contact form + call/WhatsApp quick links
    └── about/          # About Fundu page
```

**State management:** Riverpod (`StateNotifierProvider` + `FutureProvider.family`)  
**Navigation:** GoRouter (nested shell routes, protected redirects, deep links)  
**HTTP:** Dio with auth-token interceptor  
**Local storage:** `SharedPreferences` (cart) + `FlutterSecureStorage` (auth token)

---

## 🚀 Setup & Build

### Prerequisites
- Flutter 3.x (stable channel)
- Dart 3.x
- Android SDK (API 21+)

### Install dependencies

```bash
flutter pub get
```

### Run on Android device / emulator

```bash
flutter run
```

### Build debug APK

```bash
flutter build apk --debug
# Output: build/app/outputs/flutter-apk/app-debug.apk
```

### Build release APK

```bash
flutter build apk --release
```

---

## 🔧 Configuration

The app uses **environment-based configuration**. No secrets are embedded in the source.

| Variable | Purpose | Where |
|---|---|---|
| `VITE_API_URL` | Backend REST API base URL | `AppConstants.apiBaseUrl` |
| `VITE_RAZORPAY_KEY_ID` | Razorpay payment key (public) | Must be set before payments |
| Firebase config | OTP phone auth | Requires `google-services.json` |

### Backend API

- **Base URL:** `https://fundu-o80c.onrender.com/api`
- **Auth:** Bearer token (JWT) in `Authorization` header

To point to a local backend during development, change `apiBaseUrl` in `core/constants/app_constants.dart`.

### Firebase (Phone OTP Auth)

To enable OTP-based login:
1. Create a Firebase project at [console.firebase.google.com](https://console.firebase.google.com)
2. Download `google-services.json` → place in `android/app/`
3. Enable Phone Authentication in Firebase console
4. Uncomment Firebase initialization in `main.dart`

Without `google-services.json`, email/password login still works.

### Razorpay (Payments)

Replace the `VITE_RAZORPAY_KEY_ID` in `checkout_screen.dart` with your Razorpay key ID. Payment processing is server-side; never embed the Razorpay secret in the app.

---

## 📋 Feature Checklist

| Feature | Status | Notes |
|---|---|---|
| Home screen (hero banner, quick actions, featured products) | ✅ Implemented | |
| Sell flow (brand → model → storage/condition → booking) | ✅ Implemented | API integration |
| Buy phones (grid, filters by brand/price) | ✅ Implemented | API integration |
| Product detail screen | ✅ Implemented | |
| Buy laptops | ✅ Implemented | |
| Repair flow (issue/brand → model → booking) | ✅ Implemented | API integration |
| Cart (add/remove/qty, local persistence) | ✅ Implemented | |
| Checkout + order placement | ✅ Implemented | |
| Order success screen | ✅ Implemented | |
| Login (Email+Password / Mobile OTP) | ✅ Implemented | Requires backend or Firebase |
| Register | ✅ Implemented | |
| Profile screen | ✅ Implemented | |
| Brand hub | ✅ Implemented | |
| Search | ✅ Implemented | |
| Spare parts | ✅ Implemented | |
| Articles & guides | ✅ Implemented | |
| Recycle flow | ✅ Implemented | |
| Partner application | ✅ Implemented | |
| Contact form + call/WhatsApp | ✅ Implemented | |
| About page | ✅ Implemented | |
| Bottom navigation (Home/Buy/Sell/Repair/Cart) | ✅ Implemented | |
| Deep links (fundu://) | ✅ Configured | |
| Razorpay payment integration | ⚠️ Partial | Requires live Razorpay key |
| Firebase phone OTP | ⚠️ Partial | Requires `google-services.json` |
| Push notifications | ❌ Blocked | Requires Firebase Messaging setup |
| Admin panel | ❌ Not included | Admin is web-only |
| Real-time sync (BroadcastChannel) | ❌ Blocked | Web-only feature |

---

## ⚙️ Android Permissions

| Permission | Purpose |
|---|---|
| `INTERNET` | API calls |
| `ACCESS_NETWORK_STATE` | Connectivity check |
| `CAMERA` | Image picker for sell |
| `READ_MEDIA_IMAGES` / `READ_EXTERNAL_STORAGE` | Image selection |
| `CALL_PHONE` | Call support hotline |

---

## 🔒 Security

- No secrets hardcoded in source
- HTTPS enforced via `network_security_config.xml`
- Auth token stored in `FlutterSecureStorage` (Android Keystore)
- Cart stored in `SharedPreferences` (non-sensitive)

---

## 🐛 Known Limitations

1. **Backend cold start**: The Render.com backend may take 30–60 seconds to wake from cold start on first request.
2. **Firebase OTP**: Phone-based OTP login requires `google-services.json` + a configured Firebase project. Without it, only email/password login works.
3. **Razorpay payments**: Requires a live Razorpay account. Test mode available with test keys.
4. **Admin panel**: The full admin management portal (orders, repairs, catalog, pricing, agents, pincodes) is web-only and not included in this app.
5. **Real-time updates**: The web app uses BroadcastChannel for real-time price updates. The Flutter app polls on refresh instead.
6. **Product images**: Product images use Unsplash/GSMArena URLs. In production, the backend serves its own image URLs.

---

## 📞 Support

- Phone: +91-9839122345
- Hours: Mon–Sun 9:00 AM – 9:00 PM
- Website: [thefundu.com](https://www.thefundu.com)
