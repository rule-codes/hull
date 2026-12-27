#if Mesh
    public import Mesh
    public import Point

    extension Hull {
        public struct Solid {
            public let shape: Shape

            @usableFromInline
            init(validated shape: Shape) { self.shape = shape }
        }
    }

    extension Hull.Solid {
        @inlinable
        public var corners: [Vertex] {
            switch shape {
            case .flat(let hull): hull.corners
            case .mesh(let mesh): mesh.vertices
            }
        }

        @inlinable
        public init<Scalar: BinaryFloatingPoint>(
            _ points: [Vertex]
        ) throws(Hull.Error) where Vertex == Point<3, Scalar> {
            self.init(validated: try Boundary(points).shape)
        }

        @inlinable
        public init<Scalar: BinaryFloatingPoint>(
            _ points: [Vertex],
            within limit: Scalar
        ) throws(Hull.Error) where Vertex == Point<3, Scalar> {
            guard limit >= 0, limit.isFinite else { throw .invalidTolerance }
            var boundary = try Boundary(points)
            while let kept = boundary.corners(within: limit) { boundary = try Boundary(kept) }
            self.init(validated: boundary.shape)
        }

        @inlinable
        public func sum<Scalar: BinaryFloatingPoint>(
            _ other: Self
        ) throws(Hull.Error) -> Self where Vertex == Point<3, Scalar> {
            try Self(Hull.sums(corners, other.corners))
        }
    }

    extension Hull.Solid: Equatable where Vertex: Equatable {}
    extension Hull.Solid: Hashable where Vertex: Hashable {}
    extension Hull.Solid: Sendable where Vertex: Sendable {}
#endif
