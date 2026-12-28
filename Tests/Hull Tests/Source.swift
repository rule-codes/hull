import Random

extension Random.Splitmix64 {
    mutating func whole(below bound: Int) -> Double { Double(Int.random(in: 0..<bound, using: &self)) }
}
