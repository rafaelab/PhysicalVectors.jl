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
