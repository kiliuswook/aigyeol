"""새 캐릭터 앱 화면(raw/<lang>_0..4.png, 430x932 화면) 위에 문구를 얹어 앱스토어 스크린샷을 만든다.
아이폰 6.9" 1290x2796, 아이패드 13" 2064x2752. 화면: 홈, 기질 리포트, 양육자 비교, 형제 궁합, 오늘 미션.
(제목 화면은 '내 아이의 MBTI' 큰 글씨라 애플 2.3.8 때문에 뺐다)"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
F = "/home/user/aigyeol/app/assets/fonts"; CJK = "/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc"
FONT = {"ko": f"{F}/Gaegu-Bold.ttf", "en": f"{F}/Gaegu-Bold.ttf", "es": f"{F}/PatrickHand-Regular.ttf", "vi": f"{F}/PatrickHand-Regular.ttf", "ja": CJK, "zh": CJK, "zh-Hant": CJK}
CAP = {
 "ko": [("16가지 유형", "아이마다 다른 캐릭터"), ("전문기관 수준의", "정밀 리포트"), ("엄마와 아빠의 답을", "나란히 비교해요"), ("형제자매", "기질 궁합"), ("기질에 맞춘", "오늘의 미션")],
 "en": [("16 types", "A character for every child"), ("Detailed report", "At a professional level"), ("Compare answers", "From Mom and Dad"), ("Siblings", "Temperament match"), ("Daily missions", "Made for your child's temperament")],
 "ja": [("16タイプ", "子どもごとのキャラクター"), ("専門機関レベルの", "詳しいレポート"), ("ママとパパの回答を", "並べて比較"), ("きょうだいの", "気質の相性"), ("気質に合わせた", "今日のミッション")],
 "zh": [("16种类型", "每个孩子都有专属角色"), ("专业机构水准的", "详细报告"), ("妈妈和爸爸的回答", "并排对比"), ("兄弟姐妹的", "气质合拍度"), ("按气质定制的", "今日任务")],
 "zh-Hant": [("16種類型", "每個孩子都有專屬角色"), ("專業機構水準的", "詳細報告"), ("媽媽和爸爸的回答", "並排對比"), ("兄弟姊妹的", "氣質合拍度"), ("依氣質量身打造的", "今日任務")],
 "es": [("16 tipos", "Un personaje para cada peque"), ("Informe detallado", "De nivel profesional"), ("Compara respuestas", "De mamá y papá"), ("Hermanos", "Afinidad de temperamento"), ("Misiones diarias", "Según su temperamento")],
 "vi": [("16 loại", "Mỗi bé một nhân vật"), ("Báo cáo chi tiết", "Chuẩn chuyên gia"), ("So sánh câu trả lời", "Của bố và mẹ"), ("Anh chị em", "Hợp nhau thế nào"), ("Nhiệm vụ mỗi ngày", "Hợp khí chất của con")],
}
BG, INK, ACC, LINE = (251, 245, 234), (54, 64, 90), (45, 108, 152), (62, 70, 92)
def fit(d, t, p, s, mw):
    while True:
        f = ImageFont.truetype(p, s)
        if d.textlength(t, font=f) <= mw or s < 30: return f
        s -= 2
def make(lang, W, H, out):
    os.makedirs(out, exist_ok=True)
    k = W / 1080; top = int(H * 0.15); cjk = lang in ("ja", "zh", "zh-Hant")
    for i, (a, b) in enumerate(CAP[lang]):
        c = Image.new("RGB", (W, H), BG); d = ImageDraw.Draw(c)
        big = int((80 if cjk else 96) * k * (0.9 if W > 1500 else 1))
        fa = fit(d, a, FONT[lang], big, W * .9); fb = fit(d, b, FONT[lang], int(big * .72), W * .9)
        sw = 2 if cjk else 0
        d.text((W / 2, top * .38), a, font=fa, fill=INK, anchor="mm", stroke_width=sw, stroke_fill=INK)
        d.text((W / 2, top * .72), b, font=fb, fill=ACC, anchor="mm", stroke_width=sw // 2, stroke_fill=ACC)
        shot = Image.open(f"raw/{lang}_{i}.png").convert("RGB")
        h = H - top - int(H * .03); w = round(h * shot.width / shot.height)
        shot = shot.resize((w, h), Image.LANCZOS)
        r = int(48 * k); m = Image.new("L", (w, h), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, w - 1, h - 1), r, fill=255)
        x = (W - w) // 2; y = top; e = max(8, int(9 * k))
        d.rounded_rectangle((x - e, y - e, x + w + e - 1, y + h + e - 1), r + e, fill=LINE)
        c.paste(shot, (x, y), m)
        c.save(f"{out}/{i + 1}.jpg", quality=92)
if __name__ == "__main__":
    for l in CAP:
        make(l, 1290, 2796, f"iphone/{l}"); make(l, 2064, 2752, f"ipad/{l}")
