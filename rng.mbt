///|
/// 确定性随机数：mulberry32，与《折光战线》TypeScript 版 shared/src/util/rng.ts
/// 逐位一致。服务端把种子广播给所有客户端，各端用同一序列重放整局，
/// 所以模拟代码里绝不能用系统随机数。

///|
pub struct Rng {
  mut state : UInt32
}

///|
pub fn Rng::new(seed : UInt32) -> Rng {
  { state: seed, }
}

///|
/// 下一个 [0, 1) 浮点数。算法与 TS 版 mulberry32 完全相同：
/// a += 0x6d2b79f5; t = imul(a ^ (a >>> 15), 1 | a);
/// t = (t + imul(t ^ (t >>> 7), 61 | t)) ^ t; 返回 (t ^ (t >>> 14)) / 2^32。
pub fn Rng::next_double(self : Rng) -> Double {
  self.state = self.state + 0x6d2b79f5U
  let a = self.state
  let mut t = (a ^ (a >> 15)) * (1U | a)
  t = (t + (t ^ (t >> 7)) * (61U | t)) ^ t
  (t ^ (t >> 14)).to_double() / 4294967296.0
}

///|
/// [0, bound) 整数，bound <= 0 时返回 0。
pub fn Rng::next_int(self : Rng, bound : Int32) -> Int32 {
  if bound <= 0 {
    0
  } else {
    (self.next_double() * bound.to_double()).to_int()
  }
}

///|
/// [low, high) 浮点数。
pub fn Rng::range(self : Rng, low : Double, high : Double) -> Double {
  low + self.next_double() * (high - low)
}

///|
/// Fisher-Yates 洗牌（原地），与游戏里随机阵型牌堆的洗法一致：
/// 从尾到头，每位和 [0, i] 里随机一位交换。
pub fn[T] Rng::shuffle(self : Rng, deck : Array[T]) -> Unit {
  let mut i = deck.length() - 1
  while i > 0 {
    let j = self.next_int(i + 1)
    let tmp = deck[i]
    deck[i] = deck[j]
    deck[j] = tmp
    i -= 1
  }
}
