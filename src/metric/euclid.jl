export 
	MetricEuclid


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	MetricEuclid

A structure representing an Euclidean metric in `D`-dimensional space. 
This metric is parameterised by:
- `D`: the dimensionality of the space
- `T`: the numeric type of the elements (e.g., `Float64`)
- `L`: the number of elements (`D * D`), needed for the tensor to be stored in a concrete type
This type is a subtype of `AbstractMetric{N, T}` and is used to represent and work with Euclidean metrics in a statically-typed manner.

# Fields
- `tensor` [`SMatrix{D, D, T, L}`]: a static matrix that defines the Euclidean metric

# Available constructors
- `MetricEuclid(m::AbstractMatrix{T})`: `m` must be symmetric and positive definite
- `MetricEuclid(d::Integer, ::Type{T})`
- `MetricEuclid(d::Integer)`
- `MetricEuclid()`
"""
struct MetricEuclid{D, T, L} <: AbstractMetric{D, T, MetricSignatureRiemannian}
	tensor::SMatrix{D, D, T, L}
end


MetricEuclid(m::AbstractMatrix{T}) where {T} = begin
	d = size(m, 1)
	nPositive, _ = getMetricEigenvalueSigns(m)
	nPositive == d || throw(ArgumentError("A Euclidean metric must be positive definite."))
	return MetricEuclid{d, T, d * d}(SMatrix{d, d, T}(m))
end

MetricEuclid(d::Integer, ::Type{T}) where {T <: AbstractFloat} = begin
	return MetricEuclid(Diagonal(ones(T, d)))
end

MetricEuclid(d::Integer) = MetricEuclid(d, Float64)

MetricEuclid() = MetricEuclid(1)


# ----------------------------------------------------------------------------------------------- #
