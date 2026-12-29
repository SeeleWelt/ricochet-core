///|
/// ricochet-core：从 H5 弹幕游戏《折光战线》抽出的确定性模拟核心。
/// 本文件是二维向量基础，所有模拟都建立在它之上，不依赖渲染层。

///|
#derive(Debug, Eq)
pub struct Vec2 {
  x : Double
  y : Double
}

///|
pub fn Vec2::new(x : Double, y : Double) -> Vec2 {
  { x, y, }
}

///|
pub fn Vec2::zero() -> Vec2 {
  { x: 0.0, y: 0.0, }
}

///|
/// 由角度（弧度）和长度构造向量，弹幕发射方向都走这里。
pub fn Vec2::from_angle(angle : Double, length : Double) -> Vec2 {
  { x: @math.cos(angle) * length, y: @math.sin(angle) * length, }
}

///|
pub fn Vec2::add(self : Vec2, other : Vec2) -> Vec2 {
  { x: self.x + other.x, y: self.y + other.y, }
}

///|
pub fn Vec2::sub(self : Vec2, other : Vec2) -> Vec2 {
  { x: self.x - other.x, y: self.y - other.y, }
}

///|
pub fn Vec2::scale(self : Vec2, factor : Double) -> Vec2 {
  { x: self.x * factor, y: self.y * factor, }
}

///|
pub fn Vec2::dot(self : Vec2, other : Vec2) -> Double {
  self.x * other.x + self.y * other.y
}

///|
pub fn Vec2::length_sq(self : Vec2) -> Double {
  self.dot(self)
}

///|
pub fn Vec2::length(self : Vec2) -> Double {
  self.length_sq().sqrt()
}

///|
/// 单位化；零向量返回零向量，避免 NaN 污染整局模拟。
pub fn Vec2::normalized(self : Vec2) -> Vec2 {
  let len = self.length()
  if len == 0.0 {
    Vec2::zero()
  } else {
    self.scale(1.0 / len)
  }
}

///|
pub fn Vec2::rotate(self : Vec2, angle : Double) -> Vec2 {
  let c = @math.cos(angle)
  let s = @math.sin(angle)
  { x: self.x * c - self.y * s, y: self.x * s + self.y * c, }
}

///|
pub fn Vec2::angle(self : Vec2) -> Double {
  @math.atan2(self.y, self.x)
}

///|
pub fn Vec2::distance(self : Vec2, other : Vec2) -> Double {
  self.sub(other).length()
}

///|
/// 线性插值，难度曲线和预警线动画共用。
pub fn lerp(a : Double, b : Double, t : Double) -> Double {
  a + (b - a) * t
}

///|
pub fn clamp(value : Double, low : Double, high : Double) -> Double {
  if value < low {
    low
  } else if value > high {
    high
  } else {
    value
  }
}
