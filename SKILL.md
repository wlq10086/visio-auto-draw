---
name: visio-auto-draw
description: 当 Codex 需要根据参考图片、截图、白板图、系统架构图、流程图、业务图或手绘白板，在 Microsoft Visio 中生成、复刻、讲解或录屏演示可编辑图表时使用。适用于把图像拆解为结构化 Visio plan、用 Visio COM 自动化生成 .vsdx、校验 plan、保留原图参考页、准备鼠标键盘可见录屏流程，以及交付可复用教程材料。
---

# Codex Visio 复刻流程

## 一次生成优先规则

后续复刻任务优先按下面规则执行，目标是尽量只启动一次 Visio：

- 默认交付只包含复刻图页面；不要把原图作为 Reference 页放进 `.vsdx`，除非用户明确要求保留原图参考页。
- 所有 `-PlanPath`、`-OutVsdx`、`-OutEmf` 在调用脚本前都使用绝对路径；不要把相对输出路径直接交给 Visio COM。
- 在启动 Visio 前先确认目标 `.vsdx` / `.emf` 没有被打开或锁定。如果被占用，先提示关闭文件或换新输出名，不要先绘制再保存。
- 需要嵌入图片时，先把图片复制到输出目录并使用 ASCII 文件名；原始中文、空格、特殊字符路径容易导致 Visio COM 导入失败。
- 先离线完成 plan 校验和明显的文本换行检查，再启动 Visio。页名、文案、颜色等小改动可先只改 JSON / 生成脚本，不必每次都重新生成 `.vsdx`。
- 如需多轮微调，优先使用稳定 `id` 配合 `-UpdateExisting`，不要改名或重建全部对象，除非结构发生大变化。

## 工作模式

先选择一种模式，并用一句话告诉用户：

- **先自动化**：把参考图拆成 JSON plan，校验 plan，再用脚本生成可编辑 `.vsdx`。
- **可见录屏**：只用 Visio 界面、鼠标和键盘操作。用户确认“已经开始录屏”之前，不要开始任何可见界面操作。
- **教程封装**：交付可复用流程、脚本、提示词、检查清单和示例输出结构。

## 快速流程

1. **收集输入**
   - 参考图路径或用户上传的图片。
   - 输出文件夹、文件名和复刻目标：结构复刻、视觉近似，或教学草稿。
   - 是否需要把原图作为独立参考页嵌入。

2. **检查环境**
   - 运行 `scripts/check_visio_environment.ps1`。
   - 需要实际生成 `.vsdx` 时，加 `-TryCom` 测试 Visio COM。
   - 只关闭本任务启动的 Visio 实例，不要关闭用户正在编辑的其他 Visio 文件。

3. **拆解参考图**
   - 简单图：直接记录画布尺寸、主要区域、重复模块、文字、箭线和配色。
   - 复杂图：先读 `references/decomposition_guide.md`，按区域表、文字表、连接表、样式表拆解。
   - 坐标采用参考图像素坐标，左上角为原点。默认比例：`100 px = 1 in`。

4. **构建和校验 plan**
   - 读 `references/plan_schema_and_qa.md` 获取字段定义和示例。
   - 优先使用可编辑基础图形，不要只粘贴整张截图。
   - 生成前必须运行 `scripts/validate_visio_plan.ps1 -PlanPath <plan.json>`。
   - plan 校验失败时先修 plan，不要直接启动 Visio COM。

5. **生成 Visio**
   - 运行 `scripts/create_visio_from_plan.ps1 -PlanPath <plan.json> -OutVsdx <out.vsdx>`。
   - 需要观察生成过程或录屏时才加 `-Visible`；可见模式默认保留 Visio 窗口。
   - 后台生成会在保存后自动关闭本脚本启动的 Visio；如果可见模式也要自动关闭，再加 `-CloseWhenDone`。
   - 如果是在修正已生成文件，运行时加 `-UpdateExisting`，并保持 plan 中已有图形的 `id` 不变。
   - 如果 plan 有 `referenceImage`，脚本会创建 `原图参考` 页并铺满参考图。

6. **人工检查**
   - 打开 `.vsdx` 检查第一页：页面比例、外框、主要分区、文字换行、箭头方向、图形是否超出画布。
   - 图标或字体不能精确复刻时，在交付说明里标明近似处理。

## 复刻准则

- 先匹配页面宽高比，再落位所有坐标。
- 先画大容器，再画重复模块，最后画文字、图标和箭线。
- 重复模块用坐标生成和复制对齐，不要逐个凭感觉拖动。
- 每个图形都写稳定 `id`；后续发现画错时只改对应 `id` 的坐标、文字或样式，再用 `-UpdateExisting` 增量修正。
- 系统边界优先用虚线，流程线优先用黑色箭头，除非参考图明显不同。
- 图标优先用可编辑近似图形；如果用户提供 SVG/PNG，再用 `image` 图形嵌入。
- 中文标签如果换行难看，优先缩短文字、放大框、降低字号，而不是硬挤。
- 不要依赖 emoji 或冷门符号做 Visio 标签，它们导出时容易变形或缺字。

## PowerShell 和 Visio 注意事项

- Windows PowerShell 5.1 可能会误读带中文的 UTF-8 脚本。推荐这样加载：

```powershell
$p = "C:/path/to/script.ps1"
$text = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
& ([scriptblock]::Create($text))
```

- Visio 刚启动时 COM 调用可能被拒绝。对 `New-Object -ComObject Visio.Application`、`Visible`、`Documents.Add`、`SaveAs` 等关键步骤使用等待和重试。
- 自动化烟测时默认后台运行；只有录屏或现场演示时才打开可见窗口。
- 同一个输出 `.vsdx` 同时只能有一个生成任务运行；脚本会用互斥锁阻止重复启动导致反复打开 Visio。
- 如果 Visio COM 反复出现 `RPC_E_CALL_REJECTED` 或普通 COM 异常，先关闭空白 Visio 窗口，等待 10 秒，重新运行环境检查；仍不稳定时切换到可见录屏模式。
- `visio.AlertResponse = 7` 可以减少保存时弹窗；设置失败时不要让主流程失败。

## 录屏操作顺序

1. 打开 Visio，新建空白绘图。
2. 设置页面大小，让宽高比匹配参考图。
3. 插入参考图到独立页，或临时放在锁定图层。
4. 绘制外框和主要分区线。
5. 绘制主要模块容器。
6. 复制、粘贴、对齐重复模块。
7. 绘制连接线和箭头。
8. 添加文字标签并调整字号。
9. 保存 `.vsdx`，展示最终可编辑结构。

## 交付物

普通图表任务建议交付：

- 可编辑 `.vsdx`。
- 如果使用自动化，附上 JSON plan。
- 简短说明复刻限制，尤其是图标、字体和复杂连接线。

教程分享任务建议交付：

- Skill 或流程文件夹。
- 环境检查脚本。
- 可复用 Visio 生成脚本。
- 一句别人可以直接复制的示例提示词。
- 可人工执行的检查清单。

## 内置资源

- `references/decomposition_guide.md`：复杂参考图拆解模板和复刻策略。
- `references/plan_schema_and_qa.md`：JSON plan 字段说明、支持图形和人工检查清单。
- `examples/sample-plan.json`：可复制修改的最小示例。
- `scripts/check_visio_environment.ps1`：检查 Visio、COM 启动和常见辅助工具。
- `scripts/validate_visio_plan.ps1`：离线校验 JSON plan，先于 Visio COM 执行。
- `scripts/create_visio_from_plan.ps1`：根据 JSON plan 创建 `.vsdx`，支持页面尺寸、基础图形、图片、折线、文本和可选参考页。
