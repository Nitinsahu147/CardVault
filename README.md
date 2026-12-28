# VaultX

<div align="center">
  <img src="assets/images/logo.png" alt="VaultX Logo" width="120" height="120">
</div>

<div align="center">
  <p><strong>Your Private Obsidian & Crimson Personal Finance Hub</strong><br>
  Credit Cards • Debit Cards • Bank Details • Customer Ledger • Earnings Tracker</p>
  <br>
  <a href="https://flutter.dev">
    <img src="https://img.shields.io/badge/Flutter-3.10%2B-02569B?logo=flutter" alt="Flutter">
  </a>
  <a href="https://dart.dev">
    <img src="https://img.shields.io/badge/Dart-3.10%2B-0175C2?logo=dart" alt="Dart">
  </a>
  <a href="https://riverpod.dev">
    <img src="https://img.shields.io/badge/State-Riverpod-E11D48" alt="Riverpod">
  </a>
  <a href="https://docs.hivedb.dev">
    <img src="https://img.shields.io/badge/DB-Hive-ff6f00" alt="Hive">
  </a>
  <a href="https://opensource.org/licenses/MIT">
    <img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="License: MIT">
  </a>
</div>

---

## 📖 About

**VaultX** *(formerly CardVault)* is a secure, offline-first personal finance application built with Flutter. All your sensitive financial records — credit & debit cards, bank account & net banking credentials, OkCredit-style customer ledger (*len-den*), and transaction earnings — stay encrypted locally on your device.

Designed with a sleek **Obsidian & Deep Crimson** dark UI optimized for OLED displays, featuring a floating frosted-glass capsule navigation bar with smooth left/right swipe between all 5 sections.

---

## ✨ Features

### 1. 💳 Credit & Debit Cards
- **Dedicated Sections**: Separate swipeable tabs for **Credit Cards** and **Debit Cards**.
- **Summary Dashboard**: Split-decimal **Total Bill Due / Total Debited** hero balance with eye-toggle privacy masking (`••••••`), plus compact **Cards Count**, **Advance Paid**, and **Pending Cashback** strip.
- **Full Card Details Screen**:
  - Static opaque crimson-obsidian header (no scroll overlap).
  - Full-screen smooth transaction scrolling (`CustomScrollView`).
  - Displays **Total Debited** / **Advance Paid**, **Available Credit**, **Credit Utilization Bar**, **Total Limit**, and **Cashback Summary**.
  - Filter transactions by `All`, `Debit Only`, `Credit Only`, or `Pending Cashback`.
- **Indian Bank Logos (Offline Vector)**: Crisp built-in vector emblems for **30+ Indian banks & issuers** (HDFC, SBI, ICICI, Axis, Kotak, American Express, PNB, Bank of Baroda, Canara, Union, IndusInd, IDFC First, Yes Bank, RBL, HSBC, Federal, AU, SBM, BOI, Indian Bank, Central Bank, IDBI, Bandhan, South Indian, Karur Vysya, Karnataka, Standard Chartered, DBS, Citi, OneCard, Paytm, Slice, Jupiter).
- **American Express Support**: Accepts **15-digit Amex** card numbers with authentic `4-6-5` grouping (`3782 822463 10005`) and 4-digit CVV alongside standard 16-digit cards (`4-4-4-4`).
- **Scroll Position Preserved**: Returning from a card's detail screen keeps you at the exact scroll position.

### 2. 🏦 Bank Details Vault
- **Compact Private Tiles**: Main list displays only **Bank Logo**, **Bank Name**, **Holder Name**, and masked last 4 digits (`•••• 9012`).
- **Animated Hover Detail Modal**: Tapping a tile opens a blurred floating card displaying:
  - Account Number, IFSC Code, Net Banking ID
  - Net Banking Password (hidden by default with show/hide eye toggle)
  - Optional Branch & Notes
  - One-tap copy per field, **Copy All Details**, Edit, and Delete.

### 3. 📒 Customer Ledger (OkCredit Style)
- Track customers and daily *len-den* with **`YOU GAVE ₹`** (Due) and **`YOU GOT ₹`** (Paid/Advance) buttons.
- Overall **Total Due**, **Total Advance**, and **Net Balance** dashboard.
- Per-entry **chronological running balance** (`Bal: ₹X Due` / `Adv` / `Settled`).
- Search, filter (`All`, `Due`, `Advance`, `Settled`), and sort (`Recent`, `Highest Due`, `Highest Advance`, `Name`).
- Copy customer statement summary with one tap.

### 4. 📈 Earnings Tracker
- Optional **"Earned on this transaction"** input when adding a **`YOU GAVE`** (debit) entry in Ledger.
- Automatically syncs into the dedicated **Earnings** tab with transaction note, customer name, date, and exact time.
- Shows **Total Earnings**, **Today**, and **This Month** totals with period filters (`All Time`, `Today`, `This Month`, `This Year`).
- **Tap-to-Jump Glow**: Clicking any earning redirects straight to that customer's ledger, auto-scrolls to the exact entry, and highlights it with a pulsing glow animation.

### 5. 📄 PDF Statement Export
- Export clean, offline A4 PDF statements for any **Card** or **Ledger Customer**.
- **Selectable Statement Period**: `All Time`, `This Month`, `Last 30 Days`, `Last 3 Months`, `This Year`, or **Custom Date Range**.
- Masked card numbers for safe sharing; accurate **Opening & Closing Balance** on date-filtered Ledger PDFs (private earning margins are excluded from customer statements).
- Share instantly via system share sheet.

### 6. 🔍 Smart Multi-Token Search & Navigation
- Search combining multiple fields in any order (e.g., `nitin axis`, `axis 6646`, `nitin flipkart`) across Cards, Banks, Ledger, and Earnings.
- Quick-clear (`✕`) button inside every search bar.
- Swipe left/right smoothly between all 5 sections with a floating frosted capsule bottom nav bar.

### 7. 🔐 Security & Encrypted Backup
- **AES-Encrypted Local Storage**: Hive boxes protected with a hardware-backed encryption key stored via `flutter_secure_storage`.
- **Biometric App Lock**: Fingerprint/Face ID & device credential lock with auto-lock on background resume.
- **Encrypted Backup & Restore (`.cvbackup`)**:
  - **v2 Backups** export & restore everything: **Cards, Transactions, Bank Details, Ledger, and Earnings**.
  - **100% Backward Compatible with v1 Backups**: Existing CardVault `.cvbackup` files restore Cards & Transactions without wiping your new Bank Details, Ledger, or Earnings.

---

## 📸 Screenshots *(Legacy UI — Updated Obsidian & Crimson Screenshots Coming Soon)*

| Home Screen | Add Card | Add Transaction | Security Settings |
|:-----------:|:--------:|:---------------:|:-----------------:|
| <img src="assets/screenshots/home.jpg" width="200" alt="Home Screen"> | <img src="assets/screenshots/addCard.jpg" width="200" alt="Add Card"> | <img src="assets/screenshots/transaction.jpg" width="200" alt="Add Transaction"> | <img src="assets/screenshots/settings.jpg" width="200" alt="Settings"> |

---

## 🛠 Tech Stack

- **Framework**: [Flutter](https://flutter.dev) & [Dart](https://dart.dev)
- **State Management**: [Riverpod](https://riverpod.dev)
- **Local Database**: [Hive](https://docs.hivedb.dev/) (AES-encrypted NoSQL boxes)
- **Encryption & Security**: [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage), [encrypt](https://pub.dev/packages/encrypt), [local_auth](https://pub.dev/packages/local_auth)
- **PDF & Sharing**: [pdf](https://pub.dev/packages/pdf), [share_plus](https://pub.dev/packages/share_plus), [file_picker](https://pub.dev/packages/file_picker), [path_provider](https://pub.dev/packages/path_provider)
- **Typography & Formatting**: [google_fonts](https://pub.dev/packages/google_fonts), [intl](https://pub.dev/packages/intl)

---

## 🚀 Getting Started

1. **Clone the repository**
   ```bash
   git clone https://github.com/Nitinsahu147/CardVault.git
   cd CardVault
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run static analysis & unit tests**
   ```bash
   flutter analyze
   flutter test test/ledger_logic_test.dart
   ```

4. **Run on device**
   ```bash
   flutter run
   ```

5. **Build release APK**
   ```bash
   flutter build apk --release
   ```
   Output: `build/app/outputs/flutter-apk/app-release.apk`

---

## 📂 Folder Structure

```text
lib/
├── core/
│   ├── backup/             # Encrypted Backup & Restore (v1 + v2 compatible)
│   ├── export/             # Offline A4 PDF statement generator + period picker
│   ├── storage/            # Encrypted Hive storage initialization
│   ├── theme/              # Obsidian & Crimson theme system
│   ├── utils/              # Biometrics & currency/multi-token search formatters
│   └── widgets/            # BankLogo (30+ Indian banks), CrimsonBackdrop, VaultSearchBar, AppLockWrapper
├── features/
│   ├── banks/              # Bank Details (Data, Domain, Presentation + Hover Modal)
│   ├── cards/              # Credit & Debit Cards (15/16-digit Amex support)
│   ├── earnings/           # Earnings Dashboard synced from Ledger entries
│   ├── home/               # MainShellScreen (5-tab swipeable floating capsule nav)
│   ├── ledger/             # OkCredit-style Customer Ledger + running balance + glow highlight
│   ├── settings/           # Backup/Restore, Biometric App Lock & About
│   └── transactions/       # Card Transactions & Riverpod summary providers
└── main.dart               # App entry point & global ProviderScope
test/
└── ledger_logic_test.dart  # Unit tests (search, Amex, bank logos, PDF periods, Ledger math & Hive round-trips)
```

---

## 🔒 Security & Data Compatibility

1. **Local Encryption**: All Hive boxes (`cards_box`, `transactions_box`, `bank_accounts_box`, `ledger_customers_box`, `ledger_transactions_box`) use `HiveAesCipher` with a secure key stored in Android KeyStore / iOS Keychain.
2. **Existing Data Safety**: The Android `applicationId` (`com.example.card_vault`) and Hive `typeId`s `0–4` remain unchanged so upgrading over older CardVault installs preserves existing data seamlessly.
3. **Backup Encryption**: `.cvbackup` files are AES-encrypted with your chosen password before export.

---

## 👨‍💻 Author

**Nitin**  
Crafted with ❤️ in India.
