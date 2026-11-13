import os
import math
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUTPUT_DIR = "play_store_assets"
os.makedirs(OUTPUT_DIR, exist_ok=True)
os.makedirs(f"{OUTPUT_DIR}/framed_screenshots", exist_ok=True)
os.makedirs(f"{OUTPUT_DIR}/clean_screenshots", exist_ok=True)

# Colors
PURPLE_DARK = (31, 10, 71)       # #1F0A47
PURPLE_PRIMARY = (61, 27, 135)   # #3D1B87
PURPLE_LIGHT = (110, 58, 220)    # #6E3ADC
YELLOW_ACCENT = (255, 213, 0)    # #FFD500
TEXT_WHITE = (255, 255, 255)
TEXT_MUTED = (220, 210, 245)

# Fonts
FONT_BOLD_PATH = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"
FONT_REGULAR_PATH = "/System/Library/Fonts/Supplemental/Arial.ttf"

def get_font(path, size):
    try:
        return ImageFont.truetype(path, size)
    except:
        return ImageFont.load_default()

def draw_gradient_background(width, height, c_top, c_bottom):
    base = Image.new("RGB", (width, height), c_top)
    draw = ImageDraw.Draw(base)
    for y in range(height):
        ratio = y / float(height)
        r = int(c_top[0] * (1 - ratio) + c_bottom[0] * ratio)
        g = int(c_top[1] * (1 - ratio) + c_bottom[1] * ratio)
        b = int(c_top[2] * (1 - ratio) + c_bottom[2] * ratio)
        draw.line([(0, y), (width, y)], fill=(r, g, b))
    return base

print("Helper definitions loaded successfully.")
