import os
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import mm
from reportlab.lib import colors
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, HRFlowable
)
from reportlab.pdfgen import canvas

class NumberedCanvas(canvas.Canvas):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self._saved_page_states = []

    def showPage(self):
        self._saved_page_states.append(dict(self.__dict__))
        self._startPage()

    def save(self):
        num_pages = len(self._saved_page_states)
        for state in self._saved_page_states:
            self.__dict__.update(state)
            self.draw_page_number(num_pages)
            super().showPage()
        super().save()

    def draw_page_number(self, page_count):
        pass # Clean single page, no page number needed

def create_resume(output_path="Resul_Gulesenov_Resume.pdf"):
    # Page setup - A4 with 10mm margins for optimal 1-page fit
    doc = SimpleDocTemplate(
        output_path,
        pagesize=A4,
        leftMargin=11 * mm,
        rightMargin=11 * mm,
        topMargin=10 * mm,
        bottomMargin=10 * mm,
    )

    story = []
    
    # Colors
    c_primary = colors.HexColor("#2B0F6B")
    c_secondary = colors.HexColor("#43238A")
    c_dark = colors.HexColor("#1A202C")
    c_gray = colors.HexColor("#4A5568")
    c_line = colors.HexColor("#CBD5E0")
    
    # Styles
    styles = getSampleStyleSheet()
    
    name_style = ParagraphStyle(
        'Name',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=20,
        leading=22,
        textColor=c_primary,
        spaceAfter=2,
    )
    
    title_style = ParagraphStyle(
        'Title',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=10,
        leading=12,
        textColor=c_secondary,
        spaceAfter=3,
    )
    
    contact_style = ParagraphStyle(
        'Contact',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=8.2,
        leading=10.5,
        textColor=c_gray,
    )
    
    section_style = ParagraphStyle(
        'SectionHeading',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=9.5,
        leading=11,
        textColor=c_primary,
        spaceBefore=4,
        spaceAfter=2,
    )
    
    body_style = ParagraphStyle(
        'Body',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=8,
        leading=10.5,
        textColor=c_dark,
    )
    
    summary_style = ParagraphStyle(
        'Summary',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=8,
        leading=10.5,
        textColor=c_dark,
        alignment=4, # Justified
    )
    
    item_title_style = ParagraphStyle(
        'ItemTitle',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=8.5,
        leading=10.5,
        textColor=c_dark,
    )
    
    item_subtitle_style = ParagraphStyle(
        'ItemSubtitle',
        parent=styles['Normal'],
        fontName='Helvetica-Oblique',
        fontSize=7.8,
        leading=9.5,
        textColor=c_gray,
    )
    
    date_style = ParagraphStyle(
        'Date',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=8,
        leading=10.5,
        textColor=c_primary,
        alignment=2, # Right
    )
    
    bullet_style = ParagraphStyle(
        'Bullet',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=7.8,
        leading=10,
        textColor=c_dark,
        leftIndent=10,
        firstLineIndent=-10,
        spaceAfter=1.5,
    )
    
    skill_label_style = ParagraphStyle(
        'SkillLabel',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=8,
        leading=10,
        textColor=c_primary,
    )
    
    skill_val_style = ParagraphStyle(
        'SkillVal',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=8,
        leading=10,
        textColor=c_dark,
    )

    # --- HEADER ---
    header_table_data = [
        [
            Paragraph("<b>RESUL GULESENOV</b>", name_style),
            Paragraph("📍 Karabük, Turkey &nbsp;|&nbsp; 🌐 Available for Full Remote", date_style)
        ],
        [
            Paragraph("Flutter &amp; Full Stack Software Engineer (Mobile &amp; Backend)", title_style),
            Paragraph("📞 +90 552 859 57 45 &nbsp;|&nbsp; ✉️ resulgulesenow20@gmail.com", date_style)
        ],
        [
            Paragraph("<b>GitHub:</b> github.com/resulgulesenow20 &nbsp;•&nbsp; <b>Live Apps:</b> mugut-gelsin-com.web.app &nbsp;|&nbsp; mugut-restoran-flutter.web.app", contact_style),
            ""
        ]
    ]
    header_table = Table(header_table_data, colWidths=[120 * mm, 68 * mm])
    header_table.setStyle(TableStyle([
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('BOTTOMPADDING', (0,0), (-1,-1), 0.5),
        ('TOPPADDING', (0,0), (-1,-1), 0.5),
        ('LEFTPADDING', (0,0), (-1,-1), 0),
        ('RIGHTPADDING', (0,0), (-1,-1), 0),
        ('SPAN', (0,2), (1,2)),
    ]))
    story.append(header_table)
    story.append(Spacer(1, 2))
    story.append(HRFlowable(width="100%", thickness=1.5, color=c_primary, spaceBefore=1, spaceAfter=3))

    # --- PROFESSIONAL SUMMARY ---
    story.append(Paragraph("<b>PROFESSIONAL SUMMARY</b>", section_style))
    story.append(HRFlowable(width="100%", thickness=0.5, color=c_line, spaceBefore=1, spaceAfter=3))
    summary_text = (
        "Dynamic <b>Full Stack &amp; Mobile Software Engineer</b> with <b>3-4 years of hands-on experience</b> "
        "combining deep cross-platform application expertise in <b>Flutter &amp; Dart</b> with robust server-side proficiency "
        "in <b>Python, Node.js, and Firebase</b>. Proven track record architecting and deploying dual-sided production ecosystems "
        "(Mugt Gelsin &amp; Mugt Restaurant) serving real users. Leverages strong analytical problem-solving and business model comprehension "
        "from an Economics background, coupled with clean <b>Git/GitHub</b> collaborative workflows and modern <b>AI-assisted engineering</b> velocity. "
        "Committed to delivering scalable, high-performance architectures in global and regional <b>remote</b> engineering teams."
    )
    story.append(Paragraph(summary_text, summary_style))
    story.append(Spacer(1, 3))

    # --- TECHNICAL SKILLS ---
    story.append(Paragraph("<b>TECHNICAL SKILLS</b>", section_style))
    story.append(HRFlowable(width="100%", thickness=0.5, color=c_line, spaceBefore=1, spaceAfter=3))
    
    skills_data = [
        [
            Paragraph("<b>Languages:</b>", skill_label_style),
            Paragraph("Dart, Python, JavaScript (ES6+), Node.js, SQL, HTML5/CSS3", skill_val_style)
        ],
        [
            Paragraph("<b>Mobile &amp; Web:</b>", skill_label_style),
            Paragraph("Flutter (iOS, Android, Web), Responsive UI/UX, Provider State Management, Custom Animations, Material 3", skill_val_style)
        ],
        [
            Paragraph("<b>Backend &amp; Cloud:</b>", skill_label_style),
            Paragraph("Node.js, Python (REST APIs &amp; Scripting), Firebase (Cloud Firestore, Phone OTP Auth, Storage, Hosting, Security Rules)", skill_val_style)
        ],
        [
            Paragraph("<b>Architecture &amp; Data:</b>", skill_label_style),
            Paragraph("RESTful API Architecture, Real-time Streams, JSON Serialization, Clean Code &amp; MVC/MVVM Patterns", skill_val_style)
        ],
        [
            Paragraph("<b>Tools &amp; Methods:</b>", skill_label_style),
            Paragraph("Git, GitHub, Firebase Hosting, VS Code, Flutter CLI, Postman, AI-Assisted Engineering, Asynchronous Collaboration", skill_val_style)
        ],
    ]
    skills_table = Table(skills_data, colWidths=[32 * mm, 156 * mm])
    skills_table.setStyle(TableStyle([
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('BOTTOMPADDING', (0,0), (-1,-1), 0.5),
        ('TOPPADDING', (0,0), (-1,-1), 0.5),
        ('LEFTPADDING', (0,0), (-1,-1), 0),
        ('RIGHTPADDING', (0,0), (-1,-1), 0),
    ]))
    story.append(skills_table)
    story.append(Spacer(1, 3))

    # --- FEATURED PROJECTS & ENGINEERING EXPERIENCE ---
    story.append(Paragraph("<b>FEATURED PROJECTS &amp; ENGINEERING EXPERIENCE</b>", section_style))
    story.append(HRFlowable(width="100%", thickness=0.5, color=c_line, spaceBefore=1, spaceAfter=3))

    # Project 1: Mugt Gelsin
    p1_header = Table([
        [
            Paragraph("<b>Mugt Gelsin – Multi-Language Food &amp; Grocery Delivery Platform</b>", item_title_style),
            Paragraph("2024 – Present", date_style)
        ],
        [
            Paragraph("Lead Developer &amp; System Architect &nbsp;|&nbsp; Flutter, Dart, Firebase &nbsp;|&nbsp; Production Web &amp; Mobile", item_subtitle_style),
            Paragraph("Live: mugut-gelsin-com.web.app", ParagraphStyle('SubLive', parent=item_subtitle_style, alignment=2, textColor=c_primary))
        ]
    ], colWidths=[130 * mm, 58 * mm])
    p1_header.setStyle(TableStyle([
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('BOTTOMPADDING', (0,0), (-1,-1), 0.5),
        ('TOPPADDING', (0,0), (-1,-1), 0.5),
        ('LEFTPADDING', (0,0), (-1,-1), 0),
        ('RIGHTPADDING', (0,0), (-1,-1), 0),
    ]))
    story.append(p1_header)
    story.append(Spacer(1, 1))
    story.append(Paragraph("• Architected, developed, and deployed an end-to-end commercial food delivery PWA/web platform on Firebase Hosting.", bullet_style))
    story.append(Paragraph("• <b>Authentication &amp; Security:</b> Devised seamless guest checkout transitioning to SMS OTP verification (+993 &amp; +90 formats) with zero abandonment.", bullet_style))
    story.append(Paragraph("• <b>Trilingual Architecture:</b> Implemented dynamic language engine (Turkmen, Turkish, Russian) with instant locale switching and zero page reload.", bullet_style))
    story.append(Paragraph("• <b>State &amp; Cart Performance:</b> Optimized real-time cart calculations, minimum order thresholds, and active order tracking using Provider.", bullet_style))
    story.append(Spacer(1, 2.5))

    # Project 2: Mugt Restaurant Portal
    p2_header = Table([
        [
            Paragraph("<b>Mugt Restaurant &amp; Courier Management Portal</b>", item_title_style),
            Paragraph("2024 – Present", date_style)
        ],
        [
            Paragraph("Frontend &amp; Integration Engineer &nbsp;|&nbsp; Flutter Web &amp; Firebase", item_subtitle_style),
            Paragraph("Live: mugut-restoran-flutter.web.app", ParagraphStyle('SubLive2', parent=item_subtitle_style, alignment=2, textColor=c_primary))
        ]
    ], colWidths=[130 * mm, 58 * mm])
    p2_header.setStyle(TableStyle([
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('BOTTOMPADDING', (0,0), (-1,-1), 0.5),
        ('TOPPADDING', (0,0), (-1,-1), 0.5),
        ('LEFTPADDING', (0,0), (-1,-1), 0),
        ('RIGHTPADDING', (0,0), (-1,-1), 0),
    ]))
    story.append(p2_header)
    story.append(Spacer(1, 1))
    story.append(Paragraph("• Designed and shipped a merchant dashboard for restaurant partners to manage live orders, menu catalog, pricing, and campaign promotions.", bullet_style))
    story.append(Paragraph("• <b>Real-time Dispatch:</b> Integrated Cloud Firestore stream listeners enabling instant visual order reception for kitchen preparation lines.", bullet_style))
    story.append(Spacer(1, 2.5))

    # Project 3: Freelance Software Engineer
    p3_header = Table([
        [
            Paragraph("<b>Independent / Freelance Software Engineer (Mobile &amp; Full Stack)</b>", item_title_style),
            Paragraph("2022 – 2024", date_style)
        ],
        [
            Paragraph("Mobile &amp; Web Application Engineering &nbsp;|&nbsp; Flutter, Dart, Python, REST APIs, Firebase", item_subtitle_style),
            ""
        ]
    ], colWidths=[140 * mm, 48 * mm])
    p3_header.setStyle(TableStyle([
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('BOTTOMPADDING', (0,0), (-1,-1), 0.5),
        ('TOPPADDING', (0,0), (-1,-1), 0.5),
        ('LEFTPADDING', (0,0), (-1,-1), 0),
        ('RIGHTPADDING', (0,0), (-1,-1), 0),
    ]))
    story.append(p3_header)
    story.append(Spacer(1, 1))
    story.append(Paragraph("• Engineered bespoke mobile applications and backend integrations using Flutter, Dart, and Python for freelance client specifications.", bullet_style))
    story.append(Paragraph("• <b>Core Competence:</b> Built strong mastery in asynchronous data streams, clean architecture modularity, and cross-platform UI responsiveness over 3+ years.", bullet_style))
    story.append(Spacer(1, 3))

    # --- EDUCATION ---
    story.append(Paragraph("<b>EDUCATION</b>", section_style))
    story.append(HRFlowable(width="100%", thickness=0.5, color=c_line, spaceBefore=1, spaceAfter=3))
    edu_table = Table([
        [
            Paragraph("<b>Karabük University</b> &nbsp;–&nbsp; Faculty of Economics", item_title_style),
            Paragraph("2021 – 2025 (Graduating Senior)", date_style)
        ],
        [
            Paragraph("Bachelor of Science in Economics &nbsp;•&nbsp; <i>Synthesizes quantitative modeling, economic optimization, and commercial business domain logic with software engineering.</i>", item_subtitle_style),
            ""
        ]
    ], colWidths=[140 * mm, 48 * mm])
    edu_table.setStyle(TableStyle([
        ('VALIGN', (0,0), (-1,-1), 'TOP'),
        ('BOTTOMPADDING', (0,0), (-1,-1), 0.5),
        ('TOPPADDING', (0,0), (-1,-1), 0.5),
        ('LEFTPADDING', (0,0), (-1,-1), 0),
        ('RIGHTPADDING', (0,0), (-1,-1), 0),
    ]))
    story.append(edu_table)
    story.append(Spacer(1, 3))

    # --- LANGUAGES ---
    story.append(Paragraph("<b>LANGUAGES</b>", section_style))
    story.append(HRFlowable(width="100%", thickness=0.5, color=c_line, spaceBefore=1, spaceAfter=3))
    lang_table = Table([
        [
            Paragraph("<b>Turkmen:</b> Native", body_style),
            Paragraph("<b>Turkish:</b> Fluent / Native-level (C2)", body_style),
            Paragraph("<b>Russian:</b> Full Professional (C1)", body_style),
            Paragraph("<b>English:</b> Professional Working / Tech (B2)", body_style),
        ]
    ], colWidths=[47 * mm, 47 * mm, 47 * mm, 47 * mm])
    lang_table.setStyle(TableStyle([
        ('VALIGN', (0,0), (-1,-1), 'MIDDLE'),
        ('BOTTOMPADDING', (0,0), (-1,-1), 0),
        ('TOPPADDING', (0,0), (-1,-1), 0),
        ('LEFTPADDING', (0,0), (-1,-1), 0),
        ('RIGHTPADDING', (0,0), (-1,-1), 0),
    ]))
    story.append(lang_table)

    # Build PDF
    doc.build(story)
    print(f"PDF successfully generated at: {output_path}")

if __name__ == "__main__":
    create_resume("Resul_Gulesenov_Resume.pdf")
