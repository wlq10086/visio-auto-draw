import json
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "output"
OUT_DIR.mkdir(exist_ok=True)

PLAN = OUT_DIR / "ai_flow_architecture_replica.json"

BLUE = "RGB(18,101,235)"
BLUE_DARK = "RGB(10,78,210)"
CYAN = "RGB(22,184,202)"
CYAN_DARK = "RGB(0,155,178)"
LINE = "RGB(185,205,232)"
TEXT = "RGB(30,38,58)"
MUTED = "RGB(96,111,142)"
SOFT = "RGB(247,251,255)"
ICON = "RGB(18,104,238)"
ICON_LIGHT = "RGB(214,238,255)"

shapes = []


def style(**kw):
    return {k: v for k, v in kw.items() if v is not None}


def add(shape):
    shapes.append(shape)
    return shape


def rr(id_, x1, y1, x2, y2, text="", fill="RGB(255,255,255)", line=LINE, weight=1.0,
       rounding=0.08, font=12, bold=False, color=TEXT, dash=False, align=1, valign=1):
    return add({
        "id": id_,
        "type": "roundedRect",
        "x1": x1,
        "y1": y1,
        "x2": x2,
        "y2": y2,
        "text": text,
        "style": style(fill=fill, line=line, weight=weight, rounding=rounding,
                       fontFace="Microsoft YaHei", fontSize=font, bold=bold,
                       textColor=color, dash=dash, align=align, verticalAlign=valign)
    })


def rect(id_, x1, y1, x2, y2, text="", fill="RGB(255,255,255)", line=LINE, weight=1.0,
         font=12, bold=False, color=TEXT, dash=False, align=1, valign=1):
    return add({
        "id": id_,
        "type": "rect",
        "x1": x1,
        "y1": y1,
        "x2": x2,
        "y2": y2,
        "text": text,
        "style": style(fill=fill, line=line, weight=weight, fontFace="Microsoft YaHei",
                       fontSize=font, bold=bold, textColor=color, dash=dash,
                       align=align, verticalAlign=valign)
    })


def oval(id_, x1, y1, x2, y2, text="", fill=ICON_LIGHT, line=ICON, weight=1.5,
         font=10, bold=False, color=ICON):
    return add({
        "id": id_,
        "type": "oval",
        "x1": x1,
        "y1": y1,
        "x2": x2,
        "y2": y2,
        "text": text,
        "style": style(fill=fill, line=line, weight=weight, fontFace="Microsoft YaHei",
                       fontSize=font, bold=bold, textColor=color)
    })


def text(id_, x1, y1, x2, y2, value, font=12, bold=False, color=TEXT, align=1, valign=1):
    return add({
        "id": id_,
        "type": "text",
        "x1": x1,
        "y1": y1,
        "x2": x2,
        "y2": y2,
        "text": value,
        "style": style(fontFace="Microsoft YaHei", fontSize=font, bold=bold,
                       textColor=color, align=align, verticalAlign=valign)
    })


def line(id_, x1, y1, x2, y2, arrow="end", dash=False, weight=1.4, color=ICON):
    return add({
        "id": id_,
        "type": "line",
        "x1": x1,
        "y1": y1,
        "x2": x2,
        "y2": y2,
        "arrow": arrow,
        "style": style(line=color, weight=weight, dash=dash)
    })


def poly(id_, points, arrow="end", dash=False, weight=1.3, color=ICON):
    return add({
        "id": id_,
        "type": "polyline",
        "points": points,
        "arrow": arrow,
        "style": style(line=color, weight=weight, dash=dash)
    })


def cloud_icon(prefix, cx, cy, scale=1.0):
    oval(f"{prefix}_cloud_l", cx - 38 * scale, cy + 4 * scale, cx + 6 * scale, cy + 42 * scale, "", ICON_LIGHT, ICON, 1.2)
    oval(f"{prefix}_cloud_m", cx - 18 * scale, cy - 16 * scale, cx + 36 * scale, cy + 42 * scale, "", ICON_LIGHT, ICON, 1.2)
    oval(f"{prefix}_cloud_r", cx + 20 * scale, cy + 0 * scale, cx + 64 * scale, cy + 42 * scale, "", "RGB(97,165,255)", ICON, 1.2)
    line(f"{prefix}_cloud_base", cx - 40 * scale, cy + 36 * scale, cx + 62 * scale, cy + 36 * scale, "none", False, 1.3)


def server_icon(prefix, cx, cy):
    for i in range(3):
        rr(f"{prefix}_server_{i}", cx - 32, cy - 28 + i * 22, cx + 32, cy - 10 + i * 22,
           "", "RGB(30,116,230)", BLUE_DARK, 1.0, 0.03)
        oval(f"{prefix}_server_dot_{i}", cx + 15, cy - 22 + i * 22, cx + 23, cy - 14 + i * 22,
             "", "RGB(116,204,255)", "RGB(116,204,255)", 0.5)


def mini_icon(prefix, kind, x1, y1, x2, y2):
    cx = (x1 + x2) / 2
    cy = (y1 + y2) / 2
    if kind == "chat":
        rr(f"{prefix}_bubble", cx - 25, cy - 25, cx + 25, cy + 15, "", "RGB(41,112,236)", BLUE_DARK, 1.0, 0.06)
        for i in range(3):
            oval(f"{prefix}_dot_{i}", cx - 16 + i * 16, cy - 9, cx - 8 + i * 16, cy - 1, "", "RGB(219,237,255)", "RGB(219,237,255)", 0.5)
        poly(f"{prefix}_tail", [[cx - 10, cy + 15], [cx - 2, cy + 28], [cx + 8, cy + 15]], "none", False, 1.2)
    elif kind == "qa":
        oval(f"{prefix}_q", cx - 27, cy - 28, cx + 27, cy + 26, "?", "RGB(42,112,238)", BLUE_DARK, 1.0, 24, True, "RGB(255,255,255)")
        poly(f"{prefix}_q_tail", [[cx - 5, cy + 24], [cx + 8, cy + 34], [cx + 14, cy + 20]], "none", False, 1.2)
    elif kind == "doc":
        rr(f"{prefix}_doc", cx - 25, cy - 30, cx + 18, cy + 25, "", "RGB(43,117,238)", BLUE_DARK, 1.0, 0.04)
        for i in range(3):
            line(f"{prefix}_doc_line_{i}", cx - 15, cy - 18 + i * 12, cx + 8, cy - 18 + i * 12, "none", False, 1.2, "RGB(222,239,255)")
        line(f"{prefix}_pen", cx + 12, cy + 14, cx + 34, cy - 8, "none", False, 7.0, "RGB(24,144,255)")
    elif kind == "chart":
        rr(f"{prefix}_win", cx - 32, cy - 27, cx + 32, cy + 27, "", "RGB(232,246,255)", BLUE_DARK, 1.4, 0.03)
        for i, h in enumerate([18, 28, 38]):
            rect(f"{prefix}_bar_{i}", cx - 20 + i * 16, cy + 16 - h, cx - 9 + i * 16, cy + 16, "", "RGB(31,128,245)", "RGB(31,128,245)", 0.4)
        poly(f"{prefix}_trend", [[cx - 24, cy + 12], [cx - 8, cy - 4], [cx + 6, cy + 2], [cx + 24, cy - 18]], "none", False, 2.0)
    elif kind == "monitor":
        rr(f"{prefix}_mon", cx - 34, cy - 25, cx + 34, cy + 18, "", "RGB(244,251,255)", BLUE_DARK, 1.5, 0.03)
        for i in range(4):
            rr(f"{prefix}_grid_{i}", cx - 18 + (i % 2) * 22, cy - 14 + (i // 2) * 18,
               cx - 6 + (i % 2) * 22, cy - 2 + (i // 2) * 18, "", "RGB(108,190,255)", ICON, 0.8, 0.02)
        line(f"{prefix}_stand", cx, cy + 18, cx, cy + 32, "none", False, 1.8)
        line(f"{prefix}_base", cx - 18, cy + 32, cx + 18, cy + 32, "none", False, 1.8)
    elif kind == "brain":
        oval(f"{prefix}_brain", cx - 27, cy - 27, cx + 27, cy + 27, "", "RGB(30,116,230)", BLUE_DARK, 1.0)
        for i in range(6):
            line(f"{prefix}_nerve_{i}", cx, cy, cx - 22 + i * 9, cy - 22 + (i % 3) * 22, "none", False, 1.3, "RGB(218,244,255)")
            oval(f"{prefix}_node_{i}", cx - 25 + i * 9, cy - 25 + (i % 3) * 22, cx - 19 + i * 9, cy - 19 + (i % 3) * 22, "", "RGB(218,244,255)", "RGB(218,244,255)", 0.4)
    elif kind == "database":
        for i in range(3):
            rr(f"{prefix}_db_{i}", cx - 28, cy - 26 + i * 18, cx + 28, cy - 4 + i * 18, "", "RGB(45,134,238)", BLUE_DARK, 1.0, 0.08)
        oval(f"{prefix}_db_top", cx - 28, cy - 31, cx + 28, cy - 12, "", "RGB(96,202,255)", ICON, 1.0)
    elif kind == "network":
        pts = [(cx, cy - 26), (cx - 28, cy - 6), (cx - 20, cy + 25), (cx + 22, cy + 22), (cx + 30, cy - 8)]
        for i, a in enumerate(pts):
            for j, b in enumerate(pts):
                if j > i and (j - i) <= 2:
                    line(f"{prefix}_edge_{i}_{j}", a[0], a[1], b[0], b[1], "none", False, 1.0)
        for i, p in enumerate(pts):
            oval(f"{prefix}_node_{i}", p[0] - 5, p[1] - 5, p[0] + 5, p[1] + 5, "", ICON_LIGHT, ICON, 1.0)
    elif kind == "cube":
        rr(f"{prefix}_cube", cx - 25, cy - 18, cx + 25, cy + 28, "AI", "RGB(44,122,239)", BLUE_DARK, 1.0, 0.05, 12, True, "RGB(255,255,255)")
        line(f"{prefix}_antenna", cx, cy - 30, cx, cy - 18, "none", False, 1.5)
        for dx in [-32, 32]:
            line(f"{prefix}_arm_{dx}", cx, cy, cx + dx, cy - 18, "none", False, 1.2)
            oval(f"{prefix}_arm_dot_{dx}", cx + dx - 4, cy - 22, cx + dx + 4, cy - 14, "", ICON, ICON, 0.4)
    elif kind == "robot":
        rr(f"{prefix}_head", cx - 29, cy - 14, cx + 29, cy + 22, "", "RGB(230,247,255)", BLUE_DARK, 1.2, 0.12)
        oval(f"{prefix}_eye_l", cx - 15, cy - 3, cx - 7, cy + 5, "", ICON, ICON, 0.5)
        oval(f"{prefix}_eye_r", cx + 7, cy - 3, cx + 15, cy + 5, "", ICON, ICON, 0.5)
        line(f"{prefix}_ant", cx, cy - 25, cx, cy - 14, "none", False, 1.2)
        oval(f"{prefix}_ant_dot", cx - 4, cy - 30, cx + 4, cy - 22, "", ICON, ICON, 0.4)
    elif kind == "workflow":
        for i, (dx, dy) in enumerate([(-28, 12), (0, -20), (28, 12)]):
            rr(f"{prefix}_wf_{i}", cx + dx - 13, cy + dy - 10, cx + dx + 13, cy + dy + 10, "", "RGB(37,140,238)", BLUE_DARK, 1.0, 0.03)
        poly(f"{prefix}_wf_line", [[cx - 15, cy + 12], [cx, cy - 10], [cx + 15, cy + 12]], "none", False, 1.4)
    elif kind == "folder":
        rr(f"{prefix}_folder", cx - 34, cy - 18, cx + 34, cy + 30, "", "RGB(34,134,242)", BLUE_DARK, 1.0, 0.05)
        rect(f"{prefix}_tab", cx - 25, cy - 28, cx + 4, cy - 14, "", "RGB(112,198,255)", BLUE_DARK, 0.8)
        for i in range(3):
            line(f"{prefix}_paper_{i}", cx - 12 + i * 8, cy - 25 + i * 3, cx + 22 + i * 5, cy - 15 + i * 3, "none", False, 1.0, "RGB(222,239,255)")
    elif kind == "laptop":
        rr(f"{prefix}_screen", cx - 36, cy - 28, cx + 36, cy + 16, "", "RGB(235,248,255)", BLUE_DARK, 1.2, 0.03)
        rect(f"{prefix}_base", cx - 44, cy + 16, cx + 44, cy + 28, "", "RGB(58,139,238)", BLUE_DARK, 1.0)
        poly(f"{prefix}_ui", [[cx - 20, cy + 2], [cx - 10, cy - 12], [cx + 5, cy - 4], [cx + 20, cy - 18]], "none", False, 1.5)
    elif kind == "storage":
        cloud_icon(prefix, cx - 18, cy - 8, 0.65)
        line(f"{prefix}_upload", cx, cy + 22, cx, cy - 8, "end", False, 4.0)
    elif kind == "queue":
        for i in range(5):
            rr(f"{prefix}_stack_{i}", cx - 36 + i * 7, cy - 25 + i * 3, cx - 6 + i * 7, cy + 21 + i * 3, "", "RGB(235,246,255)", LINE, 1.0, 0.04)
        rr(f"{prefix}_check", cx + 0, cy - 16, cx + 42, cy + 24, "✓", "RGB(31,118,236)", BLUE_DARK, 1.0, 0.05, 20, True, "RGB(255,255,255)")
    elif kind == "router":
        rr(f"{prefix}_router", cx - 35, cy + 2, cx + 35, cy + 24, "", "RGB(225,244,255)", BLUE_DARK, 1.2, 0.05)
        for dx in [-26, 0, 26]:
            line(f"{prefix}_ant_{dx}", cx + dx, cy + 2, cx + dx, cy - 22, "none", False, 1.2)
        for r in [14, 24, 34]:
            line(f"{prefix}_wifi_{r}", cx - r / 2, cy - 20 - r / 8, cx + r / 2, cy - 20 - r / 8, "none", False, 1.0)
    else:
        oval(f"{prefix}_generic", cx - 25, cy - 25, cx + 25, cy + 25, "", ICON_LIGHT, ICON, 1.2)


def card(prefix, x1, y1, x2, y2, label, icon_kind):
    rr(f"{prefix}_card", x1, y1, x2, y2, "", "RGB(255,255,255)", "RGB(218,228,242)", 1.0, 0.08)
    mini_icon(prefix, icon_kind, x1 + 18, y1 + 12, x2 - 18, y1 + 82)
    text(f"{prefix}_label", x1 + 6, y2 - 34, x2 - 6, y2 - 6, label, 13, False, TEXT)


def layer_label(idx, y1, y2, title, fill):
    rr(f"layer_{idx}_label", 276, y1, 404, y2, "", fill, fill, 0.8, 0.03)
    font = 17 if idx in (1, 2, 3, 4) else 18
    text(f"layer_{idx}_label_text", 286, y1 + 12, 398, y2 - 12, title, font, True, "RGB(255,255,255)")
    poly(f"layer_{idx}_notch", [[404, y1], [404, y2], [434, y1]], "none", False, 1.0, fill)


# Background and main rows
rr("main_backplane", 405, 51, 1224, 202, "", "RGB(255,255,255)", LINE, 1.0, 0.10)
for i, (y1, y2) in enumerate([(236, 386), (424, 574), (615, 764), (807, 958)], start=1):
    rr(f"main_row_back_{i}", 405, y1, 1224, y2, "", "RGB(255,255,255)", "RGB(219,230,244)", 1.0, 0.10)

layer_label(5, 42, 192, "第 5 层\n应用层", BLUE)
layer_label(4, 228, 378, "第 4 层\nAI 能力层", BLUE)
layer_label(3, 421, 570, "第 3 层\n平台与存储层", "RGB(28,183,207)")
layer_label(2, 611, 760, "第 2 层\n数据接入\n与处理层", "RGB(28,190,203)")
layer_label(1, 801, 952, "第 1 层\n数据来源层", "RGB(8,181,168)")

# Cards
for i, (label, kind) in enumerate([
    ("智能客服", "chat"), ("知识问答", "qa"), ("内容生成", "doc"),
    ("数据分析助手", "chart"), ("企业办公助手", "monitor")
]):
    card(f"app_{i}", 435 + i * 160, 70, 560 + i * 160, 184, label, kind)

for i, (label, kind) in enumerate([
    ("大模型", "brain"), ("知识库 RAG", "database"), ("模型训练", "network"),
    ("模型推理", "cube"), ("智能体 Agent", "robot"), ("工作流编排", "workflow")
]):
    card(f"ai_{i}", 420 + i * 132, 250, 535 + i * 132, 370, label, kind)

for i, (label, kind) in enumerate([
    ("对象存储", "storage"), ("关系型数据库", "database"), ("向量数据库", "network"),
    ("缓存", "cube"), ("服务器集群", "server")
]):
    card(f"platform_{i}", 430 + i * 154, 438, 565 + i * 154, 558, label, kind)
server_icon("platform_4_server_icon", 1092, 490)

for i, (label, kind) in enumerate([
    ("API 接入", "storage"), ("ETL / 数据清洗", "router"),
    ("消息队列", "queue"), ("向量化处理", "cube")
]):
    card(f"process_{i}", 430 + i * 203, 626, 590 + i * 203, 748, label, kind)
for i in range(3):
    line(f"process_flow_{i}", 593 + i * 203, 686, 626 + i * 203, 686, "end", False, 2.0)

for i, (label, kind) in enumerate([
    ("企业业务系统", "laptop"), ("ERP / CRM", "laptop"), ("文档知识库", "folder"),
    ("日志数据", "server"), ("IoT 设备", "router")
]):
    card(f"source_{i}", 430 + i * 154, 820, 565 + i * 154, 944, label, kind)
server_icon("source_3_server_icon", 940, 870)

# Center vertical data flow
line("flow_1_to_2", 745, 806, 745, 765, "end", False, 4.0)
line("flow_2_to_3", 745, 614, 745, 575, "end", False, 4.0)
line("flow_3_to_4", 745, 423, 745, 386, "end", False, 4.0)
line("flow_4_to_5", 745, 235, 745, 202, "end", False, 4.0)

# Source-to-process dotted support
for x in [500, 655, 1113]:
    poly(f"source_support_{x}", [[x, 807], [x, 786], [x, 786]], "end", True, 1.3)

# Left cloud infrastructure panel
rr("left_panel", 25, 114, 205, 975, "", "RGB(255,255,255)", "RGB(200,216,237)", 1.0, 0.10)
rr("left_header", 38, 114, 202, 161, "云基础设施", BLUE, BLUE, 1.0, 0.08, 16, True, "RGB(255,255,255)")
cloud_icon("private_cloud", 115, 230, 0.95)
text("private_cloud_title", 68, 323, 165, 350, "私有云", 16, True)
text("private_cloud_sub", 58, 352, 174, 405, "安全可控\n资源隔离", 12, False, MUTED)
line("left_sep_1", 45, 425, 185, 425, "none", False, 0.8, "RGB(226,232,242)")
cloud_icon("public_cloud", 113, 475, 0.88)
oval("public_cloud_globe", 80, 507, 129, 556, "", "RGB(238,249,255)", ICON, 1.2)
line("public_globe_h", 82, 531, 128, 531, "none", False, 1.0)
line("public_globe_v", 104, 510, 104, 554, "none", False, 1.0)
text("public_cloud_title", 70, 570, 163, 598, "公有云", 16, True)
text("public_cloud_sub", 55, 600, 180, 650, "弹性伸缩\n按需使用", 12, False, MUTED)
line("left_sep_2", 45, 670, 185, 670, "none", False, 0.8, "RGB(226,232,242)")
rr("gpu_body", 65, 720, 160, 785, "", "RGB(210,238,255)", BLUE_DARK, 1.1, 0.06)
oval("gpu_fan_l", 84, 735, 118, 769, "", "RGB(58,128,232)", BLUE_DARK, 1.0)
oval("gpu_fan_r", 123, 735, 157, 769, "", "RGB(58,128,232)", BLUE_DARK, 1.0)
rect("gpu_slot", 55, 765, 166, 780, "", "RGB(41,104,210)", BLUE_DARK, 1.0)
text("gpu_title", 47, 820, 185, 848, "GPU 计算资源", 15, True)
text("gpu_sub", 55, 852, 180, 902, "高性能计算\n模型训练加速", 12, False, MUTED)

# Right security panel
rr("right_panel", 1292, 114, 1468, 975, "", "RGB(255,255,255)", "RGB(200,216,237)", 1.0, 0.10)
rr("right_header", 1297, 113, 1458, 160, "安全与运维", BLUE, BLUE, 1.0, 0.08, 16, True, "RGB(255,255,255)")

def right_item(prefix, y, title, sub, kind):
    if kind == "person":
        oval(f"{prefix}_head", 1356, y, 1388, y + 32, "", "RGB(58,128,238)", BLUE_DARK, 1.0)
        rr(f"{prefix}_body", 1339, y + 31, 1404, y + 69, "", "RGB(58,128,238)", BLUE_DARK, 1.0, 0.10)
        rr(f"{prefix}_shield", 1390, y + 28, 1432, y + 82, "", "RGB(231,246,255)", BLUE_DARK, 2.0, 0.10)
    elif kind == "shield":
        rr(f"{prefix}_shield", 1348, y, 1418, y + 72, "♢", "RGB(230,246,255)", BLUE_DARK, 2.0, 0.08, 18, True, ICON)
        rr(f"{prefix}_lock", 1372, y + 28, 1395, y + 49, "", "RGB(45,112,238)", BLUE_DARK, 1.0, 0.03)
    elif kind == "chart":
        mini_icon(prefix, "chart", 1320, y - 10, 1440, y + 80)
    else:
        oval(f"{prefix}_bell", 1355, y + 5, 1405, y + 58, "", "RGB(62,132,240)", BLUE_DARK, 1.0)
        rect(f"{prefix}_bell_base", 1350, y + 54, 1410, y + 66, "", "RGB(62,132,240)", BLUE_DARK, 1.0)
        line(f"{prefix}_sound", 1414, y + 28, 1427, y + 20, "none", False, 1.5)
        line(f"{prefix}_sound2", 1415, y + 42, 1429, y + 52, "none", False, 1.5)
    text(f"{prefix}_title", 1325, y + 92, 1438, y + 120, title, 15, True)
    text(f"{prefix}_sub", 1317, y + 121, 1445, y + 168, sub, 11, False, MUTED)


right_item("sec_perm", 195, "权限管理", "统一身份认证\n细粒度权限控制", "person")
right_item("sec_data", 410, "数据安全", "数据加密\n脱敏与防泄露", "shield")
right_item("sec_log", 625, "日志监控", "全链路监控\n可视化大盘", "chart")
right_item("sec_ops", 820, "告警运维", "智能告警\n运维自动化", "bell")

# Dashed side support rails and taps
poly("left_support_rail", [[265, 114], [232, 114], [232, 955], [267, 955]], "none", True, 1.2)
poly("right_support_rail", [[1230, 112], [1263, 112], [1263, 955], [1230, 955]], "none", True, 1.2)
for i, y in enumerate([114, 305, 490, 683, 875]):
    oval(f"left_dot_{i}", 260, y - 6, 272, y + 6, "", ICON, ICON, 0.5)
    oval(f"right_dot_{i}", 1224, y - 6, 1236, y + 6, "", ICON, ICON, 0.5)
    line(f"left_tap_{i}", 205, y + 190 if i == 0 else y, 260, y + 190 if i == 0 else y, "none", True, 1.2)
for i, y in enumerate([112, 305, 490, 683, 875]):
    line(f"right_tap_{i}", 1230, y, 1292, y, "none", True, 1.2)

# Legend
rr("legend_box", 386, 995, 1117, 1042, "", "RGB(255,255,255)", "RGB(210,224,243)", 1.0, 0.08)
line("legend_solid", 430, 1019, 500, 1019, "end", False, 1.8)
text("legend_solid_text", 512, 1004, 604, 1032, "数据流向", 12, False)
line("legend_dash", 655, 1019, 727, 1019, "end", True, 1.8)
text("legend_dash_text", 742, 1004, 835, 1032, "能力支撑", 12, False)
rr("legend_core", 908, 1008, 960, 1031, "", "RGB(178,218,250)", "RGB(178,218,250)", 0.5, 0.03)
text("legend_core_text", 985, 1004, 1090, 1032, "核心能力模块", 12, False)

plan = {
    "page": {
        "name": "流架构图复刻",
        "widthPx": 1491,
        "heightPx": 1055,
        "scalePxPerInch": 100
    },
    "shapes": shapes
}

PLAN.write_text(json.dumps(plan, ensure_ascii=False, indent=2), encoding="utf-8")
print(PLAN)
