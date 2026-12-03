# ----------------------------------------------------------------------------------------------- #
#
const UnitType = Union{Unitful.AbstractQuantity, Unitful.Units}
const AngleType = Union{Real, Unitful.DimensionlessQuantity}


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	toRadians(θ::AngleType) -> AbstractFloat

Convert an angle to a plain floating-point number in radians.
Plain real numbers are assumed to be in radians already.
This function is *not* exported, as it is intended for internal use within the package.
"""
@inline toRadians(θ::Real) = float(θ)
@inline toRadians(θ::Unitful.DimensionlessQuantity) = float(Unitful.uconvert(Unitful.NoUnits, θ))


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
