public import Point
public import Polygon
public import Segment
public import Vector

public struct Hull<Vertex> {
    public let shape: Shape

    @usableFromInline
    init(validated shape: Shape) { self.shape = shape }
}

extension Hull {
    @inlinable
    public var corners: [Vertex] {
        switch shape {
        case .point(let point): [point]
        case .segment(let segment): [segment.start, segment.end]
        case .polygon(let polygon): polygon.vertices
        }
    }
}

extension Hull {
    @inlinable
    public init<Scalar: BinaryFloatingPoint>(_ points: [Vertex]) throws(Error) where Vertex == Point<2, Scalar> {
        let points = try Self.distinct(points)
        guard let frame = Frame(points) else { throw .spread }
        self.init(points, in: frame, along: .z)
    }

    @inlinable
    public func sum<Scalar: BinaryFloatingPoint>(_ other: Self) throws(Error) -> Self where Vertex == Point<2, Scalar> {
        try Self(Self.sums(corners, other.corners))
    }
}

extension Hull {
    @inlinable
    init<Scalar: BinaryFloatingPoint>(_ points: [Vertex], in frame: Frame<Scalar>, along axis: Frame<Scalar>.Axis) {
        let loop = frame.loop(points.indices, along: axis).map { points[$0] }
        let shape: Shape =
            switch loop.count {
            case 1: .point(loop[0])
            case 2: .segment(Segment(from: loop[0], to: loop[1]))
            default: .polygon(Polygon(turning: loop))
            }
        self.init(validated: shape)
    }

    @inlinable
    static func distinct<let N: Int, Scalar: BinaryFloatingPoint>(
        _ points: [Vertex]
    ) throws(Error) -> [Vertex] where Vertex == Point<N, Scalar> {
        guard !points.isEmpty else { throw .empty }
        for point in points {
            for position in 0..<N where !point.coordinates.components[position].isFinite { throw .nonfinite }
        }
        var result = points.sorted { first, second in
            for position in 0..<N {
                let (left, right) = (first.coordinates.components[position], second.coordinates.components[position])
                if left != right { return left < right }
            }
            return false
        }
        var kept = 1
        for index in result.indices.dropFirst() where result[index] != result[kept - 1] {
            result[kept] = result[index]
            kept += 1
        }
        result.removeSubrange(kept...)
        return result
    }

    @inlinable
    static func sums<let N: Int, Scalar: BinaryFloatingPoint>(
        _ first: [Vertex],
        _ second: [Vertex]
    ) -> [Vertex] where Vertex == Point<N, Scalar> {
        first.flatMap { left in second.map { right in Point(coordinates: left.coordinates + right.coordinates) } }
    }
}

extension Hull: Equatable where Vertex: Equatable {}
extension Hull: Hashable where Vertex: Hashable {}
extension Hull: Sendable where Vertex: Sendable {}

extension Polygon {
    @inlinable
    init(turning loop: [Point]) {
        do throws(Error) {
            try self.init(vertices: loop)
        } catch {
            preconditionFailure("A loop of three corners or more is a polygon")
        }
    }
}
