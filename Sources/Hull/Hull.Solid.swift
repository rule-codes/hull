#if Mesh
    public import Mesh
    public import Point
    public import Polygon
    public import Vector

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
        public init<Scalar: BinaryFloatingPoint>(
            _ points: [Vertex],
            within limit: Scalar
        ) throws(Hull.Error) where Vertex == Point<3, Scalar> {
            guard limit >= 0, limit.isFinite else { throw .invalidTolerance }
            try self.init(points)
            while case .mesh(let mesh) = shape {
                let kept = Self.corners(of: mesh, within: limit)
                guard kept.count < mesh.vertices.count else { return }
                try self.init(kept)
            }
        }

        @inlinable
        public func sum<Scalar: BinaryFloatingPoint>(
            _ other: Self
        ) throws(Hull.Error) -> Self where Vertex == Point<3, Scalar> {
            try Self(Hull.sums(corners, other.corners))
        }
    }

    extension Hull.Solid {
        @inlinable
        static func corners<Scalar: BinaryFloatingPoint>(
            of mesh: Mesh<Vertex>,
            within limit: Scalar
        ) -> [Vertex] where Vertex == Point<3, Scalar> {
            var neighbours = [[Int]](repeating: [], count: mesh.vertices.count)
            var slopes = [Vector<3, Scalar>](repeating: Vector(repeating: 0), count: mesh.vertices.count)
            for face in mesh.faces {
                let ring = face.vertices.map { Int(bitPattern: $0) }
                let origin = mesh.vertices[ring[0]].coordinates
                var slope = Vector<3, Scalar>(repeating: 0)
                for (second, third) in zip(ring.dropFirst(), ring.dropFirst(2)) {
                    slope += (mesh.vertices[second].coordinates - origin).cross(mesh.vertices[third].coordinates - origin)
                }
                for (start, end) in zip(ring, ring.dropFirst() + ring.prefix(1)) {
                    neighbours[start].append(end)
                    slopes[start] += slope
                }
            }
            var isFixed = [Bool](repeating: false, count: mesh.vertices.count)
            return mesh.vertices.indices.filter { corner in
                let around = neighbours[corner].map { mesh.vertices[$0].coordinates - mesh.vertices[corner].coordinates }
                guard !isFixed[corner], isSpare(around, slope: slopes[corner], within: limit) else { return true }
                for neighbour in neighbours[corner] { isFixed[neighbour] = true }
                return false
            }.map { mesh.vertices[$0] }
        }

        @inlinable
        static func isSpare<Scalar: BinaryFloatingPoint>(
            _ around: [Vector<3, Scalar>],
            slope: Vector<3, Scalar>,
            within limit: Scalar
        ) -> Bool where Vertex == Point<3, Scalar> {
            if slope.length > 0, around.allSatisfy({ abs($0.dot(slope)) <= limit * slope.length }) { return true }
            for (index, start) in around.enumerated() {
                for end in around[..<index] {
                    let along = end - start
                    let share = max(0, min(1, -start.dot(along) / along.dot(along)))
                    if (start + along.scaled(by: share)).length <= limit { return true }
                }
            }
            return false
        }
    }

    extension Hull.Solid: Equatable where Vertex: Equatable {}
    extension Hull.Solid: Hashable where Vertex: Hashable {}
    extension Hull.Solid: Sendable where Vertex: Sendable {}
#endif
