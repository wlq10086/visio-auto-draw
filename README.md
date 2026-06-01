# ViSiO 自动画图

![Codex Skill](https://img.shields.io/badge/Codex-Skill-00A6C8?style=for-the-badge)
![Microsoft Visio](https://img.shields.io/badge/Microsoft-Visio-3955A3?style=for-the-badge)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1+-2F74C0?style=for-the-badge)
![Windows](https://img.shields.io/badge/Windows-Required-0078D4?style=for-the-badge)
![JSON Plan](https://img.shields.io/badge/JSON-Plan-FFB000?style=for-the-badge)

一个用于把参考图、截图、架构图、流程图、业务图、白板草图复刻成可编辑 Microsoft Visio 文件的 AI 工作流 Skill。

它的目标不是生成一张不可编辑的截图，而是让 AI 先把图拆成结构化 JSON plan，再通过 Visio COM 自动化生成可编辑的 `.vsdx` 文件。后续发现画错时，也可以基于稳定 `id` 增量修改已有 Visio 文件。

## 项目速览

| 模块 | 作用 | 适合场景 |
| --- | --- | --- |
| 图像拆解 | 把参考图拆成区域、文字、连接线、样式、模块 | 架构图、流程图、业务图 |
| JSON plan | 用结构化数据描述 Visio 页面和图形 | 可复现、可校验、可增量修改 |
| plan 校验 | 在启动 Visio 前发现字段错误 | 减少 COM 自动化失败 |
| Visio 生成 | 用 PowerShell + Visio COM 生成 `.vsdx` | Windows + Microsoft Visio |
| 增量修正 | 根据图形 `id` 更新已有 Visio 文件 | AI 发现局部画错后修正 |
| 录屏友好 | 可用 `-Visible` 观察绘制过程 | 教程录屏、演示制作 |

## 工作流程

```mermaid
flowchart LR
    A["参考图 / 截图"] --> B["AI 拆解图形结构"]
    B --> C["生成 JSON plan"]
    C --> D["校验 plan"]
    D --> E["生成 .vsdx"]
    E --> F["人工检查"]
    F -->|"需要修正"| G["修改对应 id"]
    G --> H["-UpdateExisting 增量更新"]
    H --> F

    classDef input fill:#E8F4FF,stroke:#2F74C0,stroke-width:1px,color:#0F2F4F;
    classDef plan fill:#FFF4D6,stroke:#FFB000,stroke-width:1px,color:#4A3300;
    classDef visio fill:#EDEBFF,stroke:#6B5BD6,stroke-width:1px,color:#24185A;
    classDef fix fill:#E8F8EF,stroke:#22A06B,stroke-width:1px,color:#12402C;
    class A,B input;
    class C,D plan;
    class E,F visio;
    class G,H fix;
```

## 文件说明

| 文件 | 说明 |
| --- | --- |
| [`SKILL.md`](SKILL.md) | Codex Skill 主说明文件 |
| [`agents/openai.yaml`](agents/openai.yaml) | Skill 展示元数据 |
| [`references/decomposition_guide.md`](references/decomposition_guide.md) | 复杂参考图拆解指南 |
| [`references/plan_schema_and_qa.md`](references/plan_schema_and_qa.md) | JSON plan 格式、图形类型、样式字段和检查清单 |
| [`examples/sample-plan.json`](examples/sample-plan.json) | 可复制修改的最小示例 plan |
| [`scripts/check_visio_environment.ps1`](scripts/check_visio_environment.ps1) | 检查 Visio、COM 启动和辅助工具 |
| [`scripts/validate_visio_plan.ps1`](scripts/validate_visio_plan.ps1) | 不启动 Visio 的离线 plan 校验脚本 |
| [`scripts/create_visio_from_plan.ps1`](scripts/create_visio_from_plan.ps1) | 根据 JSON plan 生成或更新 `.vsdx` |

## 安装和使用

这个项目最推荐在 **Codex** 里使用。Codex 可以直接识别 Skill 文件夹，安装好以后，只要在对话里点名这个 Skill，就能按流程拆图、写 plan、生成 Visio。

### Codex

最简单的安装方式：

1. 下载或克隆本仓库。
2. 打开你的用户目录：`C:\Users\你的用户名\.codex\skills`
3. 如果没有 `skills` 文件夹，就手动新建一个。
4. 把整个 `visio-auto-draw` 文件夹放进去。
5. 重启 Codex。

安装完成后的目录大概是这样：

```powershell
C:\Users\你的用户名\.codex\skills\visio-auto-draw
```

然后在 Codex 里这样说：

```text
使用 $visio-auto-draw，把这张参考图拆解成结构化 plan，并生成可编辑 Visio 文件。
```

如果你更习惯用命令复制，也可以在本仓库所在目录运行：

```powershell
Copy-Item -Recurse -Force ".\visio-auto-draw" "$env:USERPROFILE\.codex\skills\"
```

> 小提示：如果复制后 Codex 没识别到，优先重启 Codex，再检查文件夹里是否能看到 `SKILL.md`。

### 其他 AI 工具怎么用

Claude Code、Cursor、Windsurf、ChatGPT 这类工具通常不能“安装 Codex Skill”。它们的用法更像是：把这个仓库当成一套说明书和脚本工具包，让 AI 先读 `SKILL.md`，再按里面的流程做事。

最简单的通用方法：

1. 把本仓库放进你的项目目录。
2. 让 AI 先阅读 `SKILL.md`。
3. 复杂图让 AI 再看 `references/decomposition_guide.md`。
4. 写 JSON plan 时让 AI 参考 `references/plan_schema_and_qa.md`。
5. 最后在 Windows 本地运行 `scripts/` 里的 PowerShell 脚本生成 Visio。

### Claude Code

示例提示词：

```text
请先阅读 ./visio-auto-draw/SKILL.md，然后按照这个流程把我的参考图复刻成可编辑 Visio 文件。
```

### Cursor

推荐把本仓库加入 Cursor 工作区，然后在任务开始时这样说：

```text
请使用 visio-auto-draw/SKILL.md 中的流程。先创建并校验 JSON plan，再生成 Visio 文件。
```

如果经常使用，也可以把 `SKILL.md` 的核心要求复制到 Cursor Rules。

### Windsurf

把本仓库加入 workspace，然后告诉 Windsurf：

```text
请按照 visio-auto-draw/SKILL.md 的流程执行。复杂图拆解时参考 references/decomposition_guide.md。
```

### ChatGPT 或自定义 GPT

如果你的 ChatGPT 支持上传文件：

1. 上传 `SKILL.md`。
2. 上传 `references/` 目录里的两个说明文件。
3. 上传 `examples/sample-plan.json` 作为格式示例。
4. 把 `scripts/` 文件夹留在本地 Windows 电脑上，生成 Visio 时在本地运行命令。

示例提示词：

```text
请按照我上传的 Visio 复刻流程，先为这张参考图创建 JSON plan，然后告诉我本地应该运行哪条 PowerShell 命令。
```

## 生成 Visio 的基本步骤

一般情况下，你不需要手写 JSON。你可以让 AI 按 `SKILL.md` 先帮你分析参考图，生成一个 JSON plan。拿到 plan 以后，再运行下面的命令。

### 1. 校验 JSON plan

先检查 plan 有没有字段写错：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/validate_visio_plan.ps1 -PlanPath examples/sample-plan.json
```

### 2. 生成 Visio 文件

校验没问题后，再生成 `.vsdx`：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/create_visio_from_plan.ps1 `
  -PlanPath examples/sample-plan.json `
  -OutVsdx output/example.vsdx
```

### 3. 可见模式生成

如果你想看着 Visio 一步步画出来，可以加 `-Visible`：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/create_visio_from_plan.ps1 `
  -PlanPath examples/sample-plan.json `
  -OutVsdx output/example.vsdx `
  -Visible
```

`-Visible` 模式默认会保留 Visio 窗口。只有在你希望保存后自动关闭 Visio 时，才需要额外加 `-CloseWhenDone`。

## 增量修改已有 Visio

如果 AI 发现第一次画出来有问题，不一定要从零重新生成。可以让它修改 JSON plan 里对应图形的坐标、文字或样式，然后用 `-UpdateExisting` 更新已有 `.vsdx`：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/create_visio_from_plan.ps1 `
  -PlanPath examples/sample-plan.json `
  -OutVsdx output/example.vsdx `
  -UpdateExisting `
  -Visible
```

增量修改依赖 JSON plan 中每个图形的 `id`。脚本会用这个 `id` 找到已有 Visio 图形并直接更新；找不到的图形才会新增。

如果 plan 中删除了某些图形，而你也想从 Visio 文件里删除它们，可以额外加 `-DeleteMissing`：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/create_visio_from_plan.ps1 `
  -PlanPath examples/sample-plan.json `
  -OutVsdx output/example.vsdx `
  -UpdateExisting `
  -DeleteMissing
```

注意：旧版本脚本生成的 Visio 文件没有写入稳定图形名称，可能无法直接按 `id` 增量修改。建议先用新版脚本完整生成一次，后续再用 `-UpdateExisting` 做局部修正。

## 运行要求

| 要求 | 说明 |
| --- | --- |
| Windows | Visio COM 自动化依赖 Windows 桌面环境 |
| Microsoft Visio | 必须可以在本地启动 Visio |
| PowerShell | 用于运行校验和生成脚本 |
| AI 工具 | 需要能读取 `SKILL.md` 和 `references/` 文件 |

## 适合与不适合

| 适合 | 不适合 |
| --- | --- |
| 系统架构图 | 像素级海报复刻 |
| 流程图、泳道图 | 强依赖复杂渐变和阴影的视觉稿 |
| 业务关系图 | 只需要一张静态图片的场景 |
| 白板草图整理 | 没有安装 Microsoft Visio 的环境 |
| 可编辑教学材料 | 需要完全保留所有品牌字体但未提供字体文件的场景 |

## 注意事项

本项目重点是“可编辑的结构化复刻”，更适合布局、分组、文字和连接线比像素级外观更重要的图表。

图标、字体、阴影、渐变和密集装饰细节可能会用可编辑 Visio 图形近似替代。如果需要完全一致的图标或品牌素材，请额外提供 SVG、PNG 或字体文件。

默认模式会从 JSON plan 重新生成完整 Visio 文件。如果要在已有文件上局部修正，请使用 `-UpdateExisting`。
