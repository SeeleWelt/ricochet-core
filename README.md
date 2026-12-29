# ricochet-core · 折光核心

从 H5 弹幕游戏《折光战线》（puff-isle，单人 + 2～8 人联机，含 Boss 讨伐、反弹对战、弹幕闯关）中抽出的**确定性模拟核心**，用 MoonBit 重写。只依赖标准库。

游戏本体是 TypeScript：客户端渲染、服务端权威模拟、Agent 代打都建立在同一套共享模拟代码上。本库把其中与渲染无关、决定胜负的部分——随机数、弹幕生成、碰撞与折光反射、固定步长推进——独立成 MoonBit 包，目标是让模拟核心可被 WASM（WebAssembly，网页汇编）客户端、服务端和回放校验工具共用同一份实现。

## 为什么强调确定性

联机对局里服务端只广播种子和输入，各客户端本地重放整局。前提是每端的随机序列和物理步进逐位一致：

- **Rng**：mulberry32，与游戏 TypeScript 版 `shared/src/util/rng.ts` 逐位对齐（测试里用原版 JS 算出的数值断言），同一种子在 MoonBit 和 TS 两端产出同一序列。
- **step_bullets**：固定 dt 步进（游戏为 30 tick/秒），纯函数式推进，入参不被修改。
- **emit_ring**：起始角由 Rng 决定，同一种子发射出同一环弹幕。

## 功能

| 模块 | 内容 |
| --- | --- |
| `vec.mbt` | Vec2 向量运算、角度构造、旋转、lerp/clamp |
| `rng.mbt` | mulberry32 确定性随机、next_int/range、Fisher-Yates 洗牌（随机阵型牌堆） |
| `bullet.mbt` | Bullet 与弹幕生成器：带缺口环形、扇形、螺旋、自机狙 |
| `physics.mbt` | 镜面折光反射、圆碰撞、线段扫掠检测（防高速子弹穿透）、圆形竞技场反弹、等质量弹性碰撞 |
| `sim.mbt` | 固定步长步进（Open 回收 / Bounce 折光两种边界）、12 关环形弹幕参数表、连续难度插值 |

弹幕参数口径与游戏一致：`speed` 像素/秒、`size` 子弹半径、`beads` 每环弹数、`gap` 缺口占整圈比例。12 关参数表（星环初放 → 星海终曲，弹速 156→236、缺口 0.231→0.182）直接来自游戏 `patterns.ts`。

## 使用

```moonbit
let center = Vec2::new(540.0, 540.0)
let stage = ring_stage(11)                 // 星海终曲
let rng = Rng::new(2026U)
let bullets = emit_ring(stage, center, 0.0, rng)
let next = step_bullets(bullets, 1.0 / 30.0, center, 680.0, Bounce, 0.94)
```

## 运行

```bash
moon test          # 13 项测试
moon run cmd/main  # 演示：种子 2026 发射星海终曲并步进 3 秒
```

## 路线

- 补齐游戏其余阵型（交叉火力、运动阵型）的生成器
- Boss 技能时序表与预警线判定
- 编译到 WASM 后与 TS 版做逐帧对拍，验证跨语言确定性
- 发布到 mooncakes

MIT 许可。
