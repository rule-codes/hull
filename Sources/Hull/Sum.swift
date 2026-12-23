@usableFromInline
struct Sum<Scalar: BinaryFloatingPoint> {
    @usableFromInline var ascending: [Scalar] = []

    @inlinable
    init() {}
}

extension Sum {
    @inlinable
    var rounded: Scalar { ascending.last ?? 0 }

    @inlinable
    static func pair(_ first: Scalar, _ second: Scalar) -> (rounded: Scalar, lost: Scalar) {
        let rounded = first + second
        let share = rounded - first
        return (rounded, (first - (rounded - share)) + (second - share))
    }

    @inlinable
    mutating func add(_ value: Scalar) {
        var carry = value
        var kept = 0
        for index in ascending.indices {
            let (rounded, lost) = Self.pair(carry, ascending[index])
            carry = rounded
            if lost != 0 {
                ascending[kept] = lost
                kept += 1
            }
        }
        ascending.removeSubrange(kept...)
        if carry != 0 { ascending.append(carry) }
    }

    @inlinable
    mutating func add(_ first: Scalar, _ second: Scalar, _ third: Scalar) {
        let product = first * second
        for factor in [(-product).addingProduct(first, second), product] where factor != 0 {
            let part = factor * third
            add((-part).addingProduct(factor, third))
            add(part)
        }
    }
}
