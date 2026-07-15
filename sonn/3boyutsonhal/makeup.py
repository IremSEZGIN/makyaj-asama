import cv2
import numpy as np
try:
    import mediapipe as mp
    from mediapipe.python.solutions import face_mesh as mp_face_mesh
    face_mesh = mp_face_mesh.FaceMesh(static_image_mode=True, max_num_faces=1, refine_landmarks=True)
except Exception as e:
    print(f"UYARI: makeup.py içinde Mediapipe yuklenemedi: {e}")
    face_mesh = None

# ----------------- MARKER BÖLGELERİ -----------------

# Dudak (Ruj)
LIP_UPPER = [61, 185, 40, 39, 37, 0, 267, 269, 270, 409, 291, 308, 415, 310, 312, 13, 82, 81, 80, 191, 78]
LIP_LOWER = [61, 146, 91, 181, 84, 17, 314, 405, 321, 375, 291, 308, 324, 402, 317, 14, 87, 178, 88, 95, 78, 61]

# Yanak (Allık)
LEFT_BLUSH = [116, 117, 118, 119, 100, 47, 126, 205, 50, 280, 330, 215, 138, 135, 214] # Approx
RIGHT_BLUSH = [345, 346, 347, 348, 329, 277, 355, 425, 280, 500, 450, 435, 367, 364, 434] # Approx

# Göz Farı (Eyeshadow)
LEFT_EYESHADOW = [226, 247, 30, 29, 27, 28, 56, 190, 243, 173, 157, 158, 159, 160, 161, 246, 33, 130, 226]
RIGHT_EYESHADOW = [463, 414, 286, 258, 257, 259, 260, 467, 446, 359, 263, 466, 388, 387, 386, 385, 384, 398, 362, 463]

# ----------------- YARDIMCI FONKSİYONLAR -----------------

def hex_to_bgr(hex_code):
    """HEX (#RRGGBB) formatını OpenCV için (B, G, R) formatına dönüştür."""
    hex_code = hex_code.lstrip('#')
    if len(hex_code) == 6:
        r, g, b = tuple(int(hex_code[i:i+2], 16) for i in (0, 2, 4))
        return (b, g, r)
    return (0, 0, 0) # Hata durumu için siyah döndür

def read_landmarks(frame):
    """Verilen resimden (frame) yüz landmark noktalarını çıkar."""
    # MediaPipe BGR yerine RGB bekliyor
    rgb_frame = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
    results = face_mesh.process(rgb_frame)
    
    if not results.multi_face_landmarks:
        return None

    landmarks = results.multi_face_landmarks[0].landmark
    h, w, _ = frame.shape

    # Tüm koordinatları piksel bazına (integer) çevir
    return {i: (int(landmarks[i].x * w), int(landmarks[i].y * h)) for i in range(len(landmarks))}

def apply_makeup(frame, points, color_bgr, alpha=0.6, blur_size=(31, 31)):
    """
    Belirli yüz koordinatlarına (points) maskeyle transparan renk uygular.
    Doğal görünüm için alfa maskeleme ve pürüzsüzleştirme kullanılır.
    """
    if not points or len(points) < 3:
        return frame
        
    mask = np.zeros(frame.shape[:2], dtype=np.uint8)
    
    # Polygon içini 255 (beyaz) ile doldur
    cv2.fillPoly(mask, [np.array(points, np.int32)], 255)
    
    # Maske kenarlarını yumuşat
    if blur_size[0] > 0 and blur_size[1] > 0:
         mask = cv2.GaussianBlur(mask, blur_size, 0)
         
    # 0-255 arası maskeyi 0.0 - alpha aralığına çevir
    mask_float = mask.astype(float) / 255.0
    mask_float *= alpha
    mask_float = np.expand_dims(mask_float, axis=-1)
    
    # Hedef renk için tamamen aynı renkten oluşan boş bir resim (frame ile aynı boyutta)
    color_frame = np.empty_like(frame)
    color_frame[:] = color_bgr
    
    # Resimle hedef rengi maskenin oranına göre pürüzsüz şekilde kaynaştır
    result = frame * (1.0 - mask_float) + color_frame * mask_float
    return result.astype(np.uint8)

def apply_full_makeup(image_path, out_path, lip_hex=None, lip_alpha=0.6, 
                      blush_hex=None, blush_alpha=0.4, 
                      eye_hex=None, eye_alpha=0.4,
                      foundation_alpha=0.0):
    """
    Resim dosyasını yükler, istenilen makyaj türlerini uygular ve out_path'e kaydeder.
    """
    frame = cv2.imread(image_path)
    if frame is None:
        return False
        
    landmarks = read_landmarks(frame)
    if not landmarks:
        return False # Yüz bulunamadı
        
    # 1. Fondöten (Skin Smoothing / Enhancement)
    if foundation_alpha > 0:
        # Basit bir blur (pürüzsüzleştirme) ve aydınlatma yöntemi uygula
        smoothed = cv2.bilateralFilter(frame, 9, 75, 75)
        frame = cv2.addWeighted(frame, 1 - foundation_alpha, smoothed, foundation_alpha, 0)
        
    # 2. Göz Farı (Eyeshadow)
    if eye_hex:
        color_bgr = hex_to_bgr(eye_hex)
        left_points = [landmarks[i] for i in LEFT_EYESHADOW if i in landmarks]
        right_points = [landmarks[i] for i in RIGHT_EYESHADOW if i in landmarks]
        # Göz farı daha yoğun bulanıklaştırma gerektirir
        frame = apply_makeup(frame, left_points, color_bgr, eye_alpha, blur_size=(51, 51))
        frame = apply_makeup(frame, right_points, color_bgr, eye_alpha, blur_size=(51, 51))

    # 3. Yanaklar (Allık/Blush)
    if blush_hex:
        color_bgr = hex_to_bgr(blush_hex)
        h, w, _ = frame.shape
        
        blush_mask = np.zeros(frame.shape[:2], dtype=np.uint8)
        try:
             left_center = landmarks[205] 
             cv2.ellipse(blush_mask, left_center, (int(w*0.08), int(h*0.04)), 0, 0, 360, 255, -1)
             
             right_center = landmarks[425]
             cv2.ellipse(blush_mask, right_center, (int(w*0.08), int(h*0.04)), 0, 0, 360, 255, -1)
             
             blush_mask = cv2.GaussianBlur(blush_mask, (101, 101), 0)
             
             mask_float = (blush_mask.astype(float) / 255.0) * blush_alpha
             mask_float = np.expand_dims(mask_float, axis=-1)
             
             color_frame = np.empty_like(frame)
             color_frame[:] = color_bgr
             
             frame = frame * (1.0 - mask_float) + color_frame * mask_float
             frame = frame.astype(np.uint8)
        except KeyError:
             pass

    # 4. Dudaklar (Lipstick)
    if lip_hex:
        color_bgr = hex_to_bgr(lip_hex)
        upper_points = [landmarks[i] for i in LIP_UPPER if i in landmarks]
        lower_points = [landmarks[i] for i in LIP_LOWER if i in landmarks]
        # Dudak hatlarının daha iyi kaynaşması için (11, 11) blur
        frame = apply_makeup(frame, upper_points, color_bgr, lip_alpha, blur_size=(11, 11))
        frame = apply_makeup(frame, lower_points, color_bgr, lip_alpha, blur_size=(11, 11))
        
    # Sonucu kaydet
    cv2.imwrite(out_path, frame)
    return True
