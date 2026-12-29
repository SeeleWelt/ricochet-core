///|
fn approx(a : Double, b : Double) -> Bool {
  (a - b).abs() < 1.0e-9
}

///|
test "vec2 basics" {
  let a = Vec2::new(3.0, 4.0)
  assert_true(approx(a.length(), 5.0))
  assert_true(approx(a.normalized().length(), 1.0))
  assert_true(approx(Vec2::zero().normalized().length(), 0.0))
  let rotated = Vec2::new(1.0, 0.0).rotate(@math.PI / 2.0)
  assert_true(approx(rotated.x, 0.0) && approx(rotated.y, 1.0))
  assert_true(approx(lerp(156.0, 236.0, 0.5), 196.0))
  assert_true(approx(clamp(9.0, 0.0, 1.0), 1.0))
}

///|
/// 与 TypeScript 版 mulberry32 逐位对齐：种子 42 的前三个值
/// 由原版 JS 实现算出，这里必须完全一致，否则联机重放会分叉。
test "rng matches typescript mulberry32" {
  let rng = Rng::new(42U)
  assert_true(approx(rng.next_double(), 0.6011037519201636))
  assert_true(approx(rng.next_double(), 0.44829055899754167))
  assert_true(approx(rng.next_double(), 0.8524657934904099))
  let rng0 = Rng::new(0U)
  assert_true(approx(rng0.next_double(), 0.26642920868471265))
}

///|
test "rng deterministic and shuffle is permutation" {
  let a = Rng::new(7U)
  let b = Rng::new(7U)
  for _ in 0..<20 {
    assert_true(approx(a.next_double(), b.next_double()))
  }
  let deck = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
  Rng::new(99U).shuffle(deck)
  let mut sum = 0
  for v in deck {
    sum += v
  }
  assert_eq(sum, 45)
  assert_eq(deck.length(), 10)
}

///|
test "ring pattern leaves a gap" {
  let center = Vec2::zero()
  let full = ring_pattern(center, 12, 200.0, 9.0, 0.0, 0.0, 0.0)
  assert_eq(full.length(), 12)
  // 缺口占整圈 20%（半宽 36°），中心朝向 0 弧度：0° 和 ±30° 三发被留空
  let gapped = ring_pattern(center, 12, 200.0, 9.0, 0.0, 0.0, 0.2)
  assert_eq(gapped.length(), 9)
  for bullet in gapped {
    assert_true(approx(bullet.vel.length(), 200.0))
  }
  assert_eq(ring_pattern(center, 0, 200.0, 9.0, 0.0, 0.0, 0.0).length(), 0)
}

///|
test "fan and spiral patterns" {
  let fan = fan_pattern(Vec2::zero(), 0.0, 5, @math.PI / 2.0, 100.0, 8.0)
  assert_eq(fan.length(), 5)
  // 中间一发正对 aim_angle，两端对称
  assert_true(approx(fan[2].vel.angle(), 0.0))
  assert_true(approx(fan[0].vel.angle(), -@math.PI / 4.0))
  assert_true(approx(fan[4].vel.angle(), @math.PI / 4.0))
  let spiral = spiral_pattern(Vec2::zero(), 3, 4, 150.0, 8.0, 0.0, 0.2)
  assert_eq(spiral.length(), 12)
  // 同臂逐发加速
  assert_true(spiral[3].vel.length() > spiral[0].vel.length())
}

///|
test "aimed shot" {
  let shot = aimed_shot(Vec2::zero(), Vec2::new(0.0, 50.0), 300.0, 8.0)
  assert_true(approx(shot.vel.x, 0.0) && approx(shot.vel.y, 300.0))
  let degenerate = aimed_shot(
    Vec2::new(1.0, 1.0),
    Vec2::new(1.0, 1.0),
    300.0,
    8.0,
  )
  assert_true(approx(degenerate.vel.x, 300.0) && approx(degenerate.vel.y, 0.0))
}

///|
test "reflect is mirror bounce" {
  // 45° 撞上竖直墙（法线朝 -x），x 分量反号，y 不变
  let vel = Vec2::new(100.0, 100.0)
  let bounced = reflect(vel, Vec2::new(-1.0, 0.0), 1.0)
  assert_true(approx(bounced.x, -100.0) && approx(bounced.y, 100.0))
  // 恢复系数 0.94：法向分量保留 94%
  let damped = reflect(vel, Vec2::new(-1.0, 0.0), 0.94)
  assert_true(approx(damped.x, -94.0) && approx(damped.y, 100.0))
}

///|
test "collision and swept hit prevent tunneling" {
  assert_true(circles_hit(Vec2::zero(), 10.0, Vec2::new(15.0, 0.0), 10.0))
  assert_true(!circles_hit(Vec2::zero(), 10.0, Vec2::new(25.0, 0.0), 10.0))
  // 子弹一帧从 x=-100 飞到 x=100，帧末位置都离目标很远，
  // 但轨迹穿过圆心，扫掠检测必须命中
  assert_true(
    swept_hit(Vec2::new(-100.0, 0.0), Vec2::new(100.0, 0.0), Vec2::zero(), 12.0),
  )
  assert_true(
    !swept_hit(
      Vec2::new(-100.0, 30.0),
      Vec2::new(100.0, 30.0),
      Vec2::zero(),
      12.0,
    ),
  )
}

///|
test "bounce in arena reflects and counts" {
  let center = Vec2::zero()
  let bullet = Bullet::new(Vec2::new(660.0, 0.0), Vec2::new(200.0, 0.0), 10.0)
  let (next, bounced) = bounce_in_arena(bullet, center, 680.0, 1.0, 0.1)
  assert_true(bounced)
  assert_eq(next.bounces, 1)
  assert_true(approx(next.vel.x, -200.0))
  assert_true(next.pos.x <= 670.0)
  //  arena 内部正常移动不反弹
  let inside = Bullet::new(Vec2::zero(), Vec2::new(200.0, 0.0), 10.0)
  let (moved, hit) = bounce_in_arena(inside, center, 680.0, 1.0, 0.1)
  assert_true(!hit)
  assert_true(approx(moved.pos.x, 20.0))
}

///|
test "elastic pair exchanges normal velocity" {
  let (a_vel, b_vel) = elastic_pair(
    Vec2::zero(),
    Vec2::new(100.0, 0.0),
    10.0,
    Vec2::new(15.0, 0.0),
    Vec2::zero(),
    10.0,
    1.0,
  )
  assert_true(approx(a_vel.x, 0.0))
  assert_true(approx(b_vel.x, 100.0))
  // 未相交时不变
  let (a2, b2) = elastic_pair(
    Vec2::zero(),
    Vec2::new(100.0, 0.0),
    10.0,
    Vec2::new(100.0, 0.0),
    Vec2::zero(),
    10.0,
    1.0,
  )
  assert_true(approx(a2.x, 100.0) && approx(b2.x, 0.0))
}

///|
test "step bullets culls expired and out of arena" {
  let center = Vec2::zero()
  let bullets = [
    Bullet::new(Vec2::zero(), Vec2::new(60.0, 0.0), 8.0),
    Bullet::new(Vec2::new(679.0, 0.0), Vec2::new(600.0, 0.0), 8.0),
    Bullet::new(Vec2::zero(), Vec2::zero(), 8.0).with_life(0.01),
  ]
  let alive = step_bullets(bullets, 1.0 / 30.0, center, 680.0, Open, 0.94)
  assert_eq(alive.length(), 1)
  assert_true(approx(alive[0].pos.x, 2.0))
  // Bounce 模式下越界子弹被弹回而不是回收
  let bounced = step_bullets(bullets, 1.0 / 30.0, center, 680.0, Bounce, 0.94)
  assert_eq(bounced.length(), 2)
  assert_eq(bounced[1].bounces, 1)
}

///|
test "ring stages and difficulty curve" {
  let stages = ring_stages()
  assert_eq(stages.length(), 12)
  assert_eq(ring_stage(0).name, "星环初放")
  assert_eq(ring_stage(11).name, "星海终曲")
  assert_eq(ring_stage(99).name, "星海终曲")
  assert_eq(ring_stage(-1).name, "星环初放")
  let mid = ring_difficulty(0.5)
  assert_true(approx(mid.speed, 196.0))
  assert_true(approx(mid.size, 10.0))
  assert_eq(mid.beads, 8)
  assert_true(mid.gap < ring_stage(0).gap && mid.gap > ring_stage(11).gap)
}

///|
test "emit ring is reproducible from seed" {
  let stage = ring_stage(11)
  let a = emit_ring(stage, Vec2::zero(), 1.0, Rng::new(2026U))
  let b = emit_ring(stage, Vec2::zero(), 1.0, Rng::new(2026U))
  assert_eq(a.length(), b.length())
  for i in 0..<a.length() {
    assert_true(approx(a[i].vel.x, b[i].vel.x))
    assert_true(approx(a[i].vel.y, b[i].vel.y))
  }
}
