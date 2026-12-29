///|
/// 固定步长模拟与难度曲线。游戏以 30 tick/秒推进（patterns.ts 的 tickRate），
/// 客户端和服务端用同一 dt 步进同一批子弹，结果逐帧一致、可重放。

///|
/// 竞技场边界模式：Open 飞出即回收（弹幕闯关），
/// Bounce 在边缘折光反弹（反弹对战）。
#derive(Debug, Eq)
pub(all) enum Boundary {
  Open
  Bounce
}

///|
/// 推进一帧：移动、计龄、按边界模式处理越界、回收过期子弹。
/// 返回存活子弹的新数组，入参不被修改。
pub fn step_bullets(
  bullets : Array[Bullet],
  dt : Double,
  center : Vec2,
  arena_radius : Double,
  boundary : Boundary,
  restitution : Double,
) -> Array[Bullet] {
  let alive : Array[Bullet] = []
  for bullet in bullets {
    let aged = { ..bullet, age: bullet.age + dt, }
    if aged.age >= aged.life {
      continue
    }
    match boundary {
      Bounce => {
        let (next, _) = bounce_in_arena(
          aged, center, arena_radius, restitution, dt,
        )
        alive.push(next)
      }
      Open => {
        let pos = aged.pos.add(aged.vel.scale(dt))
        if pos.distance(center) <= arena_radius + aged.radius {
          alive.push({ ..aged, pos, })
        }
      }
    }
  }
  alive
}

///|
/// 一关环形弹幕的参数，字段口径与 patterns.ts 的 rings 表一致。
#derive(Debug, Eq)
pub struct RingStage {
  name : String
  speed : Double
  size : Double
  beads : Int32
  gap : Double
}

///|
/// 游戏里 12 关环形弹幕的原始参数表（星环初放 → 星海终曲）：
/// 弹速 156→236、弹径 12→8、每环弹数 5→11、缺口 0.231→0.182。
pub fn ring_stages() -> Array[RingStage] {
  [
    { name: "星环初放", speed: 156.0, size: 12.0, beads: 5, gap: 0.231, },
    { name: "追光猎手", speed: 178.0, size: 11.0, beads: 6, gap: 0.218, },
    { name: "千叶风车", speed: 190.0, size: 10.0, beads: 6, gap: 0.202, },
    { name: "逆潮双环", speed: 202.0, size: 10.0, beads: 10, gap: 0.192, },
    { name: "弦月回旋", speed: 202.0, size: 10.0, beads: 9, gap: 0.207, },
    { name: "流星追尾", speed: 204.0, size: 9.0, beads: 7, gap: 0.2, },
    { name: "金翼伏击", speed: 210.0, size: 9.0, beads: 10, gap: 0.206, },
    { name: "交错星网", speed: 218.0, size: 9.0, beads: 10, gap: 0.19, },
    { name: "镜面涡流", speed: 219.0, size: 9.0, beads: 10, gap: 0.199, },
    { name: "潮汐连拍", speed: 225.0, size: 9.0, beads: 11, gap: 0.196, },
    { name: "双星螺旋", speed: 230.0, size: 8.0, beads: 10, gap: 0.19, },
    { name: "星海终曲", speed: 236.0, size: 8.0, beads: 11, gap: 0.182, },
  ]
}

///|
/// 按关卡序号取参数，越界钳到首尾关。
pub fn ring_stage(index : Int32) -> RingStage {
  let stages = ring_stages()
  let i = if index < 0 {
    0
  } else if index >= stages.length() {
    stages.length() - 1
  } else {
    index
  }
  stages[i]
}

///|
/// 连续难度插值：level ∈ [0, 1] 在首关与末关参数之间线性过渡，
/// 供 AI 深渊这类动态难度模式平滑升压。beads 四舍五入取整。
pub fn ring_difficulty(level : Double) -> RingStage {
  let stages = ring_stages()
  let first = stages[0]
  let last = stages[stages.length() - 1]
  let t = clamp(level, 0.0, 1.0)
  {
    name: "动态难度",
    speed: lerp(first.speed, last.speed, t),
    size: lerp(first.size, last.size, t),
    beads: (lerp(first.beads.to_double(), last.beads.to_double(), t) + 0.5).to_int(),
    gap: lerp(first.gap, last.gap, t),
  }
}

///|
/// 用某一关参数在 center 发射一环，缺口朝向 gap_angle，
/// 起始角由 rng 决定——同一种子重放出同一环。
pub fn emit_ring(
  stage : RingStage,
  center : Vec2,
  gap_angle : Double,
  rng : Rng,
) -> Array[Bullet] {
  let start = rng.next_double() * 2.0 * @math.PI
  ring_pattern(
    center,
    stage.beads,
    stage.speed,
    stage.size,
    start,
    gap_angle,
    stage.gap,
  )
}
