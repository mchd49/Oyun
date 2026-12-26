# Football Arena 90+ — V4.0 3D prototip

Bu paket önceki tarayıcı oyununun güncellemesi değil, gerçek Godot 3D motoruyla başlatılan bağımsız bir mobil prototiptir. Godot 4.8, Compatibility (GLES3) işleyicisi. İnternet bağlantısı gerektirmez.

## Oyun modları
- 11'e 11 Fenerbahçe–Galatasaray derbisi; top kontrolü, pas, şut, sprint, orta, oyuncu değiştirme, yapay zekâ, gol, top dışarı, basit faul ve duran top.
- 18–33 metre frikik çalışması; 9,15 m baraj, top yörüngesi göstergesi, şut yönü ve güç ayarı.
- 11 metre penaltı çalışması; normal, falsolu, aşırtma ve plase vuruş, tepki veren kaleci.
- Dört kamera: TV, yakın, taktik, kale arkası.
- Menajerlik mini ligi: simülasyonla maç sonuçları, örnek oyuncu kalite puanlarından hesaplanan takım kalitesi, form, taktik, ev sahibi etkisi, beklenen gol (xG) ve Poisson gol dağılımı; yerel kayıt, puan ve form grafikleri.
- 3D prosedürel stadyum, tribün, seyirci, top ve hareketli, farklı boy/ten/saç seçenekli oyuncular. 105 × 68 m saha, 7,32 × 2,44 m kale, 11 cm top yarıçapı. Futbolcuların yüzleri ve formaları özgün temsillerdir, gerçek oyuncuların birebir modelleri veya lisanslı formalar/armalar değildir.

## Çalıştırma
1. ZIP'i bir klasöre çıkarın.
2. Godot 4.8'de Project Manager > Import ile klasördeki project.godot dosyasını açın.
3. F6 yerine F5 (Run Project) ile ana sahneyi başlatın.

Mobil: yatay ekranda sol joystick; sağda PAS, ŞUT (basılı tutup bırakın), ORTA ve SPRİNT. Top rakipteyken şut düğmesi müdahale işlevi görür. 
Bilgisayar: WASD / yön tuşları, E pas, Q orta, SPACE basılı tutup bırak şut, SHIFT sprint, TAB oyuncu değiştir, C kamera.

## APK oluşturma
Android preset pakete dahil. Godot 4.8 ile uyumlu Android export templates, Android SDK (platform-tools ve uygun build araçları), JDK ve bir debug keystore gereklidir. Godot Editor Settings > Export > Android altında SDK/JDK ve anahtar yolunu ayarlayın. Project > Export > Android > Export Project (Debug) ile APK oluşturun. APK bu pakette **yoktur**: mevcut oluşturma ortamında SDK, şablonlar ve imzalama konfigürasyonu eksik olduğu için gerçek APK dışa aktarma denenmiş, tamamlanamamıştır. Sahte APK hazırlanmadı.

## Sınırlar ve sonraki sürüm
Bu V4 ilk prototiptir: altı ligin tüm takımları, tam sezon, gerçek oyuncu veritabanı, lisanslı formalar/logolar, transfer ve sakatlık sistemleri, tam hakem kuralları, ses ve hareket yakalama animasyonları bu pakette bulunmaz. V3 tarayıcı sürümü korunmuştur.
Godot headless motor testleri geçmiştir; gerçek GPU görüntü kalitesi, mobil FPS, gerçek ekran dokunmatiği ve APK kurulumu bu ortamda doğrulanamadı. Görsel kalite önceden gösterilen konsept çizimlerine birebir karşılık gelmez.

## Otomatik test
Godot editöründe projeyi ilk kez içe aktardıktan sonra:
```sh
godot --headless --path . -- --self-test
```
