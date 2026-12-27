#if Mesh
    public import Point
    public import Polygon
    public import Vector

    extension Hull.Solid {
        @usableFromInline
        struct Corners<Scalar: BinaryFloatingPoint> where Vertex == Point<3, Scalar> {
            @usableFromInline var corners: [Corner<Scalar>]
            @usableFromInline var order: [Int] = []
        }
    }

    extension Hull.Solid.Corners {
        @inlinable
        init(of faces: [Polygon<Int>], with areas: [Vector<3, Scalar>], at points: [Vertex]) {
            corners = points.map { Hull.Solid.Corner(place: $0) }
            order.reserveCapacity(points.count)
            for (face, area) in zip(faces, areas) {
                let ring = face.vertices
                for (start, end) in zip(ring, ring.dropFirst() + ring.prefix(1)) {
                    if self[start].neighbours.isEmpty { order.append(start) }
                    self[start].join(end, at: self[end].place, area)
                }
            }
        }

        @inlinable
        subscript(number: Int) -> Hull.Solid.Corner<Scalar> {
            get { corners[number] }
            _modify { yield &corners[number] }
        }

        @inlinable
        consuming func kept(within limit: Scalar) -> [Vertex]? {
            var kept: [Vertex] = []
            kept.reserveCapacity(order.count)
            for number in order {
                let corner = self[number]
                if corner.isSpare(within: limit) {
                    for neighbour in corner.neighbours { self[neighbour.number].isFixed = true }
                } else {
                    kept.append(corner.place)
                }
            }
            return kept.count < order.count ? kept : nil
        }
    }
#endif
