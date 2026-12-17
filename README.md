# Mindloop

Mindloop, tamamen cihaz üzerinde (Hive) çalışan, SM-2 aralıklı tekrar algoritmasına dayalı çevrimdışı bir flashcard uygulamasıdır. Desteler ve kartlar oluşturup günlük tekrar seansı yapar, istatistik ve öğrenme hedefleriyle ilerlemeyi takip edersiniz. Uygulama `get` (GetX) ile yönetilir ve hiçbir sunucu/kimlik doğrulama gerektirmez.

## Özellikler

- **SM-2 aralıklı tekrar:** Kart puanlaması `Tekrar / Zor / İyi / Kolay` (0/3/4/5) → `calculateNextReview`: kolaylık çarpanı (ease factor) 1.3–3.0 arasında güncellenir, aralıklar sırasıyla 1 gün, 6 gün ve `interval × easeFactor` olarak hesaplanır.
- **Desteler ve kartlar:** Deste/kart oluşturma, düzenleme, silme; etiketler (`tag_utils`) ve deck filtreleme.
- **Cloze kartlar:** Anki tarzı `{{1::cevap}}` boşluk sözdizimi (`cloze_parser.dart`).
- **Bugün ekranı:** Bugün biten kartlar, yeni/inceleme ayrımı, seri sayacı, haftalık ısı haritası, unutma radarı (forgetting radar) ve hedef kartı.
- **Akıllı seanslar:** Learning Autopilot 5/10/15 dakikalık bütçelerle kart sayısını hesaplar (`reviewSecondsPerCard = 18`); 30+ kart biriktiğinde 10 kartlık "kurtarma" seansı önerir.
- **Kart kalitesi / koç:** Kart kalite analizi (`card_quality`, `card_coach_service`) ve ipuçları.
- **Arama:** Global kart arama.
- **İstatistikler:** Günlük seri (streak), ısı haritası ve tekrar istatistikleri.
- **Öğrenme hedefleri:** Sınav tarihli hedefler ve günlük hedef (kart sayısı; eski `daily_goal_cards` anahtarıyla geriye dönük uyumlu).
- **Yedekleme:** Tüm Hive verisini sürüm 1 JSON biçiminde dışa/içe aktarma (`export_service.dart`).
- **Bildirim:** İsteğe bağlı günlük hatırlatma (varsayılan kapalı, 20:00) — `flutter_local_notifications` + `timezone`/`flutter_timezone`.
- **Tema:** Açık / koyu / sistem (`theme_controller`, Hive'da kalıcı).
- **Ses/görsel varlıkları:** `audioplayers`, `share_plus`, `file_picker`, `image_picker` bağımlılıkları ve `assets/audio`, `assets/images` klasörleri tanımlı (şu an yalnızca `.gitkeep`; fontlar `assets/fonts` içinde mevcut).

## Ekranlar

| Ekran | Dosya | Görev |
|---|---|---|
| Bugün / HomeShell | `features/home/presentation/today_screen.dart`, `home_shell.dart` | Günlük özet, seri, ısı haritası, hızlı seans çipleri |
| Desteler | `features/decks/presentation/screens/decks_screen.dart` | Deste listesi, oluşturma, dışa/içe aktarma |
| Deste detayı | `features/decks/presentation/screens/deck_detail_screen.dart` | Kart listesi, filtreler |
| Kart formu | `features/decks/presentation/screens/card_form_screen.dart` | Kart ekleme/düzenleme (etiket, cloze) |
| Tekrar oturumu | `features/review/presentation/review_screen.dart` | Puanlama, oturum ilerlemesi, tamamlama görünümü |
| İstatistikler | `features/stats/presentation/stats_screen.dart` | Isı haritası, grafikler, seri |
| Öğrenme hedefleri | `features/goals/presentation/screens/learning_goals_screen.dart`, `learning_goal_form_screen.dart` | Sınav tarihli hedefler |
| Global arama | `features/search/presentation/global_search_screen.dart` | Tüm destelerde kart arama |
| Ayarlar | `features/settings/presentation/settings_screen.dart` | Tema, bildirim, yedekleme |

## Mimari

```
lib/
├── main.dart               # Hive init, kutuların açılması, servislerin GetX'e kaydı
├── app.dart                # GetMaterialApp + GetPage rotaları
├── core/                   # sabitler (kutu/rota adları), tema, tarih/tag/normalizasyon yardımcıları
└── features/
    ├── decks/              # modeller (Deck, AppCard, CardReviewState), SM-2, filtre, export
    ├── review/             # controller'lar ve saf mantık: autopilot, cloze, radar, özet, oturum
    ├── home/               # TodayScreen + widget'lar
    ├── goals/              # günlük/öğrenme hedef modelleri ve planlayıcı
    ├── card_quality/       # kalite skoru ve koç servisi
    ├── search/             # arama mantığı ve ekranı
    ├── stats/              # hesaplamalar (ısı haritası, seri, istatistik)
    ├── notifications/      # içerik üretimi + yerel bildirim servisi
    └── settings/           # tema tercihi
```

- **Durum yönetimi:** GetX (`Get.put`, `Get.find`, `.obs`, `Obx`).
- **Kalıcılık:** Hive tip-güvenli kutuları (`AppConstants`): `decks`, `cards`, `review_states`, `review_log`, `review_quality_log`, `preferences`, `daily_goal`, `daily_goal_settings`, `learning_goals`, `learning_sessions`.
- **Mantık katmanı:** `logic/` altındaki dosyalar saf fonksiyonlar/immutable sınıflardır ve `test/` altında yoğun şekilde birim testleriyle kapsanmıştır.
- **Backend:** Yok — tamamen çevrimdışı.

### Önemli bağımlılıklar

| Paket | Sürüm | Kullanım |
|---|---|---|
| `get` | ^4.7.2 | Durum yönetimi ve rotalar |
| `hive`, `hive_flutter` | ^2.2.3 / ^1.1.0 | Yerel veri |
| `flutter_local_notifications` | ^22.3.0 | Günlük hatırlatma |
| `timezone`, `flutter_timezone` | ^0.11.1 / ^5.1.0 | Bildirim zamanlaması |
| `google_fonts`, `intl`, `uuid` | — | UI/yardımcılar |
| `image_picker`, `audioplayers`, `share_plus`, `file_picker` | — | Medya ve paylaşım |
| `build_runner`, `hive_generator` (dev) | ^2.4.13 / ^2.0.1 | Hive adaptör üretimi |

## Kurulum ve Çalıştırma

Gereksinimler: Flutter SDK (Dart `^3.12.2`). Firebase veya API anahtarı gerekmez.

```bash
flutter pub get
flutter run
```

- Hive adaptörlerini değiştirdikten sonra: `dart run build_runner build --delete-conflicting-outputs`
- Günlük hatırlatma için Android 13+ cihazlarda bildirim izni istenir; izin verilmezse uygulama çalışmaya devam eder.
- `audioplayers` kullanıldığı için platform ses yapılandırması (iOS `AVAudioSession`, Android manifest) ilgili platform klasörlerindedir.

## Test

```bash
flutter analyze
flutter test                      # 34 test dosyası (birim + widget)
flutter test integration_test     # cihaz/emülatör gerektirir
```

Kapsanan başlıklar: SM-2 planlaması, kart kalitesi, cloze ayrıştırma, günlük/öğrenme hedefleri, autopilot, oturum/kurtarma seansı, istatistik ve seri hesaplamaları, ısı haritası, arama, dışa aktarma, bildirim içerik/ayarları, kontrolcü ve widget testleri. `integration_test/repro_test.dart` bir hata tekrarı (repro) senaryosudur.

## Bilinen Eksikler / Notlar

- Bulut senkronizasyonu / hesap sistemi yoktur; veriler yalnızca cihazdaki Hive kutularındadır.
- `assets/audio` ve `assets/images` klasörleri şu an boştur (`.gitkeep`); `audioplayers`, `image_picker`, `share_plus` bağımlılıkları ilerideki özellikler için/pubspec'te tanımlı.
- `integration_test/repro_test.dart` gerçek bir regresyon senaryosudur, tam kapsam değildir.
