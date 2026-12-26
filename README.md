<div align="center">

<img src="assets/play_store_light_512.png" alt="Arrow Out Icon" width="110" />

# ➡️ Arrow Out

**A crisp, offline logic puzzle game — untangle the arrows and clear the board!**

[![Get it on Google Play](https://img.shields.io/badge/Google%20Play-Download-3DDC84?style=for-the-badge&logo=google-play&logoColor=white)](https://play.google.com/store/apps/details?id=com.lumencode.arrowout)

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=flat-square&logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?style=flat-square&logo=android&logoColor=white)
![Offline](https://img.shields.io/badge/Works-100%25%20Offline-blue?style=flat-square)

</div>

---

## 📖 About

**Arrow Out** (`com.lumencode.arrowout`) is an offline brain-teaser puzzle game built in Flutter. Each level presents a dot-matrix board filled with straight and bent arrows pointing in different directions. Tap arrows whose exit path to the board edge is clear so they slide out without getting blocked!

## ✨ Features

- **1,000+ Solvable Levels** – Deterministic reverse-constructed puzzles with varied geometric dot shapes and gradually increasing complexity.
- **Smooth Snake-Like Exit & Feedback** – Arrows slide out along their own bends; blocked moves shake, flash red, and cost 1 of 3 hearts.
- **Level Map & Star Progress** – Winding 3D level map tracking unlocked levels and 1–3 stars earned per level.
- **Smart Hint & Zoom/Pan** – Highlight a valid escaping arrow anytime with **HINT**, and pinch-to-zoom or pan on larger boards.
- **Offline Sound & Haptics** – Synthesized offline sound effects (with a persistent Sound On/Off toggle in Settings) and tactile haptic feedback.
- **100% Offline & Private** – All progress and settings are saved locally on your device. No internet or account required.

## 📲 Download

<a href="https://play.google.com/store/apps/details?id=com.lumencode.arrowout">
  <img src="https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png" alt="Get it on Google Play" width="200"/>
</a>

🔗 https://play.google.com/store/apps/details?id=com.lumencode.arrowout

## 🛠️ Tech Stack

| Category  | Technology |
|-----------|------------|
| Framework | [Flutter](https://flutter.dev) |
| Language  | [Dart](https://dart.dev) |
| Platform  | Android |
| Storage   | Local on-device storage (`shared_preferences`, no cloud, no backend) |

## 📂 Project Structure

```
arrowout/
├── android/              # Android platform code
├── assets/               # App icon, UI sprites & offline SFX
├── lib/
│   ├── core/             # Theme, seeded PRNG, progress store & SFX
│   ├── game/             # Arrow models, generator, board logic & painter
│   ├── screens/          # Home lobby, level map & game screens
│   ├── widgets/          # 3D buttons, dialogs, confetti & sunburst
│   └── main.dart         # App entry point
├── test/                 # Solver (levels 1–1000) & widget tests
├── PRIVACY_POLICY.md     # Privacy policy
├── pubspec.yaml          # Dependencies & project config
└── README.md
```

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel)
- Android Studio or VS Code with the Flutter extension
- An Android device or emulator

## 🔒 Privacy

Arrow Out does **not collect or share any data**. Everything stays on your device.

## 🤝 Contributing

Contributions, issues and feature requests are welcome!

1. Fork the repository
2. Create your feature branch: `git checkout -b feature/your-feature`
3. Commit your changes: `git commit -m "Add your feature"`
4. Push to the branch: `git push origin feature/your-feature`
5. Open a Pull Request

## 📬 Contact

**Suraj Chaurasia**

- 📧 Support: contact.appsinfo@gmail.com
- 🐙 GitHub: [@SurajChaurasia84](https://github.com/SurajChaurasia84)

## 📱 More Apps

- [Quick Notes](https://play.google.com/store/apps/details?id=com.quicknotes.note.apps)
- [Quick PDF: Reader & Tools](https://play.google.com/store/apps/details?id=com.docs.quickpdf.app)
- [Try Prompt - AI Image Prompt](https://play.google.com/store/apps/details?id=com.aiapp.topprompt)

---

<div align="center">

⭐ If you like this project, please give it a star!

Made with ❤️ using Flutter

</div>
