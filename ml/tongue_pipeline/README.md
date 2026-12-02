# VisualCheckUp — Tongue AI Training & LiteRT (`.tflite`) Export Pipeline

Bu klasör, VisualCheckUp mobil uygulaması (Flutter Android & iOS) için **cihaz üzerinde çalışan (on-device LiteRT)** dil segmentasyonu, görüntü kalite kapısı ve çoklu görsel özellik sınıflandırma modellerinin eğitim ve dışa aktarım boru hattını içerir.

> **Klinik & Mevzuat Notu:** Bu modeller doğrudan hastalık tanısı üretmez; yalnızca görsel özellikleri (dil sınırı, taban rengi, pas yoğunluğu/rengi, doku, fissür, görünür yama) ölçer ve hekim değerlendirmesine yardımcı özet sunar. Çocuk ve yetişkin veri havuzları her zaman ayrı takip edilmeli, veri toplama aşamasında hasta/veli onamı ve KVKK gereklilikleri sağlanmalıdır.

---

## 1. Önerilen Veri Setleri (Başlangıç)

| Veri Seti | Görüntü Sayısı | Kaynak & Lisans | Kullanım Amacı |
| --- | --- | --- | --- |
| **TongueAtlas-4K** | 4.000 klinik dil fotoğrafı | Zenodo DOI `10.5281/zenodo.17557646` (CC BY 4.0) | Segmentasyon maskesi üretimi (SAM 2) + görsel özellik başlangıcı |
| **TMC-Tongue** | 6.719 (5.594 train / 572 val / 553 test) | Dryad DOI `10.5061/dryad.1c59zw48r` | Segmentasyon & görünüm çeşitliliği (TCM etiketlerini doğrudan Batı tıbbı tanısı saymayın) |
| **Dataset A / B / C (Kendi Havuzunuz)** | Telefon + doğal/iç ortam ışığı | Etik kurul + açık rıza (KVKK) | Çocuk/yetişkin ayrı doğrulama, kamera çeşitliliği |

---

## 2. Kurulum (Google Colab T4 GPU veya Yerel CUDA)

En kolay yol: [`VisualCheckUp_Tongue_Training_Colab.ipynb`](./VisualCheckUp_Tongue_Training_Colab.ipynb) dosyasını Google Colab'da açıp **Runtime → T4 GPU** seçerek hücreleri sırayla çalıştırmaktır.

Yerel GPU makinede kurulum:
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

---

## 3. Aşama Aşama Çalıştırma

### Aşama 1 — Veri Şemasını Doğrula & Çocuk/Yetişkin Ayrık Bölme Oluştur
Her kayıt `schema.py` ile doğrulanır (`VC_000001` JSON şeması):
```bash
python schema.py validate --manifest data/annotations.jsonl
python schema.py split --manifest data/annotations.jsonl --out-dir data/splits
```

### Aşama 2 — SAM 2 ile Yarı Otomatik Dil Maskesi Üretimi
Henüz binary maskesi olmayan ham dil fotoğraflarından SAM 2 ile maske + kontrol önizlemesi üretin (ardından CVAT / Label Studio ile gözden geçirin):
```bash
python sam2_auto_mask.py \
  --images-dir data/raw_images \
  --masks-dir data/masks \
  --preview-dir data/mask_previews \
  --checkpoint checkpoints/sam2.1_hiera_small.pt \
  --config configs/sam2.1/sam2.1_hiera_s.yaml
```

### Aşama 3 — Dil Segmentasyonu Eğitimi (`U-Net + MobileNetV3-Large` → LiteRT)
Sadece **Dice Score** ve **IoU** takip edilir (arka plan ağırlıklı pixel accuracy kullanılmaz). Eğitim bitince `tongue_segmentation.tflite` üretilir:
```bash
python train_segmentation.py \
  --images-dir data/raw_images \
  --masks-dir data/masks \
  --arch unet \
  --encoder timm-mobilenetv3_large_100 \
  --img-size 256 \
  --epochs 35 \
  --batch-size 16 \
  --out-dir outputs/segmentation \
  --export-litert
```

### Aşama 4 — Çoklu Görsel Özellik Sınıflandırıcısı (`EfficientNet-B0 Multi-Task` → LiteRT)
Tek karede 6 başlığı aynı anda tahmin eder (`base_color`, `coating_level`, `coating_color`, `texture`, `fissures`, `visible_lesions`):
```bash
python train_features_multitask.py \
  --manifest data/splits/train.jsonl \
  --val-manifest data/splits/val.jsonl \
  --images-dir data/cropped_tongues \
  --backbone efficientnet_b0 \
  --epochs 25 \
  --out-dir outputs/features \
  --export-litert
```

### Aşama 5 — Görüntü Kalite Kapısı (`MobileNetV3-Small` → LiteRT)
```bash
python train_quality_gate.py \
  --manifest data/splits/train.jsonl \
  --val-manifest data/splits/val.jsonl \
  --images-dir data/raw_images \
  --epochs 20 \
  --out-dir outputs/quality \
  --export-litert
```

---

## 4. Export Edilen Modelleri Flutter Uygulamasına Bağlama

1. Üretilen `.tflite` dosyalarını doğrudan şu klasöre kopyalayın:
   - `assets/ai_models/tongue_segmentation.tflite`
   - `assets/ai_models/tongue_features.tflite`
   - `assets/ai_models/tongue_quality.tflite`
2. `assets/ai_models/model_manifest.json` içinde ilgili modelin `"installed": true` alanını güncelleyin.
3. Uygulama açılışında `LiteRtTongueModelRegistry.registerSegmentationBackend(...)` ile LiteRT interpreter backend'inizi kaydedin. `OrganIsolatorService`, `StructuralFeatureAnalyzer`, `ColorHealthAnalyzer` ve `HybridHealthAnalyzer` ek kod değişikliği olmadan otomatik olarak yeni sinir ağı maskesini kullanır ve `LiteRtTongueModelRegistry.postProcessProbabilityMask(...)` ile morfolojik açma/kapama + en büyük bileşen temizliğini uygular.
