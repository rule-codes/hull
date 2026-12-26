#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Hull
    import Testing

    extension Allocations {
        static var square: [Point<2, Double>] {
            [(0, 0), (2, 0), (1, 1), (2, 2), (0, 2)].map { Point(x: $0.0, y: $0.1) }
        }

        @Test func `Hull.init(_:)`() {
            let points = Self.square
            Self.record("Hull.init(_:)", expected: 4) {
                do {
                    Benchmark.consume(try Hull(points))
                } catch {}
            }
        }

        @Test func `Hull.sum(_:)`() throws {
            let hull = try Hull(Self.square)
            Self.record("Hull.sum(_:)", expected: 11) {
                do {
                    Benchmark.consume(try hull.sum(hull))
                } catch {}
            }
        }

        @Test func `Hull.corners`() throws {
            let hull = try Hull(Self.square)
            Self.record("Hull.corners", expected: 0) {
                Benchmark.consume(hull.corners)
            }
        }
    }

    #if canImport(Mesh)
        extension Allocations {
            static var cube: [Point<3, Double>] {
                (0..<8).map { Point(x: Double($0 & 1), y: Double($0 >> 1 & 1), z: Double($0 >> 2)) }
            }

            @Test func `Hull.Solid.init(_:)`() {
                let points = Self.cube
                Self.record("Hull.Solid.init(_:)", expected: 159) {
                    do {
                        Benchmark.consume(try Hull.Solid(points))
                    } catch {}
                }
            }

            @Test func `Hull.Solid.init(_:within:)`() {
                let points = Self.cube
                Self.record("Hull.Solid.init(_:within:)", expected: 190) {
                    do {
                        Benchmark.consume(try Hull.Solid(points, within: 0.0))
                    } catch {}
                }
            }

            @Test func `Hull.Solid.sum(_:)`() throws {
                let hull = try Hull.Solid(Self.cube)
                Self.record("Hull.Solid.sum(_:)", expected: 235) {
                    do {
                        Benchmark.consume(try hull.sum(hull))
                    } catch {}
                }
            }

            @Test func `Hull.Solid.corners`() throws {
                let hull = try Hull.Solid(Self.cube)
                Self.record("Hull.Solid.corners", expected: 0) {
                    Benchmark.consume(hull.corners)
                }
            }
        }
    #endif
#endif
