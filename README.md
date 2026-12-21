# Hisab Kitab — Dukaan ka pura hisaab app

**Billing + Stock + Udhari + Daily Report, sab ek app me.** Bina login, bina internet —
saara data sirf tumhare phone me save hota hai.

Reel wala hisaab apne-aap: bill ₹367, grahak ne ₹500 diye → **₹133 wapas dena hai** ✅

## Features

- 🧾 **Smart Billing** — saaman chuno, matra (+ −) badhao, total apne-aap
  - Discount, Cash / UPI / Udhari ka tareeka
  - "Kitne diye?" likhne par wapas dena hai (cash return) bada-bada dikhta hai
  - Bill par **WhatsApp** se bill text bhejo, ya copy karo
  - UPI ID setting me daali ho to udhari bill aur grahak screen par **asli QR code** banta hai (qr_flutter, offline) — grahak scan karke paisa dega; Setting me aam QR bhi dikhta hai
- 📦 **Stock** — har saaman ka kharid/bechne ka daam, profit per item,
  stock kam ho to laal alert, bill banne par stock khud ghatta hai
- 🤝 **Udhari Khata** — bill udhari par bane to grahak ka bakaaya judta hai;
  baad me "Paisa Liya" dabao, WhatsApp par yaad dilao bhi hai
- 📊 **Daily Report** — din ki sale, profit, cash/UPI kitna aaya,
  nayi udhari, udhari wapas mili, sabse zyada kya bika + pichhle 7 din ka chart
- 🔒 **No login, no ads** — `shared_preferences` me phone par hi save

## App ki screenen

`Home` (aaj ki sale) • `Bill` (naya bill) • `Stock` (saaman) • `Udhari` (grahak) • `Report`

Pehli baar khule to 5 namuna saaman (Aata, Cheeni, Tel, Namak, Sabun) milenge —
unhe badal ya delete karke apna saaman jod do.

## Tech

- Flutter, Material 3, Fraunces + Inter fonts (offline bundled)
- Saara hisaab logic `lib/models/shop.dart` me (sirf Dart) — test: `dart tool/check.dart`

## Structure

```
lib/
  main.dart                  5 tab wala dhancha + dukaan setting
  theme.dart                 cream + deep green + terracotta
  format.dart                ₹ Indian style, date, number parse
  models/shop.dart           Product, Customer, Bill, Payment, Daily Report
  storage/shop_store.dart    phone me save/load (shared_preferences)
  screens/dashboard_screen.dart
  screens/billing_screen.dart
  screens/items_screen.dart
  screens/customers_screen.dart   udhari list + ek grahak ka poora hisaab
  screens/report_screen.dart
  screens/common.dart        bill tile, bill detail, khaali screen
tool/check.dart              sare logic test (dart tool/check.dart)
preview/index.html           browser me try karne wala demo (wahi logic JS me)
assets/fonts/                Fraunces + Inter
android_res/                 icon + splash (CI copy karta hai)
signing/                     fixed signing key (base64)
```

## Build

GitHub Actions se APK banta hai (`.github/workflows/build.yml`) — android/ folder
CI me banta hai, yahan repo me nahi rehta.

Version badalte waqt `pubspec.yaml` ka `version:` aur `lib/format.dart` ka
`kAppVersion` dono badal dein.
