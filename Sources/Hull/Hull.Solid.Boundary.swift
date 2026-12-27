#if Mesh
    public import Mesh
    public import Point
    public import Polygon

    extension Hull.Solid {
        @usableFromInline
        enum Boundary<Scalar: BinaryFloatingPoint> where Vertex == Point<3, Scalar> {
            case flat(Hull)
            case mesh(Mesh<Vertex>, faces: [Polygon<Int>], points: [Vertex])
        }
    }

    extension Hull.Solid.Boundary {
        @inlinable
        init(_ points: [Vertex]) throws(Hull.Error) {
            let points = try Hull.distinct(points) { ($0.x, $0.y, $0.z) < ($1.x, $1.y, $1.z) }
            guard let frame = Frame(points.lazy.map { $0.coordinates }) else { throw .spread }
            let seed = Surface<Scalar>.Seed(in: frame)
            guard let apex = seed.apex else {
                self = .flat(try Hull(points, in: frame, along: seed.axis))
                return
            }
            var surface = Surface(frame: frame, base: seed.base, apex: apex)
            surface.grow()
            let faces = surface.faces()
            let mesh = Mesh(faces.map { face in face.map { points[$0] } })
            self = .mesh(mesh, faces: faces, points: points)
        }

        @inlinable
        var shape: Hull.Solid.Shape {
            switch self {
            case .flat(let hull): .flat(hull)
            case .mesh(let mesh, _, _): .mesh(mesh.welded)
            }
        }

        @inlinable
        func corners(within limit: Scalar) -> [Vertex]? {
            guard case .mesh(_, let faces, let points) = self else { return nil }
            let shift = Hull.Solid.Corners<Scalar>.shift(for: points)
            let corners = Hull.Solid.Corners(of: faces, at: points, shifted: shift)
            return corners.kept(within: Scalar(sign: .plus, exponent: shift, significand: limit))
        }
    }
#endif
