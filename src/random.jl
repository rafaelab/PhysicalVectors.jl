export
	AbstractVectorDistribution,
	DistributionIsotropic,
	DistributionUniformBall,
	DistributionUniformBox,
	DistributionCone,
	DistributionGaussian



###################################################################################################
#                                 vector distribution types                                       #
###################################################################################################

@doc """
	AbstractVectorDistribution{D, T}

An abstract type representing a probability distribution of `D`-dimensional spatial vectors with elements of type `T`.
Concrete sub-types plug into Julia's `Random` interface, so that all the usual forms of `rand` work:
```julia
d = DistributionIsotropic(3)
rand(d)                # one VectorSpatial
rand(rng, d)           # with a given random number generator
rand(rng, d, 100)      # a Vector of 100 VectorSpatial
```
Samples are `VectorSpatial` objects backed by (immutable) `SVector`s.

To add a new distribution, sub-type `AbstractVectorDistribution{D, T}` and implement `sampleVector(rng, d) -> SVector{D, T}`.
"""
abstract type AbstractVectorDistribution{D, T} end


Base.eltype(::Type{<: AbstractVectorDistribution{D, T}}) where {D, T} = VectorSpatial{D, T, SVector{D, T}}

@inline numberOfDimensions(::AbstractVectorDistribution{D, T}) where {D, T} = D

Random.rand(rng::AbstractRNG, sampler::Random.SamplerTrivial{<: AbstractVectorDistribution}) = begin
	return VectorSpatial(sampleVector(rng, sampler[]))
end



# ----------------------------------------------------------------------------------------------- #
#
@doc """
	numericType(::Type{T}) -> Type

Return the plain floating-point type underlying `T` (e.g., `Float64` for both `Float64` and a `Unitful` quantity in metres with `Float64` values).
This function is *not* exported, as it is intended for internal use within the package.
"""
@inline numericType(::Type{T}) where {T} = typeof(float(one(T)))


@doc """
	getCommonFloatType(::Type{A}, ::Type{B}, description::String) -> Type

Return the floating-point type to which `A` and `B` promote.
Throws an `ArgumentError` mentioning `description` if they cannot be promoted to a concrete type, which happens for quantities of different physical dimensions (e.g., metres and seconds).
This function is *not* exported, as it is intended for internal use within the package.
"""
function getCommonFloatType(::Type{A}, ::Type{B}, description::String) where {A, B}
	T = promote_type(A, B)
	isconcretetype(T) || throw(ArgumentError("The $(description) must have the same physical dimensions (got $(A) and $(B))."))
	return float(T)
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	DistributionIsotropic{D, T} <: AbstractVectorDistribution{D, T}

Unit vectors uniformly distributed over all directions in `D` dimensions (i.e., on the (D - 1)-sphere).
In 1D, the samples are ±1 with equal probability.
For points on a sphere of radius `r`, multiply the samples by `r`.

# Available constructors
- `DistributionIsotropic(d::Integer, ::Type{T} = Float64)`
"""
struct DistributionIsotropic{D, T <: AbstractFloat} <: AbstractVectorDistribution{D, T}
end

DistributionIsotropic(d::Integer, ::Type{T} = Float64) where {T <: AbstractFloat} = begin
	d ≥ 1 || throw(ArgumentError("The number of dimensions must be positive."))
	return DistributionIsotropic{Int(d), T}()
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	DistributionUniformBall{D, T} <: AbstractVectorDistribution{D, T}

Vectors uniformly distributed inside a `D`-dimensional ball of a given radius centred at the origin.
The radius may carry units (e.g., `2.0u"m"`), in which case so do the samples.

# Fields
- `radius` [`T`]: radius of the ball

# Available constructors
- `DistributionUniformBall(d::Integer, radius::Number = 1.)`
"""
struct DistributionUniformBall{D, T} <: AbstractVectorDistribution{D, T}
	radius::T
end

DistributionUniformBall(d::Integer, radius::Number = 1.) = begin
	d ≥ 1 || throw(ArgumentError("The number of dimensions must be positive."))
	r = float(radius)
	r > zero(r) || throw(ArgumentError("The radius must be positive."))
	return DistributionUniformBall{Int(d), typeof(r)}(r)
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	DistributionUniformBox{D, T} <: AbstractVectorDistribution{D, T}

Vectors uniformly distributed inside an axis-aligned box: each component `i` is uniform in `[lower[i], upper[i])`.
The bounds may carry units, in which case so do the samples.

# Fields
- `lower` [`SVector{D, T}`]: lower corner of the box
- `width` [`SVector{D, T}`]: side lengths of the box (`upper - lower`)

# Available constructors
- `DistributionUniformBox(lower::AbstractVector, upper::AbstractVector)`
- `DistributionUniformBox(d::Integer, lower::Number, upper::Number)`: hypercube `[lower, upper)ᵈ`
"""
struct DistributionUniformBox{D, T} <: AbstractVectorDistribution{D, T}
	lower::SVector{D, T}
	width::SVector{D, T}
end

DistributionUniformBox(lower::AbstractVector, upper::AbstractVector) = begin
	d = length(lower)
	length(upper) == d || throw(DimensionMismatch("The lower and upper corners must have the same dimension."))
	d ≥ 1 || throw(ArgumentError("The number of dimensions must be positive."))
	T = getCommonFloatType(eltype(lower), eltype(upper), "lower and upper corners")
	lo = SVector{d, T}(lower)
	hi = SVector{d, T}(upper)
	all(lo .≤ hi) || throw(ArgumentError("Each lower bound must not exceed the corresponding upper bound."))
	return DistributionUniformBox{d, T}(lo, hi - lo)
end

DistributionUniformBox(d::Integer, lower::Number, upper::Number) = begin
	return DistributionUniformBox(fill(lower, d), fill(upper, d))
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	DistributionCone{T} <: AbstractVectorDistribution{3, T}

Unit vectors uniformly distributed (per solid angle) inside a cone of half-opening angle `α` around a given axis, in 3D.
The angle `θ` between a sample and the axis satisfies `cos θ` uniform in `[cos α, 1]`, and the azimuth around the axis is uniform.
A half-opening angle of `π` yields isotropic directions.
The sampling is accurate for very narrow cones.

# Fields
- `rotation` [`SMatrix{3, 3, T, 9}`]: rotation taking the z axis onto the cone axis
- `oneMinusCosHalfAngle` [`T`]: `1 - cos α`

# Available constructors
- `DistributionCone(axis::VectorSpatial{3}, halfAngle)`: `halfAngle` in radians or as a `Unitful` angle, in `[0, π]`
"""
struct DistributionCone{T} <: AbstractVectorDistribution{3, T}
	rotation::SMatrix{3, 3, T, 9}
	oneMinusCosHalfAngle::T
end

DistributionCone(axis::VectorSpatial{3}, halfAngle::AngleType) = begin
	α = toRadians(halfAngle)
	zero(α) ≤ α ≤ π || throw(ArgumentError("The half-opening angle of the cone must be in [0, π]."))
	F = numericType(eltype(axis))
	zAxis = VectorSpatial(SVector{3, F}(0, 0, 1))
	R = getRotationMatrix(zAxis, axis)
	T = promote_type(eltype(R), typeof(α))
	return DistributionCone{T}(SMatrix{3, 3, T, 9}(R), T(2 * sin(α / 2) ^ 2))
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	DistributionGaussian{D, T} <: AbstractVectorDistribution{D, T}

Isotropic (spherical) Gaussian distribution of vectors: each component is independently normally distributed around the corresponding component of the mean, with the same standard deviation.
For instance, the velocities of particles in a thermal (Maxwell-Boltzmann) gas follow this distribution, with `standardDeviation = sqrt(kT / m)`.
The mean and standard deviation may carry units, in which case so do the samples.

# Fields
- `mean` [`SVector{D, T}`]: mean vector
- `standardDeviation` [`T`]: standard deviation of each component

# Available constructors
- `DistributionGaussian(mean::AbstractVector, standardDeviation::Number)`
- `DistributionGaussian(d::Integer, standardDeviation::Number)`: zero mean
"""
struct DistributionGaussian{D, T} <: AbstractVectorDistribution{D, T}
	mean::SVector{D, T}
	standardDeviation::T
end

DistributionGaussian(mean::AbstractVector, standardDeviation::Number) = begin
	d = length(mean)
	d ≥ 1 || throw(ArgumentError("The number of dimensions must be positive."))
	T = getCommonFloatType(eltype(mean), typeof(standardDeviation), "mean and standard deviation")
	σ = convert(T, standardDeviation)
	σ ≥ zero(σ) || throw(ArgumentError("The standard deviation must be non-negative."))
	return DistributionGaussian{d, T}(SVector{d, T}(mean), σ)
end

DistributionGaussian(d::Integer, standardDeviation::Number) = begin
	return DistributionGaussian(zeros(typeof(float(standardDeviation)), d), standardDeviation)
end



###################################################################################################
#                                     sampling functions                                          #
###################################################################################################


@doc """
	sampleVector(rng::AbstractRNG, d::AbstractVectorDistribution{D, T}) -> SVector{D, T}

Draw the components of one random vector from the distribution `d`.
This is the only method a new `AbstractVectorDistribution` needs to implement.
This function is *not* exported, as it is intended for internal use within the package.
"""
function sampleVector 
end

@inline sampleVector(rng::AbstractRNG, ::DistributionIsotropic{D, T}) where {D, T} = begin
	return sampleIsotropic(rng, Val(D), T)
end

@inline sampleVector(rng::AbstractRNG, d::DistributionUniformBall{D, T}) where {D, T} = begin
	F = numericType(T)
	direction = sampleIsotropic(rng, Val(D), F)
	return (d.radius * rand(rng, F) ^ (one(F) / D)) * direction
end

@inline sampleVector(rng::AbstractRNG, d::DistributionUniformBox{D, T}) where {D, T} = begin
	return d.lower + d.width .* rand(rng, SVector{D, numericType(T)})
end

@inline sampleVector(rng::AbstractRNG, d::DistributionCone{T}) where {T} = begin
	δ = rand(rng, T) * d.oneMinusCosHalfAngle # 1 - cos θ
	ρ = sqrt(δ * (2 - δ)) # sin θ, without cancellation for small θ
	s, c = sincospi(2 * rand(rng, T))
	return d.rotation * SVector{3, T}(ρ * c, ρ * s, 1 - δ)
end

@inline sampleVector(rng::AbstractRNG, d::DistributionGaussian{D, T}) where {D, T} = begin
	return d.mean + d.standardDeviation * randn(rng, SVector{D, numericType(T)})
end



# ----------------------------------------------------------------------------------------------- #
#
@doc """
	sampleIsotropic(rng::AbstractRNG, ::Val{D}, ::Type{T}) -> SVector{D, T}

Draw a unit vector uniformly distributed on the (D - 1)-sphere.
- 1D: ±1 with equal probability
- 2D: uniform azimuthal angle
- 3D: uniform azimuthal angle and uniform cosine of the polar angle
- ND: normalised vector of independent standard Gaussian components
This function is *not* exported, as it is intended for internal use within the package.
"""
@inline sampleIsotropic(rng::AbstractRNG, ::Val{1}, ::Type{T}) where {T} = begin
	return SVector{1, T}(rand(rng, Bool) ? one(T) : -one(T))
end

@inline sampleIsotropic(rng::AbstractRNG, ::Val{2}, ::Type{T}) where {T} = begin
	s, c = sincospi(2 * rand(rng, T))
	return SVector{2, T}(c, s)
end

@inline sampleIsotropic(rng::AbstractRNG, ::Val{3}, ::Type{T}) where {T} = begin
	μ = 2 * rand(rng, T) - 1
	s, c = sincospi(2 * rand(rng, T))
	ρ = sqrt(max(zero(T), 1 - μ * μ))
	return SVector{3, T}(ρ * c, ρ * s, μ)
end

@inline sampleIsotropic(rng::AbstractRNG, ::Val{D}, ::Type{T}) where {D, T} = begin
	while true
		g = randn(rng, SVector{D, T})
		n = norm(g)
		if n > zero(T)
			return g / n
		end
	end
end


# ----------------------------------------------------------------------------------------------- #
