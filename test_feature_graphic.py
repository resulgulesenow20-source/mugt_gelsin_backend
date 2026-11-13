import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

PURPLE_DARK = (24, 8, 56)        # #180838
PURPLE_MID = (61, 27, 135)       # #3D1B87
PURPLE_ACCENT = (120, 60, 230)
YELLOW = (255, 213, 0)
WHITE = (255, 255, 255)

FONT_BOLD = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"
FONT_REGULAR = "/System/Library/Fonts/Supplemental/Arial.ttf"

def make_feature_graphic():
    W, H = 1024, 500
    canvas = Image.new("RGBA", (W, H), PURPLE_DARK)
    draw = ImageDraw.Draw(canvas)
    
    # Gradient background
    for x in range(W):
        ratio = x / float(W)
        r = int(PURPLE_DARK[0] * (1 - ratio) + PURPLE_MID[0] * ratio)
        g = int(PURPLE_DARK[1] * (1 - ratio) + PURPLE_MID[1] * ratio)
        b = int(PURPLE_DARK[2] * (1 - ratio) + PURPLE_MID[2] * ratio)
        draw.line([(x, 0), (x, H)], fill=(r, g, b, 255))
        
    # Glow circle on left-middle
    glow = Image.new("RGBA", (W, H), (0,0,0,0))
    glow_draw = ImageDraw.Draw(glow)
    glow_draw.ellipse([80, -50, 600, 470], fill=(90, 40, 190, 70))
    glow_draw.ellipse([650, 100, 1050, 500], fill=(255, 213, 0, 30))
    glow = glow.filter(ImageFilter.GaussianBlur(50))
    canvas = Image.alpha_composite(canvas, glow)
    
    # Load and place brand logo
    logo_brand = Image.open("assets/images/app_logo_brand.png").convert("RGBA")
    bbox = logo_brand.getbbox()
    if bbox:
        logo_brand = logo_brand.crop(bbox)
    
    # Scale brand logo
    logo_w = 420
    logo_h = int(logo_brand.height * (logo_w / logo_brand.width))
    logo_brand = logo_brand.resize((logo_w, logo_h), Image.Resampling.LANCZOS)
    canvas.paste(logo_brand, (70, 110), logo_brand)
    
    # Draw Text
    draw = ImageDraw.Draw(canvas)
    font_badge = ImageFont.truetype(FONT_BOLD, 20)
    font_title = ImageFont.truetype(FONT_BOLD, 42)
    font_sub = ImageFont.truetype(FONT_REGULAR, 24)
    
    # Top Tagline Badge
    badge_text = "⚡ TIZ WE AMATLY ÇAPAR"
    badge_w = 260
    badge_h = 36
    draw.rounded_rectangle([70, 60, 70 + badge_w, 60 + badge_h], radius=18, fill=(255, 213, 0, 240))
    draw.text((85, 68), badge_text, fill=(35, 12, 80), font=font_badge)
    
    # Slogan under logo
    draw.text((70, 130 + logo_h), "Mugt we Çalt Eltip Bermek!", fill=WHITE, font=font_title)
    draw.text((70, 190 + logo_h), "Şäheriň iň lezzetli tagamlary indi gapyňyzda.", fill=(220, 210, 245), font=font_sub)
    
    # Feature points / tags
    tags = ["🛵 Mugt Eltip Bermek", "⏱️ 45 Minutda", "🍔 100+ Tagamlar"]
    tag_x = 70
    tag_y = 240 + logo_h
    font_tag = ImageFont.truetype(FONT_BOLD, 19)
    for tag in tags:
        tw = int(font_tag.getlength(tag)) + 28
        draw.rounded_rectangle([tag_x, tag_y, tag_x + tw, tag_y + 36], radius=18, fill=(255, 255, 255, 35), outline=(255, 255, 255, 80))
        draw.text((tag_x + 14, tag_y + 8), tag, fill=WHITE, font=font_tag)
        tag_x += tw + 14
        
    # Right side: Add Phone / App preview or App Logo graphic
    app_icon = Image.open("assets/images/app_logo.png").convert("RGBA")
    icon_size = 280
    app_icon = app_icon.resize((icon_size, icon_size), Image.Resampling.LANCZOS)
    
    # Create stylish rounded card for app icon with shadow
    icon_card = Image.new("RGBA", (icon_size + 40, icon_size + 40), (0,0,0,0))
    card_draw = ImageDraw.Draw(icon_card)
    card_draw.rounded_rectangle([10, 10, icon_size + 30, icon_size + 30], radius=50, fill=(0, 0, 0, 90))
    icon_card = icon_card.filter(ImageFilter.GaussianBlur(15))
    canvas.paste(icon_card, (670, 90), icon_card)
    
    # Create mask for rounded corners on icon
    mask = Image.new("L", (icon_size, icon_size), 0)
    mask_draw = ImageDraw.Draw(mask)
    mask_draw.rounded_rectangle([0, 0, icon_size, icon_size], radius=52, fill=255)
    
    # Border behind icon
    draw.rounded_rectangle([686, 106, 686 + icon_size + 8, 106 + icon_size + 8], radius=56, fill=(255, 213, 0))
    canvas.paste(app_icon, (690, 110), mask)
    
    # Save as strictly RGB 24-bit (Google Play rule: NO alpha channel)
    rgb_canvas = canvas.convert("RGB")
    out_path = "play_store_assets/feature_graphic_1024x500.png"
    rgb_canvas.save(out_path, format="PNG")
    print(f"Feature graphic generated: {out_path}, size={rgb_canvas.size}")

make_feature_graphic()
