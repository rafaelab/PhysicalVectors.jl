# Changelog

All notable changes to this project are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).


## [0.6.0] - 2026-12-02

### Added
- Rotations of spatial vectors (`VectorSpatial` only; Lorentz vectors are not accepted).
  Rotations are active: counterclockwise in 2D, right-hand rule about the axis in 3D.
  - `rotate(v, θ)`: 2D rotation.
  - `rotate(v, axis, θ)`: 3D rotation about an axis (Rodrigues formula); the axis need not be normalised and may carry units.
  - `rotate(v, θ, i, j)`: rotation in the plane spanned by the basis vectors `eᵢ` and `eⱼ`, in any dimension.
  - `rotate(v, R)`: application of a rotation matrix.
  - `getRotationMatrix(θ)`, `getRotationMatrix(axis, θ)`, and `getRotationMatrix(from, to)` (smallest rotation mapping one direction onto another, numerically stable for opposite directions).
  - `isRotationMatrix(R)`: checks that a matrix is a proper rotation.
- Angles may be given in radians or as `Unitful` angles (e.g., `90u"°"`), through the new `AngleType`.
- Random spatial vectors, using Julia's `rand` interface (`rand(d)`, `rand(rng, d)`, `rand(rng, d, n)`):
  - `DistributionIsotropic(D)`: uniformly distributed directions.
  - `DistributionUniformBall(D, radius)`: uniform inside a ball.
  - `DistributionUniformBox(lower, upper)`: uniform inside an axis-aligned box.
  - `DistributionCone(axis, halfAngle)`: directions uniform in solid angle within a cone (accurate for very narrow cones).
  - `DistributionGaussian(mean, σ)`: isotropic Gaussian.
  - Units are propagated to the samples; mixing incompatible units throws an `ArgumentError`.
  - New distributions can be added by sub-typing `AbstractVectorDistribution`.
- `AbstractLorentzVector`: common supertype of `VectorLorentz`, `FourPosition`, `FourVelocity`, `FourMomentum`, and `FourCurrentDensity`.

### Fixed
- The inner product of two Lorentz vectors of different types (e.g., `dot(p::FourMomentum, x::FourPosition)`, or `VectorLorentz` with any four-vector) silently used the Euclidean product instead of the Minkowski one.
  It now uses the Minkowski product, consistently with same-type products.

### Changed
- **Breaking:** operations between vectors of incompatible kinds now throw an `ArgumentError` instead of silently falling back to generic array methods:
  - `dot` between a spatial and a Lorentz vector (previously a Euclidean product);
  - `+` and `-` between different vector types, e.g., `FourPosition + FourMomentum` or `FourPosition - VectorLorentz` (previously a plain `Vector`).
  Convert one of the operands explicitly, e.g., `FourPosition(v)`.
- `dot` for Lorentz vectors is defined once on `AbstractLorentzVector`, instead of separately for each four-vector type.


## [0.5.2]

- Earlier releases; see the git history.
