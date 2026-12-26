<p align="center">
  <img src="ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png" alt="Seayat app icon" width="96">
</p>

<h1 align="center">Seayat: Daily Quotes</h1>

<p align="center">
  A daily reading for your iPhone Lock Screen and Home Screen.<br>
  Choose your sources and mood, then tap a passage to read it in context.
</p>

<p align="center">
  <strong>iOS 16+</strong> &nbsp; · &nbsp; Flutter &nbsp; · &nbsp; SwiftUI &nbsp; · &nbsp; WidgetKit
</p>

<p align="center">
  <img src="docs/images/beranda.jpg" width="30%" alt="Today’s reading with an excerpt from Quran 40:60">
  <img src="docs/images/jelajahi.jpg" width="30%" alt="Explore readings for an energetic mood">
  <img src="docs/images/widget.jpg" width="30%" alt="Home Screen widget editor with the Night theme">
</p>

Seayat brings together **104 readings in Indonesian and English**. Choose from 40 Quran verses, 16 Bible passages, and 48 original quotes on everyday life, philosophy, and motivation. Combine sources or narrow the selection by mood. For example, choose *Lelah* (Tired) to find readings about rest.

The full collection works offline. Seayat requires no account and includes no ads or analytics.

## Reading and personalization

- **Read in context.** Open a Quran excerpt to see the full verse, background notes, and a reflection question.
- **Set a schedule.** Rotate readings daily or every 3, 6, or 12 hours, starting at 5 a.m. local time. With the same filters, every matching reading appears once before the cycle repeats.
- **Design your widget.** Choose a mountain, ocean, night, or light theme, or use a photo from your library. Adjust the typeface, text color, image position, blur, and brightness. Save the result as a preset.
- **Revisit a reading.** Save favorites, browse your last 40 readings, or export a quote as a wallpaper.

## Set up the widgets

The instructions below use the Indonesian labels shown in the app.

| Surface | Setup |
| --- | --- |
| Lock Screen | Touch and hold the Lock Screen, choose **Customize → Lock Screen**, then add **Seayat Hari Ini** for the current reading or **Ayat Arab** for a Quran verse in Arabic. |
| Home Screen | Add the medium **Seayat Hari Ini** widget to display a reading over your chosen background. |
| Reference labels | Open **Preferensi → Rujukan bacaan**. Choose **Lengkap** (full), **Ringkas** (short), or **Sembunyikan** (hidden) separately for the app and each screen. |

On iOS 17 and later, tap a widget in edit mode to give it its own reading preferences. To follow the app again, turn off **Atur bacaan di widget** and select **Rujukan → Ikuti preferensi**. The **Ayat Arab** widget always draws from the Quran.

<details>
<summary>Why is my widget still showing an older setting?</summary>

After saving a change, open **Preferensi → Sinkronisasi widget → Cek lagi**. Check the status for the screen you changed.

| Status | What to check |
| --- | --- |
| Sudah dibaca | At least one widget on that screen has read the latest settings. iOS controls when the display refreshes. |
| Menunggu widget | No widget has acknowledged this revision yet. Check that a Seayat widget is on that screen. |
| Akses bersama belum tersedia | Verify that the app and widget extension can access the same App Group. On iOS 17 or later, you can still configure the widget directly. |

</details>

## Run on the iOS Simulator

Use macOS with Xcode, an iOS Simulator runtime, and Flutter. The development environment used Flutter 3.50.3 and Dart 3.14.3. The repository includes the reading catalog and images. Python 3 is required for the verification scripts.

```bash
git clone https://github.com/rizkyhamdana/seayat.git
cd seayat
flutter pub get
open -a Simulator
flutter devices
```

Copy the simulator ID from the device list and substitute it for `<simulator-id>` below.

```bash
flutter run -d "<simulator-id>"
```

Open Seayat once, choose your sources, and add a widget to the simulator.

## Install on an iPhone

### AltStore

```bash
bash scripts/package_altstore.sh
```

The script builds `build/Seayat.ipa`, applies an ad hoc signature with the App Group entitlement, and verifies the package. Import the IPA from **My Apps** in AltStore. Keep the widget extension if prompted, then launch Seayat once.

AltStore signs the app again with the account selected on the device. The app and extension look up the shared container through `ALTAppGroups` and check whether they can access it. Widget sync has been tested in the simulator. Use the sync status on your iPhone to confirm access after signing.

### Xcode

Open `ios/Runner.xcworkspace`. To use your own development team, create `ios/LocalSigning.xcconfig` and replace the placeholder with your Apple Team ID.

```xcconfig
DEVELOPMENT_TEAM = YOUR_TEAM_ID
```

Git ignores this file. Give both the `Runner` and `SelaWidget` targets access to the same App Group. The internal names `sela` and `SelaWidget` come from an earlier version of the project.

## Verification

Run these checks from the repository root after installing dependencies.

```bash
flutter analyze
flutter test
python3 scripts/check_rotation.py
python3 scripts/check_widget_sync.py
```

The rotation check compares Dart and Swift reading sequences across 310 source and mood combinations. The widget check covers App Group selection, settings revisions, and acknowledgments from both screens.

To verify an existing IPA, run `python3 scripts/verify_ipa.py build/Seayat.ipa`.

## Project structure

| Path | Responsibility |
| --- | --- |
| [lib/domain](lib/domain) | Reading models, filters, rotation, and display preferences |
| [lib/ui](lib/ui) | Flutter screens, editors, previews, and UI state |
| [lib/data](lib/data) | Local catalog and communication with iOS |
| [ios/Shared.swift](ios/Shared.swift) | App Group access, widget sync, and shared presentation logic |
| [ios/SelaWidget](ios/SelaWidget) | SwiftUI widgets, configuration, and WidgetKit timelines |
| [scripts](scripts) | Catalog preparation, cross-platform checks, and IPA packaging |

Favorites and reading history stay in the app. The [architecture notes](ARCHITECTURE.md) and [privacy overview](PRIVACY.md) describe local storage and widget data sharing in Indonesian.

## Sources and editorial notes

- **Quran** — The Arabic Uthmani text comes from the [Tanzil Project](https://tanzil.net/). The Indonesian Ministry of Religious Affairs translation is available from [QuranEnc](https://quranenc.com/en/browse/indonesian_affairs/) via [Quran JSON](https://quran-json.risanb.com/). Preserve the text and copyright notices in the [catalog](assets/verses.json).
- **Context notes** — Notes draw on Tafsir Kemenag via [EQuran.id](https://equran.id/apidev/v2).
- **Bible** — English passages come from the [Bible in Basic English](https://github.com/thiagobodruk/bible/blob/master/json/en_bbe.json).

Seayat’s Indonesian translations of Bible passages, English Quran excerpts, and reflection questions are editorial material pending review before release.

<details>
<summary>Rebuild the catalog locally</summary>

This optional step overwrites the bundled catalog. Place the following inputs in the Git-ignored `data-raw/` directory.

- `q-chapters.json`, `q-text-uthmani-quran.json`, and `q-translations-id-affairs-quran.json` from Quran JSON
- `tafsir/<surah-number>.json` containing the EQuran v2 response for each referenced surah
- `en_bbe.json` from the Bible in Basic English collection

```bash
python3 scripts/select_verses.py data-raw
python3 scripts/build_study.py data-raw/tafsir
python3 scripts/build_sela.py data-raw/en_bbe.json
flutter test
```

Review the content, ordering, and translation accuracy before packaging a release.

</details>
