# SakuRapi 💰

Aplikasi pencatat pengeluaran mikro untuk iOS dengan widget interaktif dan pemindaian struk otomatis (OCR) menggunakan Vision Framework.

## ✨ Fitur Utama

| Fitur | Deskripsi |
|-------|-----------|
| 📝 **Catat Pengeluaran** | Input cepat dengan kategori, catatan, tanggal, dan foto struk |
| 📊 **Statistik Visual** | Tren harian, pie chart per kategori, filter minggu/bulan/tahun |
| 📷 **Scan Struk (OCR)** | Vision Framework bawaan Apple - ekstrak total, merchant, tanggal, item |
| 📱 **Widget Interaktif** | Small/Medium/Large - catat cepat tanpa buka app, lihat ringkasan harian |
| 🎯 **Anggaran per Kategori** | Set batas mingguan/bulanan/tahunan dengan progress bar |
| 💾 **Local-First** | Data tersimpan di device (SwiftData + App Groups untuk widget) |
| 🌙 **Dark Mode** | Mendukung sistem appearance otomatis |

## 🛠 Teknologi

- **SwiftUI** + **SwiftData** (iOS 17+)
- **Vision Framework** untuk OCR struk (`VNRecognizeTextRequest`)
- **WidgetKit** dengan `AppIntentConfiguration` (iOS 17 interactive widgets)
- **Swift Charts** untuk visualisasi data
- **XcodeGen** (`project.yml`) untuk project generation
- **App Groups** untuk sharing data antara app & widget

## 📋 Persyaratan

- Xcode 15+
- iOS 17.0+ (min deployment target)
- macOS 14+ (untuk build)
- Apple Developer Account (untuk device testing & App Store)

## 🚀 Memulai

### 1. Generate Xcode Project

```bash
# Install XcodeGen jika belum
brew install xcodegen

# Generate project
xcodegen generate
```

### 2. Buka di Xcode

```bash
open SakuRapi.xcodeproj
```

### 3. Konfigurasi Signing

1. Pilih target **SakuRapi** → **Signing & Capabilities**
2. Set **Team** ke Apple Developer Account Anda
3. Aktifkan **App Groups** → tambah `group.com.sakurapi.shared`
4. Ulangi untuk target **SakuRapiWidget**

### 4. Build & Run

- Pilih simulator atau device fisik
- `Cmd + R` untuk menjalankan

## 📁 Struktur Project

```
SakuRapi/
├── project.yml              # XcodeGen config
├── SakuRapi/                # App Target
│   ├── App/                 # Entry point, App struct
│   ├── Core/
│   │   ├── Data/           # Models, DataStack, Repositories
│   │   ├── Utilities/      # Extensions (Date, Decimal, Calendar)
│   │   └── Networking/     # (Reserved untuk future sync)
│   ├── Features/
│   │   ├── ExpenseTracking/ # List, Add/Edit, Statistics
│   │   ├── ReceiptScanning/ # Camera, Vision OCR, Parser
│   │   ├── WidgetExtension/ # Shared widget logic
│   │   └── Settings/       # Budget, Export, Help
│   └── Resources/          # Assets, Colors, Localizable.xcstrings, Info.plist
├── SakuRapiWidget/         # Widget Extension Target
│   ├── SakuRapiWidget.swift
│   ├── SakuRapiWidgetAppIntent.swift
│   └── Resources/
├── SakuRapiTests/          # Unit Tests
└── SakuRapiUITests/        # UI Tests
```

## 🧪 Testing

```bash
# Unit Tests
xcodebuild test -scheme SakuRapi -destination 'platform=iOS Simulator,name=iPhone 15'

# UI Tests
xcodebuild test -scheme SakuRapi -destination 'platform=iOS Simulator,name=iPhone 15' -only-testing:SakuRapiUITests
```

Atau dari Xcode: `Cmd + U`

## 📦 CI/CD (GitHub Actions)

Workflow example `.github/workflows/ci.yml`:

```yaml
name: CI
on: [push, pull_request]
jobs:
  build-and-test:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v4
      - name: Install XcodeGen
        run: brew install xcodegen
      - name: Generate Project
        run: xcodegen generate
      - name: Build & Test
        run: |
          xcodebuild clean build test \
            -scheme SakuRapi \
            -destination 'platform=iOS Simulator,name=iPhone 15' \
            -quiet
```

## 🔐 Capabilities & Entitlements

| Capability | Target | Deskripsi |
|------------|--------|-----------|
| App Groups | App + Widget | `group.com.sakurapi.shared` untuk share SwiftData |
| Camera | App | Scan struk |
| Photos | App | Pilih foto dari galeri |

## 🌐 Lokalisasi

- **Bahasa utama**: Indonesia (id)
- String Catalog: `SakuRapi/Resources/Localizable.xcstrings`
- Siap untuk tambahan bahasa (English, dll)

## 📝 Lisensi

MIT License - lihat [LICENSE](LICENSE) untuk detail.

## 🤝 Kontribusi

1. Fork repository
2. Buat branch fitur (`git checkout -b feature/nama-fitur`)
3. Commit perubahan (`git commit -m 'Tambah fitur X'`)
4. Push ke branch (`git push origin feature/nama-fitur`)
5. Buat Pull Request

## 📞 Dukungan

- **Issues**: [GitHub Issues](https://github.com/username/SakuRapi/issues)
- **Email**: support@sakurapi.app

---

**Dibangun dengan ❤️ untuk komunitas iOS Indonesia**