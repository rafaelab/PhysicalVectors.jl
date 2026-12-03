@testset "Random vectors" begin

	n = 100_000

	@testset "Random interface" begin
		for d ∈ (DistributionIsotropic(3), DistributionUniformBall(2), DistributionUniformBox(2, 0., 1.), DistributionCone(VectorSpatial(0., 1., 0.), 0.2), DistributionGaussian(4, 1.))
			@test rand(d) isa eltype(d)
			@test rand(Random.Xoshiro(3), d) isa eltype(d)
			@test rand(Random.Xoshiro(3), d, 5) isa Vector{eltype(d)}
			@test rand(Random.Xoshiro(3), d) == rand(Random.Xoshiro(3), d)
			@test (@inferred rand(Random.Xoshiro(3), d)) isa VectorSpatial
		end
	end

	@testset "isotropic directions" begin
		rng = Random.Xoshiro(1)
		for dim ∈ 1 : 5
			d = DistributionIsotropic(dim)
			@test numberOfDimensions(d) == dim
			samples = rand(rng, d, n)
			@test all(v -> norm(v) ≈ 1, samples)
			@test norm(sum(samples) / n) < 0.02
			@test sum(v -> v[1] ^ 2, samples) / n ≈ 1 / dim atol = 0.01
		end
		@test Set(rand(rng, DistributionIsotropic(1), 100)) == Set([VectorSpatial(1.), VectorSpatial(-1.)])
		@test eltype(rand(rng, DistributionIsotropic(3, Float32))) == Float32
		@test_throws ArgumentError DistributionIsotropic(0)
	end

	@testset "uniform ball" begin
		rng = Random.Xoshiro(2)
		for dim ∈ (1, 2, 3, 4)
			samples = rand(rng, DistributionUniformBall(dim, 2.), n)
			@test all(v -> norm(v) ≤ 2., samples)
			# fraction inside half the radius is (1/2)^D for a uniform ball
			@test count(v -> norm(v) < 1., samples) / n ≈ 0.5 ^ dim atol = 0.01
			@test norm(sum(samples) / n) < 0.03
		end
		v = rand(rng, DistributionUniformBall(3, 5.0u"km"))
		@test unit(v[1]) == u"km"
		@test norm(v) ≤ 5.0u"km"
		@test_throws ArgumentError DistributionUniformBall(3, 0.)
		@test_throws ArgumentError DistributionUniformBall(0, 1.)
	end

	@testset "uniform box" begin
		rng = Random.Xoshiro(3)
		lower = VectorSpatial(-1., 0., 10.)
		upper = VectorSpatial(1., 0.5, 20.)
		samples = rand(rng, DistributionUniformBox(lower, upper), n)
		@test all(v -> all(lower .≤ v .< upper) , samples)
		@test sum(samples) / n ≈ (lower + upper) / 2 atol = 0.05
		cube = rand(rng, DistributionUniformBox(4, -1., 1.), n)
		@test all(v -> all(-1 .≤ v .< 1), cube)
		v = rand(rng, DistributionUniformBox([0., 0.] .* u"m", [1., 1.] .* u"km"))
		@test 0u"m" ≤ v[2] < 1u"km"
		@test_throws ArgumentError DistributionUniformBox([0., 1.], [1., 0.])
		@test_throws DimensionMismatch DistributionUniformBox([0., 0.], [1., 1., 1.])
		@test_throws ArgumentError DistributionUniformBox([0., 0.] .* u"m", [1., 1.] .* u"s")
	end

	@testset "cone" begin
		rng = Random.Xoshiro(4)
		axis = VectorSpatial(1., -2., 2.)
		k = collect(axis) / norm(axis)
		for α ∈ (1e-9, 1e-6, 0.1, 1., π / 2, 2.5)
			samples = rand(rng, DistributionCone(axis, α), n)
			# angle to the axis; atan(|v × k|, v ⋅ k) stays accurate for tiny angles, unlike acos(v ⋅ k)
			θ = [atan(norm(cross(collect(v), k)), dot(collect(v), k)) for v ∈ samples]
			@test all(v -> norm(v) ≈ 1, samples)
			@test all(t -> t ≤ α * (1 + 1e-6), θ)
			# cos θ is uniform in [cos α, 1], so the mean of 1 - cos θ = 2 sin²(θ / 2) is (1 - cos α) / 2 = sin²(α / 2)
			@test sum(t -> 2 * sin(t / 2) ^ 2, θ) / n ≈ sin(α / 2) ^ 2 rtol = 0.01
			# azimuth is uniform: the mean component perpendicular to the axis vanishes
			@test norm(sum(collect(v) - dot(collect(v), k) * k for v ∈ samples) / n) < 0.01 * sin(α) + 1e-15
		end
		samples = rand(rng, DistributionCone(axis, π), n)
		@test norm(sum(samples) / n) < 0.02
		@test rand(rng, DistributionCone(axis, 0.)) ≈ VectorSpatial(k)
		@test rand(rng, DistributionCone(VectorSpatial(0., 0., -1.), 30u"°")).z < -cos(π / 6) + 1e-12
		@test_throws ArgumentError DistributionCone(axis, -0.1)
		@test_throws ArgumentError DistributionCone(axis, 3.2)
		@test_throws ArgumentError DistributionCone(VectorSpatial(0., 0., 0.), 0.1)
	end

	@testset "Gaussian" begin
		rng = Random.Xoshiro(5)
		μ = VectorSpatial(1., -2., 3.)
		samples = rand(rng, DistributionGaussian(μ, 0.5), n)
		@test sum(samples) / n ≈ μ atol = 0.01
		for i ∈ 1 : 3
			@test sqrt(sum(v -> (v[i] - μ[i]) ^ 2, samples) / n) ≈ 0.5 atol = 0.01
		end
		v = rand(rng, DistributionGaussian(3, 300.0u"m/s"))
		@test unit(v[1]) == u"m/s"
		@test rand(rng, DistributionGaussian(μ, 0.)) == μ
		@test_throws ArgumentError DistributionGaussian(μ, -1.)
		@test_throws ArgumentError DistributionGaussian(μ, 1.0u"m/s")
		@test unit(rand(rng, DistributionGaussian(VectorSpatial([1., 2.] .* u"km/s"), 3.0u"m/s"))[1]) == u"m/s"
	end

end
