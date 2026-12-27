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
        init(of faces: [Polygon<Int>], at points: [Vertex], shifted shift: Scalar.Exponent) {
            corners = points.map { Hull.Solid.Corner(place: $0, shifted: shift) }
            order.reserveCapacity(points.count)
            for face in faces {
                let ring = face.vertices
                let area = area(of: ring)
                for (start, end) in zip(ring, ring.dropFirst() + ring.prefix(1)) {
                    if self[start].neighbours.isEmpty { order.append(start) }
                    self[start].join(end, at: self[end].scaled, area)
                }
            }
        }

        @inlinable
        static func shift(for points: [Vertex]) -> Scalar.Exponent {
            var largest: Scalar = 0
            for point in points {
                for position in 0..<3 {
                    largest = Swift.max(largest, point.coordinates.components[position].magnitude)
                }
            }
            return largest > 0 ? 0 - largest.exponent : 0
        }

        @inlinable
        func area(of ring: [Int]) -> Vector<3, Scalar> {
            var sum = Vector<3, Scalar>(repeating: 0)
            guard let first = ring.first else { return sum }
            let origin = self[first].scaled.coordinates
            var current = Vector<3, Scalar>(repeating: 0)
            for number in ring.dropFirst() {
                let next = self[number].scaled.coordinates - origin
                sum.x += (current.y - next.y) * (current.z + next.z)
                sum.y += (current.z - next.z) * (current.x + next.x)
                sum.z += (current.x - next.x) * (current.y + next.y)
                current = next
            }
            sum.x += current.y * current.z
            sum.y += current.z * current.x
            sum.z += current.x * current.y
            return sum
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
