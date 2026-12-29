///|
/// ricochet-core 演示：用种子 2026 发射「星海终曲」环形弹幕，
/// 在圆形竞技场里以 30 tick/秒步进 3 秒（折光反弹模式），
/// 打印每秒存活弹数与总反弹次数。同一颗种子每次运行结果完全一致。
fn main {
  let center = @lib.Vec2::new(540.0, 540.0)
  let arena_radius = 680.0
  let stage = @lib.ring_stage(11)
  let rng = @lib.Rng::new(2026U)
  let mut bullets = @lib.emit_ring(stage, center, 0.0, rng)
  println(
    "关卡：" +
    stage.name +
    "，首环发射 " +
    bullets.length().to_string() +
    " 发",
  )
  let dt = 1.0 / 30.0
  for second in 1..<=3 {
    for _ in 0..<30 {
      bullets = @lib.step_bullets(
        bullets,
        dt,
        center,
        arena_radius,
        Bounce,
        0.94,
      )
    }
    let mut total_bounces = 0
    for bullet in bullets {
      total_bounces += bullet.bounces
    }
    println(
      "第 " +
      second.to_string() +
      " 秒：存活 " +
      bullets.length().to_string() +
      " 发，累计折光反弹 " +
      total_bounces.to_string() +
      " 次",
    )
    // 每秒再补一环，缺口朝向随机
    let gap_angle = rng.next_double() * 6.283185307179586
    bullets = bullets + @lib.emit_ring(stage, center, gap_angle, rng)
  }
  println(
    "演示结束：同一种子重跑，结果逐位一致，可用于联机重放校验。",
  )
}
