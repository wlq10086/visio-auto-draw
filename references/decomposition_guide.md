# Reference Diagram Decomposition Guide

Use this guide for complex screenshots, architecture diagrams, whiteboard diagrams, and business process maps.

## Step 1: Canvas

Record:

- Source image width and height in pixels.
- Target page orientation.
- Dominant background color.
- Whether exact visual matching or editable structural matching matters more.

## Step 2: Region Table

Create a compact region table before writing JSON:

| id | role | x1 | y1 | x2 | y2 | style notes |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| outer | system boundary | 20 | 90 | 1420 | 910 | dashed blue border |

Use regions for page-level frames, swimlanes, columns, zones, clusters, and repeated cards.

## Step 3: Text Table

Extract text into a table:

| id | text | x1 | y1 | x2 | y2 | importance | notes |
| --- | --- | ---: | ---: | ---: | ---: | --- | --- |
| title | 系统架构图 | 590 | 35 | 850 | 75 | high | bold teal |

Shorten labels only when required to avoid unreadable wrapping. Preserve domain terms and acronyms.

## Step 4: Connector Table

List connectors separately from nodes:

| id | from | to | route | arrow | notes |
| --- | --- | --- | --- | --- | --- |
| c-api | client | api | `[[300,250],[300,310],[430,310]]` | end | right-angle route |

Prefer `polyline` for right-angle paths. Use straight `line` only when the route is visually straight.

## Step 5: Style Tokens

Define reusable style notes even if the JSON inlines styles:

| token | fill | line | text | font | notes |
| --- | --- | --- | --- | --- | --- |
| boundary | white | blue dashed | dark gray | 8pt | system boundary |
| service | light cyan | cyan | teal | 8pt | service boxes |

This keeps repeated modules visually consistent.

## Step 6: Plan Construction Order

Build in this order:

1. Page and reference image.
2. Background blocks and major boundaries.
3. Swimlanes, columns, and repeated containers.
4. Main nodes.
5. Icons and small markers.
6. Text labels.
7. Lines and arrows.

Keep the JSON order aligned with visual stacking: earlier shapes are usually behind later shapes.

## Step 7: Ambiguity Notes

Before generation, list what is approximate:

- Font family unknown.
- Icons approximated with simple shapes.
- Dense text shortened.
- Decorative shadows or gradients omitted.
- Exact connector avoidance not guaranteed.

Include these notes in the final response when they affect user expectations.
