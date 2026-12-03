export
	dot,
	cross,
	norm2,
	norm,
	norm²


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	dot

Defines the `dot` function, which is typically used to compute the dot product of two vectors. 
This is a placeholder definition and should be extended with specific methods for the desired types.
"""
function dot 
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	cross

Defines the `cross` function commonly used for vector products. 
This is a placeholder definition and should be extended with specific methods for the desired types.
"""
function cross 
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	norm2(v::AbstractPhysicalVector{D, T}) -> T
	norm2(v::AbstractPhysicalVector{D, T}, m::AbstractMetric{D, U, S}) -> T
	norm²(args...) -> T

Compute the squared norm of a Lorentz vector `v` using the default metric. 
The norm is defined as the square root of the dot product of the vector with itself.

# Input
- `v` [`AbstractPhysicalVector`]: the vector
- `m` [`AbstractMetric`]: the metric used to compute the dot product (optional)

# Output
- `T`: The computed norm2 of the Lorentz vector
"""
@inline norm2(v::AbstractPhysicalVector) = dot(v, v)
@inline norm2(v::AbstractPhysicalVector{D, T}, m::AbstractMetric{D, U, S}) where {D, T, U, S} = dot(v, v, m)

const norm² = norm2


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	norm(v::AbstractPhysicalVector{D, T}) -> T
	norm(v::AbstractPhysicalVector{D, T}, m::AbstractMetric{D, U, S}) -> T

Compute the norm of a Lorentz vector `v` using the default metric. 
The norm is defined as the square root of the dot product of the vector with itself.

# Input
- `v` [`VectorLorentz`]: the Lorentz vector whose norm is to be computed.

# Output
- `T`: The computed norm of the Lorentz vector
"""
@inline norm(v::AbstractPhysicalVector) = sqrt(norm²(v))
@inline norm(v::AbstractPhysicalVector, metric::AbstractMetric) = sqrt(norm²(v, metric))


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	throwIncompatibleVectors(operation::String, v1::AbstractPhysicalVector, v2::AbstractPhysicalVector)

Guards for physical vectors of incompatible kinds.
Without these, mixed calls fall through to the generic `AbstractVector` methods of `Base` and `LinearAlgebra`, which silently ignore the metric (e.g., a Euclidean `dot` between a spatial and
a Lorentz vector) or return plain arrays (e.g., `FourPosition + FourMomentum`).
Compatible combinations are handled by more specific methods defined for each vector type.
"""
@noinline throwIncompatibleVectors(operation::String, v1::AbstractPhysicalVector, v2::AbstractPhysicalVector) = begin
	throw(ArgumentError("`$(operation)` is not defined between $(nameof(typeof(v1))) and $(nameof(typeof(v2))); convert one of them explicitly."))
end

dot(v1::AbstractPhysicalVector, v2::AbstractPhysicalVector) = throwIncompatibleVectors("dot", v1, v2)
dot(v1::AbstractPhysicalVector, v2::AbstractPhysicalVector, ::AbstractMetric) = throwIncompatibleVectors("dot", v1, v2)


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	+(v1::AbstractPhysicalVector, v2::AbstractPhysicalVector)
	-(v1::AbstractPhysicalVector, v2::AbstractPhysicalVector)
	+(v::AbstractPhysicalVector), -(v::AbstractPhysicalVector)
	*(v::AbstractPhysicalVector, a::Number), *(a::Number, v::AbstractPhysicalVector)
	/(v::AbstractPhysicalVector, a::Number)

Vector-space operations, defined once for all physical vectors.
The result has the same kind as the input (e.g., `FourMomentum + FourMomentum` is a `FourMomentum`), with the element type promoted as needed.
Adding or subtracting vectors of different kinds (e.g., `FourPosition + FourMomentum`) throws an `ArgumentError`.

`VectorSpatial` and `VectorLorentz` additionally support the component-wise operations `v + a`, `a + v`, `v - a`, `a - v`, and `a / v` with a scalar `a`.
"""
@inline Base.:(+)(v1::AbstractPhysicalVector, v2::AbstractPhysicalVector) = begin
	getVectorKind(v1) === getVectorKind(v2) || throwIncompatibleVectors("+", v1, v2)
	length(v1) == length(v2) || throw(DimensionMismatch("Vector dimensions do not match."))
	return rebuildVector(v1, getComponents(v1) + getComponents(v2))
end

@inline Base.:(-)(v1::AbstractPhysicalVector, v2::AbstractPhysicalVector) = begin
	getVectorKind(v1) === getVectorKind(v2) || throwIncompatibleVectors("-", v1, v2)
	length(v1) == length(v2) || throw(DimensionMismatch("Vector dimensions do not match."))
	return rebuildVector(v1, getComponents(v1) - getComponents(v2))
end

@inline Base.:(+)(v::AbstractPhysicalVector) = v
@inline Base.:(-)(v::AbstractPhysicalVector) = rebuildVector(v, -getComponents(v))
@inline Base.:(*)(v::AbstractPhysicalVector, a::Number) = rebuildVector(v, getComponents(v) * a)
@inline Base.:(*)(a::Number, v::AbstractPhysicalVector) = rebuildVector(v, a * getComponents(v))
@inline Base.:(/)(v::AbstractPhysicalVector, a::Number) = rebuildVector(v, getComponents(v) / a)


@doc """
	VectorWithScalarOperations

Vector types that support component-wise operations with scalars (`v + a`, `a - v`, `a / v`, ...).
These operations are not covariant, so they are not provided for physical four-vectors such as `FourMomentum`.
This type is *not* exported, as it is intended for internal use within the package.
"""
const VectorWithScalarOperations = Union{VectorSpatial, VectorLorentz}

@inline Base.:(+)(v::VectorWithScalarOperations, a::Number) = rebuildVector(v, getComponents(v) .+ a)
@inline Base.:(+)(a::Number, v::VectorWithScalarOperations) = rebuildVector(v, a .+ getComponents(v))
@inline Base.:(-)(v::VectorWithScalarOperations, a::Number) = rebuildVector(v, getComponents(v) .- a)
@inline Base.:(-)(a::Number, v::VectorWithScalarOperations) = rebuildVector(v, a .- getComponents(v))
@inline Base.:(/)(a::Number, v::VectorWithScalarOperations) = begin
	return rebuildVector(v, restoreStorage(getComponents(v), transpose(a / getComponents(v))))
end


# ----------------------------------------------------------------------------------------------- #
#