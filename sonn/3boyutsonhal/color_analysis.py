import cv2
import numpy as np
try:
    import mediapipe as mp
    from mediapipe.python.solutions import face_mesh as mp_face_mesh
    face_mesh = mp_face_mesh.FaceMesh(static_image_mode=True, max_num_faces=1, refine_landmarks=True)
except Exception as e:
    print(f"UYARI: color_analysis.py içinde Mediapipe yuklenemedi: {e}")
    face_mesh = None

import google.generativeai as genai
import os

# Define landmarks for skin, iris, lips
SKIN_LANDMARK = 10  # Tip of the nose (Genellikle iyi bir ten rengi referansıdır)
LEFT_IRIS = 468
RIGHT_IRIS = 473
LIPS = [61, 146, 91, 181, 84, 17, 314, 405, 321, 375, 291]

def bgr_to_hex(color):
    """BGR'den HEX'e çevirir"""
    return "#{:02x}{:02x}{:02x}".format(int(color[2]), int(color[1]), int(color[0]))

def extract_colors(image_path):
    """Fotoğraftaki yüzü analiz edip cilt, göz ve dudak renklerinin HEX kodlarını döndürür."""
    frame = cv2.imread(image_path)
    if frame is None:
        return None, None, None
        
    frame_rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
    results = face_mesh.process(frame_rgb)
    
    if not results.multi_face_landmarks:
        return None, None, None

    face_landmarks = results.multi_face_landmarks[0]
    h, w, _ = frame.shape

    # 1. Ten Rengi (Burun Ucundan)
    skin_point = face_landmarks.landmark[SKIN_LANDMARK]
    skin_x, skin_y = int(skin_point.x * w), int(skin_point.y * h)
    
    # Sadece bir piksel yerine 5x5'lik bir alanın ortalamasını alalım
    patch_size = 5
    y1, y2 = max(0, skin_y - patch_size), min(h, skin_y + patch_size)
    x1, x2 = max(0, skin_x - patch_size), min(w, skin_x + patch_size)
    skin_color_patch = frame[y1:y2, x1:x2]
    skin_color = cv2.mean(skin_color_patch)[:3]

    # 2. Göz (İris) Rengi
    iris_point = face_landmarks.landmark[LEFT_IRIS]
    iris_x, iris_y = int(iris_point.x * w), int(iris_point.y * h)
    iris_color = frame[iris_y, iris_x]

    # 3. Dudak Rengi (Ortalama)
    lip_points = np.array(
        [[int(face_landmarks.landmark[i].x * w), int(face_landmarks.landmark[i].y * h)] for i in LIPS], np.int32
    )
    mask = np.zeros(frame.shape[:2], dtype=np.uint8)
    cv2.fillPoly(mask, [lip_points], 255)
    mean_lip_color = cv2.mean(frame, mask=mask)[:3]

    # Renkleri HEX'e çevir
    skin_hex = bgr_to_hex(skin_color)
    iris_hex = bgr_to_hex(iris_color)
    lips_hex = bgr_to_hex(mean_lip_color)

    return skin_hex, iris_hex, lips_hex

def generate_color_analysis_text(skin_hex, iris_hex, lips_hex, gemini_api_key):
    """Google Gemini AI kullanarak kişisel renk ve makyaj analizi oluşturur."""
    genai.configure(api_key=gemini_api_key)
    # Gemini 1.5 Flash veya Pro modelini kullanabiliriz (hızlı yanıt için flash iyidir)
    model = genai.GenerativeModel('gemini-1.5-flash')
    
    prompt = (
        f"Sen profesyonel bir güzellik ve stil uzmanısın. Benden sana gelen yüz analiz verileri şunlar:\n"
        f"- Cilt Rengi: {skin_hex}\n"
        f"- Göz (İris) Rengi: {iris_hex}\n"
        f"- Dudak Rengi: {lips_hex}\n\n"
        f"1. Mevsimsel renk analizi teorisine göre bu renklerin hangi mevsime (Kış, Yaz, Sonbahar, İlkbahar vb.) ait olduğunu tahmin et.\n"
        f"2. Bu kişiye en çok yakışacak giyim renklerini (sıcak/soğuk alt tonuna göre) kısa maddelerle sırala.\n"
        f"3. En çok yakışacak makyaj tonlarını (Ruj, Allık ve Göz Farı renkleri olarak HEX kodlarıyla birlikte) öner.\n"
        f"Lütfen yanıtını tamamen Türkçe, sıcak ve açıklayıcı bir dille ver.\n"
    )

    try:
        response = model.generate_content(prompt)
        return response.text
    except Exception as e:
        return f"Yapay zeka analizi sırasında bir hata oluştu: {str(e)}"
