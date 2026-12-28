# hull

The convex hull of points in the plane and in space, and the Minkowski sum of convex shapes.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/hull", branch: "main")`
- `.product(name: "Hull", package: "hull")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Hull` (library)

## Traits

- `Mesh`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Hull

- `Hull` (struct)
- `Hull.Error` (enum)
- `Hull.Shape` (enum)
- `Hull.Solid` (struct)
- `Hull.Solid.Shape` (enum)
