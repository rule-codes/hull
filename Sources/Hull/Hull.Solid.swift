#if Mesh
    public import Mesh
    public import Point
    public import Polygon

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
            let points = try Hull.distinct(points)
            guard let frame = Frame(points) else { throw .spread }
            let seed = Surface<Scalar>.Seed(in: frame)
            guard let apex = seed.apex else {
                self.init(validated: .flat(Hull(points, in: frame, along: seed.axis)))
                return
            }
            var surface = Surface(frame: frame, base: seed.base, apex: apex)
            surface.grow()
            let faces = surface.faces.map { face in face.map { points[$0] } }
            self.init(validated: .mesh(Mesh(faces).welded))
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
