# Visio JSON Plan Schema

Read this file before creating a JSON plan for `scripts/create_visio_from_plan.ps1`.

## Minimal Plan

```json
{
  "page": {
    "name": "系统架构复刻",
    "widthPx": 1440,
    "heightPx": 928,
    "scalePxPerInch": 100
  },
  "referenceImage": "C:/path/to/reference.jpg",
  "shapes": [
    {
      "id": "outer-boundary",
      "type": "roundedRect",
      "x1": 20,
      "y1": 90,
      "x2": 1420,
      "y2": 910,
      "text": "",
      "style": {
        "fill": "RGB(255,255,255)",
        "line": "RGB(88,103,150)",
        "weight": 1.4,
        "dash": true,
        "rounding": 0.08
      }
    },
    {
      "id": "title",
      "type": "text",
      "x1": 590,
      "y1": 35,
      "x2": 850,
      "y2": 75,
      "text": "系统架构图",
      "style": {
        "fontSize": 22,
        "fontFace": "Microsoft YaHei",
        "textColor": "RGB(0,153,188)",
        "bold": true
      }
    },
    {
      "id": "api-node",
      "type": "oval",
      "x1": 500,
      "y1": 220,
      "x2": 550,
      "y2": 270,
      "text": "API",
      "style": {
        "fill": "RGB(231,252,255)",
        "line": "RGB(35,188,211)",
        "fontSize": 8,
        "textColor": "RGB(34,139,155)"
      }
    },
    {
      "id": "api-arrow",
      "type": "polyline",
      "points": [[300, 250], [300, 310], [430, 310]],
      "arrow": "end",
      "style": {
        "weight": 1.2
      }
    }
  ]
}
```

## Page Fields

- `page.name`: Visio page name.
- `page.widthPx`, `page.heightPx`: Source image canvas size in pixels.
- `page.scalePxPerInch`: Pixel-to-inch conversion. Use `100` unless the page would become too small or too large.
- `referenceImage`: Optional local image path. When present and valid, the generator creates a second page named `原图参考`.

Coordinates use source-image pixels: top-left origin, x grows right, y grows down.

## Shape Types

- `rect`: Rectangle. Requires `x1`, `y1`, `x2`, `y2`.
- `roundedRect`: Rectangle with rounded corners. Requires rectangle coordinates. Set `style.rounding` in inches.
- `text`: Text box without fill or line. Requires rectangle coordinates.
- `oval`: Oval inside a bounding rectangle.
- `image`: Imported image. Requires rectangle coordinates and `path`.
- `line`: Straight line. Requires `x1`, `y1`, `x2`, `y2`.
- `polyline`: Multiple straight line segments. Requires `points`, with at least two `[x,y]` pairs.
- `group`: Logical grouping for repeated modules. Requires `children`; children use normal shape definitions. The generator draws children in order but does not create a native Visio group.

## Common Shape Fields

- `id`: Stable identifier for update-safe generation. Strongly recommended for every shape. Incremental update mode uses this value to find and modify existing Visio shapes.
- `type`: Required shape type.
- `text`: Optional label.
- `style`: Optional visual style object.
- `children`: Required only for `group`.

## Style Fields

- `fill`: Visio color formula, for example `RGB(255,255,255)`.
- `line`: Visio color formula for stroke.
- `weight`: Line weight in points.
- `dash`: Boolean. Uses a dashed stroke when true.
- `noFill`, `noLine`: Boolean.
- `rounding`: Rounded rectangle radius in inches.
- `fontSize`: Text size in points.
- `fontFace`: Font name, for example `Microsoft YaHei`.
- `textColor`: Visio color formula for text.
- `bold`, `italic`: Boolean.
- `align`: Horizontal alignment. Use `0` left, `1` center, `2` right.
- `verticalAlign`: Vertical alignment. Use `0` top, `1` middle, `2` bottom.
- `textMarginPx`: Approximate internal text margin in source pixels.

## Arrow Values

For `line` and `polyline`, `arrow` can be:

- `none`
- `begin`
- `end`
- `both`

## Planning Guidance

- Prefer fewer, larger containers first; then add repeated modules and connectors.
- Give every shape a stable `id`. Do not rename ids during correction unless the object is truly new.
- Keep text in separate `text` shapes when labels are easier to align independently.
- Use `group` for modules that repeat across the diagram, even though output is not a native Visio group.
- Use `image` only for logos or icons that cannot be represented by simple editable shapes.
- Keep all coordinates within `page.widthPx` and `page.heightPx`, except deliberate bleed.

## Incremental Update Mode

Use `scripts/create_visio_from_plan.ps1 -UpdateExisting` when a generated Visio file already exists and the plan only needs corrections.

Behavior:

- Opens the existing `-OutVsdx` file when it exists.
- Finds shapes by stable `id` and updates position, size, text, and style.
- Adds shapes whose ids do not exist yet.
- For `polyline`, each segment is named from the polyline id, for example `flow_seg_0`.
- Does not delete removed plan shapes unless `-DeleteMissing` is also provided.

Limitations:

- Existing files generated before id tagging may not update in place; regenerate once with the new script, then later corrections can be incremental.
- Changing a shape `type` may not perfectly convert the existing Visio shape. If type changes are extensive, regenerate from scratch.
- `image` updates reposition and resize the existing image. If the image file itself changes, delete the old image or use `-DeleteMissing` with a new id.

## Manual Check List

- Page ratio matches the reference image.
- Major containers align before small details are added.
- Chinese labels do not overflow or wrap awkwardly.
- Arrow directions match the reference.
- Dashed boundaries are visible but not heavier than content boxes.
- The `.vsdx` is made of editable shapes, not a single pasted bitmap.
- The reference image is on a separate page or otherwise clearly separated from the editable drawing.
