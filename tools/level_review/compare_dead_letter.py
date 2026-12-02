"""Place actual gameplay frames beside original art and their earlier captures."""

from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont


PROJECT = Path(__file__).resolve().parents[2]
REVIEW = PROJECT / "review/level-1-2"
PAPER = "#e9dfc8"
INK = "#242520"
NOTES = "#55594e"
MILESTONES = (
    ("01-landfall.png", "Arrival"),
    ("04-sheltered-traversal.png", "Inland route"),
    ("09-bridge-traversal.png", "Service bridge"),
    ("12-far-bank-response.png", "Kit's answer"),
)


def font(size, display=False):
    family = (
        "/System/Library/Fonts/Supplemental/Georgia.ttf"
        if display
        else "/System/Library/Fonts/Helvetica.ttc"
    )
    try:
        return ImageFont.truetype(family, size)
    except OSError:
        return ImageFont.load_default(size=size)


def compose(path, title, columns, rows):
    width = 1440
    margin = 30
    gutter = 18
    cell_width = (width - 2 * margin - gutter) // 2
    frame_height = 414
    row_height = frame_height + 57
    sheet = Image.new("RGB", (width, 120 + len(rows) * row_height + 12), PAPER)
    draw = ImageDraw.Draw(sheet)
    draw.text((margin, 14), title, font=font(38, display=True), fill=INK)
    draw.line((margin, 67, width - margin, 67), fill=INK, width=2)
    for column, label in enumerate(columns):
        draw.text((margin + column * (cell_width + gutter), 82), label, font=font(22), fill=INK)
    for index, row in enumerate(rows):
        y = 120 + index * row_height
        for column, (file, caption) in enumerate(row):
            x = margin + column * (cell_width + gutter)
            with Image.open(file) as source:
                frame = source.convert("RGB")
            frame.thumbnail((cell_width, frame_height), Image.Resampling.LANCZOS)
            origin = (x + (cell_width - frame.width) // 2, y + (frame_height - frame.height) // 2)
            sheet.paste(frame, origin)
            draw.text((x, y + frame_height + 8), caption, font=font(18), fill=NOTES)
    sheet.save(path, quality=90, optimize=True)
    print(path)


def compare_gameplay(path, earlier_name, earlier, current_name, current):
    rows = [
        [(earlier / filename, label), (current / filename, label)]
        for filename, label in MILESTONES
    ]
    compose(path, "The Dead Letter Lift  /  Matched gameplay views", (earlier_name, current_name), rows)


def main(phase):
    current = REVIEW / phase / "covered"
    blockout = REVIEW / "blockout/covered"
    title = "Final gameplay" if phase == "final" else "First dressed gameplay" if phase == "round1" else phase
    output = REVIEW if phase == "final" else REVIEW / phase
    visual_pairs = [
        [
            (PROJECT / "art/ArtDirection/two-tone-low-poly-daytime.jpg", "ArtDirection  ·  Near timber and layered values"),
            (current / "01-landfall.png", "Landfall  ·  Near framing and the harbor beyond"),
        ],
        [
            (PROJECT / "docs/last-barrel-sailing-storyboard.png", "Rook sailing storyboard  ·  Water separates the silhouettes"),
            (current / "12-far-bank-response.png", "Dispatch  ·  The receiver across open water"),
        ],
    ]
    compose(output / "art-comparison.jpg", "The Dead Letter Lift  /  Visual references", ("Source artwork", title), visual_pairs)
    compare_gameplay(output / f"blockout-to-{phase}.jpg", "Playable blockout", blockout, title, current)
    first_dressed = REVIEW / "round1/covered"
    if phase == "final" and all((first_dressed / name).is_file() for name, _ in MILESTONES):
        compare_gameplay(output / "round1-to-final.jpg", "First dressed gameplay", first_dressed, title, current)


if __name__ == "__main__":
    phase = sys.argv[1] if len(sys.argv) == 2 else "final"
    if phase not in ("final", *(f"round{i}" for i in range(1, 6))):
        sys.exit("Usage: compare_dead_letter.py [round1..round5|final]")
    main(phase)
