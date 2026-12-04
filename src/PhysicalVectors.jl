module PhysicalVectors

using LinearAlgebra
using Random
using StaticArrays
using Unitful
using Cosmonstants
using Cosmonstants.Constants
using UnitToggler


import Base:
	eltype,
	getproperty,
	ndims,
	length,
	size,
	rand,
	getindex,
	setindex!,
	IndexStyle

import LinearAlgebra:
	Diagonal,
	I,
	norm,
	normalize,
	dot,
	cross

import Random:
	AbstractRNG


	
include("unitsConstants.jl")
include("common.jl")
include("signatures.jl")
include("metric.jl")
include("vector.jl")
include("algebra.jl")
include("rotations.jl")
include("geometry.jl")
include("coordinates.jl")
include("random.jl")

end
