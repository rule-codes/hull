#if Mesh
    extension Surface {
        @usableFromInline
        struct Seed {
            @usableFromInline let base: (Int, Int, Int)
            @usableFromInline let axis: Frame<Scalar>.Axis
            @usableFromInline let apex: Int?
        }
    }

    extension Surface.Seed {
        @inlinable
        init(in frame: Frame<Scalar>) {
            let last = frame.positions.index(before: frame.positions.endIndex)
            var widest: (third: Int, axis: Frame<Scalar>.Axis, area: Scalar) = (0, .z, 0)
            for third in frame.positions.indices {
                for axis in Frame<Scalar>.Axis.allCases {
                    let area = frame.area(0, last, third, along: axis).magnitude
                    if area > widest.area { widest = (third, axis, area) }
                }
            }
            base = (0, last, widest.third)
            axis = widest.axis
            var farthest: (apex: Int?, volume: Scalar) = (nil, 0)
            for apex in frame.positions.indices {
                let volume = frame.volume(base.0, base.1, base.2, apex).magnitude
                if volume > farthest.volume { farthest = (apex, volume) }
            }
            self.apex = farthest.apex
        }
    }
#endif
