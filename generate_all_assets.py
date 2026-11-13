import os
import shutil
from PIL import Image, ImageDraw, ImageFont, ImageFilter

W_PHONE = 1080
H_PHONE = 1920

PURPLE_TOP = (20, 7, 50)
PURPLE_BOT = (58, 24, 130)
WHITE = (255, 255, 255)
YELLOW = (255, 213, 0)
SUBTITLE_COLOR = (215, 205, 245)

FONT_BOLD = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"
FONT_REGULAR = "/System/Library/Fonts/Supplemental/Arial.ttf"

font_badge = ImageFont.truetype(FONT_BOLD, 28)
font_title = ImageFont.truetype(FONT_BOLD, 58)
font_sub = ImageFont.truetype(FONT_REGULAR, 34)

screenshots_data = [
    {
        "src": "/Users/user/.gemini/antigravity/brain/9b3d368b-7846-4aa3-89b9-06faf1706c6d/.user_uploaded/media_1791628229663.png",
        "badge": "MUGT ELTIP BERMEK",
        "title": "Tagamlary Çalt Sargyt Et",
        "sub": "Şäheriň iň lezzetli tagamlary gapyňyzda",
        "name": "01_home_screen.png"
    },
    {
        "src": "/Users/user/.gemini/antigravity/brain/9b3d368b-7846-4aa3-89b9-06faf1706c6d/.user_uploaded/media_1791632729947.png",
        "badge": "IŇ MEŞHUR RESTORANLAR",
        "title": "Baý Menýu we Amatly Bahalar",
        "sub": "Gyzgyn tagamlar, burgerler, pizzalar we kebaplar",
        "name": "02_restaurant_menu.png"
    },
    {
        "src": "/Users/user/.gemini/antigravity/brain/9b3d368b-7846-4aa3-89b9-06faf1706c6d/.user_uploaded/media_1791632787982.png",
        "badge": "45 MINUTDA GAPYŇYZDA",
        "title": "Bir Basmakda Sargyt Et",
        "sub": "Öz islegiňize görä goşmaçalary saýlaň",
        "name": "03_food_detail.png"
    },
    {
        "src": "/Users/user/.gemini/antigravity/brain/9b3d368b-7846-4aa3-89b9-06faf1706c6d/.user_uploaded/media_1791633597985.png",
        "badge": "GÖNI YZARLAMA",
        "title": "Sargytlaryňyzy Yzarlaň",
        "sub": "Tagamyňyz nirede we haçan gelýändigini görüň",
        "name": "04_orders_tracking.png"
    },
    {
        "src": "/Users/user/.gemini/antigravity/brain/9b3d368b-7846-4aa3-89b9-06faf1706c6d/.user_uploaded/media_1791633597983.png",
        "badge": "MÜŞDERI BAHALANDYRMASY",
        "title": "Hakyky Synlar we Baha Beriş",
        "sub": "Öz pikiriňizi paýlaşyň we beýleki synlary okaň",
        "name": "05_reviews_ratings.png"
    }
]

def create_framed_screenshot(item, out_path):
    # 1. Background gradient
    canvas = Image.new("RGBA", (W_PHONE, H_PHONE), PURPLE_TOP)
    draw = ImageDraw.Draw(canvas)
    for y in range(H_PHONE):
        ratio = y / float(H_PHONE)
        r = int(PURPLE_TOP[0] * (1 - ratio) + PURPLE_BOT[0] * ratio)
        g = int(PURPLE_TOP[1] * (1 - ratio) + PURPLE_BOT[1] * ratio)
        b = int(PURPLE_TOP[2] * (1 - ratio) + PURPLE_BOT[2] * ratio)
        draw.line([(0, y), (W_PHONE, y)], fill=(r, g, b, 255))
        
    # Subtle ambient lighting glow
    glow = Image.new("RGBA", (W_PHONE, H_PHONE), (0,0,0,0))
    g_draw = ImageDraw.Draw(glow)
    g_draw.ellipse([W_PHONE//2 - 350, 50, W_PHONE//2 + 350, 600], fill=(130, 70, 240, 60))
    glow = glow.filter(ImageFilter.GaussianBlur(80))
    canvas = Image.alpha_composite(canvas, glow)
    
    draw = ImageDraw.Draw(canvas)
    
    # Header texts (Centered)
    # Badge
    b_text = f"✨ {item['badge']} ✨"
    b_len = font_badge.getlength(b_text)
    bx = (W_PHONE - b_len - 40) // 2
    by = 90
    draw.rounded_rectangle([bx, by, bx + b_len + 40, by + 50], radius=25, fill=(255, 213, 0, 245))
    draw.text((bx + 20, by + 10), b_text, fill=(35, 12, 80), font=font_badge)
    
    # Title
    t_text = item["title"]
    t_len = font_title.getlength(t_text)
    tx = (W_PHONE - t_len) // 2
    draw.text((tx, 175), t_text, fill=WHITE, font=font_title)
    
    # Subtitle
    s_text = item["sub"]
    s_len = font_sub.getlength(s_text)
    sx = (W_PHONE - s_len) // 2
    draw.text((sx, 250), s_text, fill=SUBTITLE_COLOR, font=font_sub)
    
    # Load and scale app screenshot
    src_img = Image.open(item["src"]).convert("RGBA")
    
    # Device frame dimensions
    phone_w = 840
    # aspect ratio of screenshot: 473x1024 -> height = 840 * 1024 / 473 = 1818
    phone_h = int(src_img.height * (phone_w / src_img.width))
    scaled_img = src_img.resize((phone_w, phone_h), Image.Resampling.LANCZOS)
    
    phone_x = (W_PHONE - phone_w) // 2
    phone_y = 360  # start position
    
    # Drop shadow for phone mockup
    shadow = Image.new("RGBA", (phone_w + 80, phone_h + 80), (0,0,0,0))
    s_draw = ImageDraw.Draw(shadow)
    s_draw.rounded_rectangle([20, 20, phone_w + 60, phone_h + 60], radius=55, fill=(0, 0, 0, 160))
    shadow = shadow.filter(ImageFilter.GaussianBlur(30))
    canvas.paste(shadow, (phone_x - 40, phone_y - 20), shadow)
    
    # Device bezel / border
    bezel_thickness = 10
    bezel = Image.new("RGBA", (phone_w + bezel_thickness*2, phone_h + bezel_thickness*2), (0,0,0,0))
    b_draw = ImageDraw.Draw(bezel)
    b_draw.rounded_rectangle([0, 0, phone_w + bezel_thickness*2, phone_h + bezel_thickness*2], radius=54, fill=(28, 28, 35, 255), outline=(100, 100, 120, 200), width=3)
    canvas.paste(bezel, (phone_x - bezel_thickness, phone_y - bezel_thickness), bezel)
    
    # Screenshot with rounded corners
    corner_radius = 46
    mask = Image.new("L", (phone_w, phone_h), 0)
    m_draw = ImageDraw.Draw(mask)
    m_draw.rounded_rectangle([0, 0, phone_w, phone_h], radius=corner_radius, fill=255)
    
    canvas.paste(scaled_img, (phone_x, phone_y), mask)
    
    # Dynamic Island / Camera Notch on top of phone
    notch_w = 190
    notch_h = 34
    notch_x = (W_PHONE - notch_w) // 2
    notch_y = phone_y + 16
    draw = ImageDraw.Draw(canvas)
    draw.rounded_rectangle([notch_x, notch_y, notch_x + notch_w, notch_y + notch_h], radius=17, fill=(10, 10, 15, 255))
    # camera lens dot
    draw.ellipse([notch_x + notch_w - 30, notch_y + 9, notch_x + notch_w - 14, notch_y + 25], fill=(22, 28, 48, 255))
    
    # Save as strictly RGB 24-bit (Google Play screenshot requirement: NO alpha channel)
    rgb_result = canvas.convert("RGB")
    rgb_result.save(out_path, format="PNG", optimize=True)
    print(f"Generated framed: {out_path}")

def create_clean_screenshot(item, out_path):
    # Scale screenshot to 1080 x 2336 (standard phone resolution)
    src_img = Image.open(item["src"]).convert("RGB")
    scaled = src_img.resize((1080, 2336), Image.Resampling.LANCZOS)
    scaled.save(out_path, format="PNG", optimize=True)
    print(f"Generated clean: {out_path}")

# Run generation
for item in screenshots_data:
    create_framed_screenshot(item, f"play_store_assets/framed_screenshots/{item['name']}")
    create_clean_screenshot(item, f"play_store_assets/clean_screenshots/{item['name']}")

# Copy App Icon 512x512
app_icon = Image.open("assets/images/app_logo.png").convert("RGBA")
app_icon = app_icon.resize((512, 512), Image.Resampling.LANCZOS)
app_icon.save("play_store_assets/app_icon_512x512.png", format="PNG")
print("App Icon saved: play_store_assets/app_icon_512x512.png (512x512)")

print("All Play Store graphics generated successfully!")
