///|
/// 碰撞与折光反射：游戏名「折光」就来自这里——子弹打在圆形竞技场边缘
/// 和掩体上按镜面反射弹回，绕过掩体击中对手。
/// 口径对齐 shared/src/physics/ArenaPhysics.ts 的弹性反射：
/// vel -= normal * (2 * dot(vel, normal))，恢复系数略小于 1 保持堆叠稳定。

///|
/// 镜面反射：normal 必须是单位向量，restitution 是恢复系数（1 为完全弹性）。
pub fn reflect(vel : Vec2, normal : Vec2, restitution : Double) -> Vec2 {
  let vn = vel.dot(normal)
  vel.sub(normal.scale((1.0 + restitution) * vn))
}

///|
/// 圆与圆是否相交（相切算命中）。
pub fn circles_hit(
  a : Vec2,
  a_radius : Double,
  b : Vec2,
  b_radius : Double,
) -> Bool {
  let r = a_radius + b_radius
  a.sub(b).length_sq() <= r * r
}

///|
/// 线段与圆的扫掠检测：高速子弹一帧移动距离可能超过目标直径，
/// 只查帧末位置会穿透（tunneling），所以查整段轨迹到圆心的最短距离。
pub fn swept_hit(
  from : Vec2,
  to : Vec2,
  target : Vec2,
  radius_sum : Double,
) -> Bool {
  let seg = to.sub(from)
  let len_sq = seg.length_sq()
  let t = if len_sq == 0.0 {
    0.0
  } else {
    clamp(target.sub(from).dot(seg) / len_sq, 0.0, 1.0)
  }
  let closest = from.add(seg.scale(t))
  closest.sub(target).length_sq() <= radius_sum * radius_sum
}

///|
/// 子弹在圆形竞技场内反弹一帧：先按 vel * dt 移动，
/// 若越出 arena_radius - bullet.radius，把位置钳回边界内并反射速度。
/// 返回 (新子弹, 是否反弹)。只在朝外运动时反射，避免贴边抖动。
pub fn bounce_in_arena(
  bullet : Bullet,
  center : Vec2,
  arena_radius : Double,
  restitution : Double,
  dt : Double,
) -> (Bullet, Bool) {
  let moved = { ..bullet, pos: bullet.pos.add(bullet.vel.scale(dt)), }
  let offset = moved.pos.sub(center)
  let limit = arena_radius - moved.radius
  let dist = offset.length()
  if dist <= limit || dist == 0.0 {
    return (moved, false)
  }
  let normal = offset.scale(1.0 / dist)
  let clamped_pos = center.add(normal.scale(limit))
  let outward = moved.vel.dot(normal)
  if outward <= 0.0 {
    return ({ ..moved, pos: clamped_pos, }, false)
  }
  let vel = reflect(moved.vel, normal, restitution)
  ({ ..moved, pos: clamped_pos, vel, bounces: moved.bounces + 1, }, true)
}

///|
/// 两颗等质量弹性球的碰撞响应：交换沿连心线方向的速度分量，
/// 切向分量不变。返回两颗球的新速度；未相交或正在分离时原样返回。
pub fn elastic_pair(
  a_pos : Vec2,
  a_vel : Vec2,
  a_radius : Double,
  b_pos : Vec2,
  b_vel : Vec2,
  b_radius : Double,
  restitution : Double,
) -> (Vec2, Vec2) {
  if !circles_hit(a_pos, a_radius, b_pos, b_radius) {
    return (a_vel, b_vel)
  }
  let normal = b_pos.sub(a_pos).normalized()
  if normal.length_sq() == 0.0 {
    return (a_vel, b_vel)
  }
  let rel = a_vel.sub(b_vel).dot(normal)
  if rel <= 0.0 {
    return (a_vel, b_vel)
  }
  let impulse = normal.scale((1.0 + restitution) * 0.5 * rel)
  (a_vel.sub(impulse), b_vel.add(impulse))
}
