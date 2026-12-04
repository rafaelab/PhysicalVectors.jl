export
	numberOfDimensions

public
	AbstractPhysicalVector,
	getComponents,
	getVectorKind


###################################################################################################
#                                        type definitions                                         #
###################################################################################################


@doc """
	AbstractPhysicalVector{D, T}

An abstract type representing a physical vector with a specific dimension `D` and element type `T`.\\
This type inherits from `AbstractVector{T}` and serves as a base type for defining vectors that have physical or geometric interpretations.

# Parameters
- `D`: dimension of the vector (e.g., 2 for 2D, 3 for 3D)
- `T`: type of the elements in the vector (e.g., `Float64`)

This type is intended to be extended by concrete implementations that define specific behaviours and properties of physical vectors.
For instance, `VectorSpatial` and `VectorLorentz` are such concrete sub-types.
"""
abstract type AbstractPhysicalVector{D, T} <: AbstractVector{T} end



# ----------------------------------------------------------------------------------------------- #
#
@doc """
	@physicalVectorConstructors(vector)

A macro that generates constructor methods for a custom `VectorXXX` sub-typing from `AbstractPhysicalVector`.
This macro is not exported and is intended for internal use within the package.
The generated constructors allow for the creation of `VectorXXX` instances from different input types, including:
1. Static Vectors (`SVector`, `MVector`, ...):
. Accepts a `StaticVector{D, T}` where `D` is the dimension and `T` is a subtype of `Number`.
. The input is stored as is; pass an `MVector` to obtain a mutable vector.
2. Abstract Vectors:
. Accepts an `AbstractVector{T}` where `T` is a subtype of `Number`.
. Converts the input vector to an immutable `SVector`.
3. Varargs:
. Accepts a variable number of arguments of type `T` (where `T` is a subtype of `Number`).
. Promotes the arguments to a common type and stores them in an immutable `SVector`.
`SVector`s are the default storage because operations on them do not allocate memory.
The components must share a concrete type: quantities of different physical dimensions (e.g., `1u"kg"` and `1u"m"`) throw an `ArgumentError`.
"""
macro physicalVectorConstructors(vector)
	quote

		$(esc(vector))(v::StaticVector{D, T}) where {D, T <: Number} = begin
			checkComponentType(T)
			return $(esc(vector)){D, T, typeof(v)}(v)
		end

		$(esc(vector))(v::AbstractVector{T}) where {T <: Number} = begin
			S = isconcretetype(T) ? T : mapreduce(typeof, promote_type, v; init = Union{})
			return $(esc(vector))(SVector{length(v), S}(v))
		end

		$(esc(vector))(vs::Number...) = begin
			return $(esc(vector))(SVector(promote(vs...)))
		end

	end
end


@doc """
	checkComponentType(::Type{T})

Check that the components of a physical vector have a concrete type.
A non-concrete type arises when mixing quantities of different physical dimensions (e.g., kilograms and metres), which would otherwise silently produce a slow and physically meaningless vector.
This function is neither exported nor public, as it is intended for internal use within the package.
"""
@inline checkComponentType(::Type{T}) where {T} = begin
	isconcretetype(T) && return nothing
	throw(ArgumentError("The components of a physical vector must have a common concrete type (got $(T)); quantities of different physical dimensions cannot be mixed."))
end



###################################################################################################
#                                         useful methods                                          #
###################################################################################################


Base.length(::AbstractPhysicalVector{D, T}) where {D, T} = D

Base.size(::AbstractPhysicalVector{D, T}) where {D, T} = (D, )

Base.eltype(::AbstractPhysicalVector{D, T}) where {D, T} = T

Base.getindex(v::AbstractPhysicalVector, i::Integer)  = v.vector[i]

Base.IndexStyle(::Type{<: AbstractPhysicalVector}) = IndexCartesian()

Base.setindex!(v::AbstractPhysicalVector, value, i::Integer) = begin
	# only for mutable storage (e.g., `MVector`)
	v.vector[i] = value
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	getComponents(v::AbstractPhysicalVector) -> StaticVector

Return the underlying static vector holding the components of a physical vector.
This function is *not* exported, as it is intended for internal use within the package.
"""
function getComponents
end


@doc """
	getVectorKind(v::AbstractPhysicalVector) -> UnionAll

Return the kind of a physical vector, i.e., its type without parameters (e.g., `VectorSpatial` or `FourMomentum`).
Vectors can only be added or subtracted if they are of the same kind.
Calling the kind on a static vector rebuilds a vector of the same kind (see `rebuildVector`).
This function is *not* exported, as it is intended for internal use within the package.
"""
function getVectorKind
end


@doc """
	rebuildVector(v::AbstractPhysicalVector, components::StaticVector) -> AbstractPhysicalVector

Build a vector of the same kind as `v` (e.g., `FourMomentum`) from new components.
The element type follows the new components, so that operations can promote types or change units.
This function is *not* exported, as it is intended for internal use within the package.
"""
@inline rebuildVector(v::AbstractPhysicalVector, components::StaticVector) = getVectorKind(v)(components)


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	numberOfDimensions(v::AbstractPhysicalVector{D, T}) -> D

Returns the number of dimensions of a given physical vector.
"""
@inline numberOfDimensions(::AbstractPhysicalVector{D, T}) where {D, T} = D



###################################################################################################
#                               implementation of concrete types                                  #
###################################################################################################


include("vector/spatial.jl")
include("vector/lorentz.jl")


# ----------------------------------------------------------------------------------------------- #


