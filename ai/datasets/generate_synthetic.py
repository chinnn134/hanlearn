"""Generate HanLearn's deterministic printed Simplified Chinese OCR dataset."""

from __future__ import annotations

import argparse
import csv
import hashlib
import io
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

DATASET_VERSION = "hanlearn-synthetic-v1"
FONT_SHA256 = "763146584cf0710223441356b4395e279021b0806c196614377a7a0174ae074a"
CONDITIONS = ("clear", "multiline", "low_contrast", "blur", "skew")
LINES = (
    "今天我们一起学习汉语",
    "请认真阅读下面的句子",
    "图书馆里有很多中文书",
    "老师正在讲解新的词语",
    "同学们每天按时完成作业",
    "春天的天气温暖又明亮",
    "早上喝水以后开始复习",
    "这个问题有两种解决方法",
    "我用手机记录学习进度",
    "周末我们去公园散步",
    "坚持练习可以提高水平",
    "请检查文字是否清楚完整",
    "他把重要内容写在本子上",
    "晚饭以后我复习生词",
    "明天上午有一节汉语课",
    "大家轮流朗读这段短文",
    "学习计划需要及时调整",
    "今天的练习已经完成",
    "她喜欢安静地阅读文章",
    "我们先理解意思再回答",
)


def _sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def _chinese_number(value: int) -> str:
    digits = "零一二三四五六七八九"
    if value < 10:
        return digits[value]
    if value < 20:
        return "十" + (digits[value % 10] if value % 10 else "")
    if value < 100:
        return digits[value // 10] + "十" + (digits[value % 10] if value % 10 else "")
    if value == 100:
        return "一百"
    if value < 200:
        tail = value - 100
        return "一百" + ("零" if tail < 10 else "") + _chinese_number(tail)
    return "二百"


def _text_lines(index: int, line_count: int) -> list[str]:
    first = f"第{_chinese_number(index + 1)}组汉字识别练习"
    return [first] + [
        LINES[(index * 3 + offset) % len(LINES)] for offset in range(line_count - 1)
    ]


def _line_count(condition: str, offset: int) -> int:
    if condition == "clear":
        return 1 + offset % 2
    if condition == "multiline":
        return 3 + offset % 2
    return 2 + offset % 2


def _render(
    index: int, condition: str, font_path: Path
) -> tuple[Image.Image, str, int, str, str, str]:
    rng = random.Random(20261122 + index)
    line_count = _line_count(condition, index % 40)
    lines = _text_lines(index, line_count)
    ground_truth = "\n".join(lines)
    background = (246, 244, 235) if condition == "low_contrast" else (255, 255, 255)
    foreground = (142, 136, 126) if condition == "low_contrast" else (20, 24, 28)
    image = Image.new("RGB", (800, 480), background)
    draw = ImageDraw.Draw(image)
    font_size = 48 if line_count <= 2 else 42
    font = ImageFont.truetype(str(font_path), font_size)
    spacing = 92 if line_count <= 3 else 82
    top = max(34, (480 - (line_count - 1) * spacing - font_size) // 2)
    for line_no, line in enumerate(lines):
        x = 48 + rng.randint(-5, 5)
        y = top + line_no * spacing
        draw.text((x, y), line, font=font, fill=foreground)

    lighting = "even"
    skew = "none"
    blur = "none"
    if condition == "low_contrast":
        overlay = Image.new("L", image.size)
        pixels = overlay.load()
        for y in range(image.height):
            value = int(205 + 35 * y / (image.height - 1))
            for x in range(image.width):
                pixels[x, y] = value
        pale = Image.new("RGB", image.size, (255, 250, 238))
        image = Image.composite(image, pale, overlay)
        image = ImageEnhance.Contrast(image).enhance(0.72)
        lighting = "vertical_gradient"
    elif condition == "blur":
        radius = 1.2 if index % 2 == 0 else 1.8
        image = image.filter(ImageFilter.GaussianBlur(radius=radius))
        blur = f"gaussian_{radius:.1f}"
    elif condition == "skew":
        angle = (-5, -3, 3, 5)[index % 4]
        image = image.rotate(
            angle, resample=Image.Resampling.BICUBIC, expand=False, fillcolor=background
        )
        skew = f"{angle}_degrees"
    return image, ground_truth, line_count, lighting, skew, blur


def generate(output_dir: Path, font_path: Path) -> None:
    font_bytes = font_path.read_bytes()
    actual_font_hash = _sha256(font_bytes)
    if actual_font_hash != FONT_SHA256:
        raise SystemExit(
            f"Unexpected font SHA-256: {actual_font_hash}. Expected {FONT_SHA256}."
        )

    images_dir = output_dir / "images"
    images_dir.mkdir(parents=True, exist_ok=True)
    manifest_rows: list[dict[str, object]] = []
    truth_rows: list[dict[str, str]] = []

    for index in range(200):
        condition = CONDITIONS[index // 40]
        condition_offset = index % 40
        split = "test" if condition_offset >= 32 else "dev"
        image_id = f"hls-{index + 1:04d}"
        image, truth, line_count, lighting, skew, blur = _render(
            index, condition, font_path
        )
        buffer = io.BytesIO()
        image.save(buffer, format="PNG", optimize=True)
        image_bytes = buffer.getvalue()
        relative_path = f"images/{image_id}.png"
        (output_dir / relative_path).write_bytes(image_bytes)
        manifest_rows.append(
            {
                "image_id": image_id,
                "path_or_private_ref": relative_path,
                "sha256": _sha256(image_bytes),
                "source_type": "self_generated",
                "creator": "HanLearn deterministic generator",
                "license_or_permission": "Project-generated; Noto Sans SC font under SIL OFL 1.1",
                "capture_date": "2026-11-22",
                "device": "Pillow synthetic renderer",
                "printed_simplified": "true",
                "condition": condition,
                "lighting": lighting,
                "skew": skew,
                "blur": blur,
                "line_count": line_count,
                "width": image.width,
                "height": image.height,
                "split": split,
                "ground_truth_ref": f"ground_truth.csv#{image_id}",
                "dataset_version": DATASET_VERSION,
                "font_sha256": actual_font_hash,
            }
        )
        truth_rows.append(
            {
                "image_id": image_id,
                "split": split,
                "ground_truth_raw": truth,
                "normalization_version": "nfc-whitespace-v1",
            }
        )

    manifest_fields = list(manifest_rows[0])
    with (output_dir / "manifest.csv").open(
        "w", newline="", encoding="utf-8"
    ) as handle:
        writer = csv.DictWriter(handle, fieldnames=manifest_fields)
        writer.writeheader()
        writer.writerows(manifest_rows)
    with (output_dir / "ground_truth.csv").open(
        "w", newline="", encoding="utf-8"
    ) as handle:
        writer = csv.DictWriter(handle, fieldnames=list(truth_rows[0]))
        writer.writeheader()
        writer.writerows(truth_rows)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--output", type=Path, default=Path(__file__).parent / "synthetic-v1"
    )
    parser.add_argument(
        "--font", type=Path, default=Path(r"C:\Windows\Fonts\NotoSansSC-VF.ttf")
    )
    args = parser.parse_args()
    generate(args.output.resolve(), args.font.resolve())


if __name__ == "__main__":
    main()
