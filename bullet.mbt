///|
/// 子弹与弹幕生成器：环形（带缺口）、扇形、螺旋、自机狙。
/// 参数口径对齐《折光战线》shared/src/patterns.ts 的 rings 表：
/// speed 是像素/秒，size 是子弹半径，beads 是每环弹数，
/// gap 是缺口占整圈的比例——玩家就是从缺口穿过去的。

///|
#derive(Debug, Eq)
pub struct Bullet {
  pos : Vec2
  vel : Vec2
  radius : Double
  age : Double
  life : Double
  bounces : Int32
}

///|
pub fn Bullet::new(pos : Vec2, vel : Vec2, radius : Double) -> Bullet {
  { pos, vel, radius, age: 0.0, life: 30.0, bounces: 0, }
}

///|
pub fn Bullet::with_life(self : Bullet, life : Double) -> Bullet {
  { ..self, life, }
}

///|
/// 角度差归一化到 [-π, π]，判断子弹是否落在缺口内用。
pub fn angle_delta(a : Double, b : Double) -> Double {
  let two_pi = 2.0 * @math.PI
  let mut d = a - b
  while d > @math.PI {
    d -= two_pi
  }
  while d < -@math.PI {
    d += two_pi
  }
  d
}

///|
/// 环形弹幕：count 发均布整圈，gap_fraction 比例的扇区留空，
/// 缺口中心在 gap_angle。gap_fraction = 0 时是完整圆环。
pub fn ring_pattern(
  center : Vec2,
  count : Int32,
  speed : Double,
  radius : Double,
  start_angle : Double,
  gap_angle : Double,
  gap_fraction : Double,
) -> Array[Bullet] {
  let bullets : Array[Bullet] = []
  if count <= 0 {
    return bullets
  }
  let gap_half = gap_fraction * @math.PI
  for i in 0..<count {
    let angle = start_angle + 2.0 * @math.PI * i.to_double() / count.to_double()
    if gap_fraction > 0.0 && angle_delta(angle, gap_angle).abs() < gap_half {
      continue
    }
    bullets.push(Bullet::new(center, Vec2::from_angle(angle, speed), radius))
  }
  bullets
}

///|
/// 扇形弹幕：count 发在 aim_angle ± spread/2 内均布。
/// count = 1 时正对 aim_angle。
pub fn fan_pattern(
  origin : Vec2,
  aim_angle : Double,
  count : Int32,
  spread : Double,
  speed : Double,
  radius : Double,
) -> Array[Bullet] {
  let bullets : Array[Bullet] = []
  if count <= 0 {
    return bullets
  }
  for i in 0..<count {
    let t = if count == 1 {
      0.5
    } else {
      i.to_double() / (count - 1).to_double()
    }
    let angle = aim_angle + (t - 0.5) * spread
    bullets.push(Bullet::new(origin, Vec2::from_angle(angle, speed), radius))
  }
  bullets
}

///|
/// 螺旋弹幕：arms 条旋臂，每臂 per_arm 发，沿臂方向逐发扭转 twist 弧度，
/// 并逐发加速 accel 比例，制造旋臂张开的效果。
pub fn spiral_pattern(
  center : Vec2,
  arms : Int32,
  per_arm : Int32,
  speed : Double,
  radius : Double,
  start_angle : Double,
  twist : Double,
) -> Array[Bullet] {
  let bullets : Array[Bullet] = []
  if arms <= 0 || per_arm <= 0 {
    return bullets
  }
  for arm in 0..<arms {
    let base = start_angle + 2.0 * @math.PI * arm.to_double() / arms.to_double()
    for i in 0..<per_arm {
      let angle = base + twist * i.to_double()
      let v = speed * (1.0 + 0.04 * i.to_double())
      bullets.push(Bullet::new(center, Vec2::from_angle(angle, v), radius))
    }
  }
  bullets
}

///|
/// 自机狙：朝 target 发射一发。origin 与 target 重合时朝正右方发射，
/// 避免零向量。
pub fn aimed_shot(
  origin : Vec2,
  target : Vec2,
  speed : Double,
  radius : Double,
) -> Bullet {
  let dir = target.sub(origin).normalized()
  let vel = if dir.length_sq() == 0.0 {
    Vec2::new(speed, 0.0)
  } else {
    dir.scale(speed)
  }
  Bullet::new(origin, vel, radius)
}
