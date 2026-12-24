# Methods are generated at top level, in a module that only loads the exported API (checks hygiene).
module TogglerFixtures

	using UnitToggler

	# kernels record the unit system and the received arguments
	_single(U, x) = (U, x)
	_pair(U, x, y) = (U, x, y)
	_withDefault(U, x, n) = (U, x, n)
	_toggledDefault(U, x, y) = (U, x, y)
	_vararg(U, xs...) = (U, xs)
	_keywords(U, x; scale, extra...) = (U, x, scale, values(extra))
	_unnamed(U, x, ::Type{T}) where {T} = (U, T(ustrip(x)))
	_vector(U, v) = (U, sum(v))
	_parametric(U, x::T, y::T) where {T} = (U, T)
	_typed(U, x) = 2 * x
	_qualified(U, x) = U

	@unitToggler single(x::Toggle{Real, Unitful.Length})
	@unitToggler pair(x::Toggle{Real, Unitful.Length}, y::Integer)
	@unitToggler withDefault(x::Toggle{Real, Unitful.Length}, n::Int = 3)
	@unitToggler toggledDefault(x::Toggle{Real, Unitful.Length}, y::Toggle{Real, Unitful.Length} = Toggle{1., 1. * u"m"})
	@unitToggler vararg(xs::Toggle{Real, Unitful.Length}...)
	@unitToggler keywords(x::Toggle{Real, Unitful.Length}; scale::Toggle{Real, Unitful.Time} = Toggle{2., 2. * u"s"}, extra...)
	@unitToggler unnamed(x::Toggle{Real, Unitful.Length}, ::Type{T}) where {T <: AbstractFloat}
	@unitToggler vector(v::AbstractVector{<: Toggle{Real, Unitful.Length}})
	@unitToggler parametric(x::T, y::T) where {T <: Toggle{Real, Unitful.Length}}
	@unitToggler typed(x::Toggle{Float64, Unitful.Length{Float64}})::Toggle{Float64, Unitful.Length{Float64}}
	@unitToggler qualified(x::UnitToggler.Toggle{Real, Unitful.Length})

	# custom kernel
	customKernel(U, x) = (:custom, U, x)
	@unitToggler custom(x::Toggle{Real, Unitful.Length}) customKernel
	@unitToggler customKeyword(x::Toggle{Real, Unitful.Length}) kernel = customKernel

	# docstrings attach to the generated function
	"Documented toggled function."
	@unitToggler documented(x::Toggle{Real, Unitful.Length})
	_documented(U, x) = U

	# a function with its own unitful/unitless physics
	_kineticEnergy(::UnitlessSystem, m, v) = m * v ^ 2 / 2
	_kineticEnergy(::UnitfullSystem, m, v) = uconvert(u"J", m * v ^ 2 / 2)
	@unitToggler kineticEnergy(m::Toggle{Real, Unitful.Mass}, v::Toggle{Real, Unitful.Velocity})

end


@testset "@unitToggler" begin

	F = TogglerFixtures
	ul = UnitlessSystem()
	uf = UnitfullSystem()
	m = 1. * u"m"

	@testset "two methods are generated" begin
		@test length(methods(F.single)) == 2
		@test F.single(1.) === (ul, 1.)
		@test F.single(m) === (uf, m)
		@test_throws MethodError F.single(1. * u"s")
		@test_throws MethodError F.single("1")
	end

	@testset "non-toggled arguments are kept" begin
		@test F.pair(1., 2) === (ul, 1., 2)
		@test F.pair(m, 2) === (uf, m, 2)
		@test_throws MethodError F.pair(1., 2.)
	end

	@testset "default values" begin
		@test F.withDefault(1.) === (ul, 1., 3)
		@test F.withDefault(m) === (uf, m, 3)
		@test F.withDefault(m, 5) === (uf, m, 5)
		@test F.toggledDefault(2.) === (ul, 2., 1.)
		@test F.toggledDefault(m) === (uf, m, 1. * u"m")
		@test F.toggledDefault(m, 2m) === (uf, m, 2m)
		@test_throws MethodError F.toggledDefault(m, 2.)
	end

	@testset "varargs" begin
		@test F.vararg(1., 2.) === (ul, (1., 2.))
		@test F.vararg(m, 2m) === (uf, (m, 2m))
		@test_throws MethodError F.vararg(1., m)
	end

	@testset "keyword arguments" begin
		@test F.keywords(1.) === (ul, 1., 2., NamedTuple())
		@test F.keywords(1.; scale = 4) === (ul, 1., 4, NamedTuple())
		@test F.keywords(m) === (uf, m, 2. * u"s", NamedTuple())
		@test F.keywords(m; scale = 1. * u"s", a = 1) === (uf, m, 1. * u"s", (a = 1,))
		@test (@inferred F.keywords(m; scale = 1. * u"s")) === (uf, m, 1. * u"s", NamedTuple())
		@test_throws TypeError F.keywords(m; scale = 1.)
	end

	@testset "unnamed arguments and where clauses" begin
		@test F.unnamed(2, Float32) === (ul, 2f0)
		@test F.unnamed(2m, Float32) === (uf, 2f0)
		@test_throws MethodError F.unnamed(2, Int)
	end

	@testset "Toggle nested in parametric types" begin
		@test F.vector([1., 2.]) === (ul, 3.)
		@test F.vector([m, 2m]) === (uf, 3m)
		@test F.parametric(1., 2.) === (ul, Float64)
		@test F.parametric(m, 2m) === (uf, typeof(m))
		@test_throws MethodError F.parametric(1., m)
	end

	@testset "return type annotation" begin
		@test F.typed(1.) === 2.
		@test F.typed(m) === 2m
	end

	@testset "qualified Toggle, custom kernel, docstrings" begin
		@test F.qualified(1) === ul
		@test F.qualified(m) === uf
		@test F.custom(1.) === (:custom, ul, 1.)
		@test F.custom(m) === (:custom, uf, m)
		@test F.customKeyword(1.) === (:custom, ul, 1.)
		@test F.customKeyword(m) === (:custom, uf, m)
		@test F.documented(m) === uf
		@test occursin("Documented toggled function.", string(@doc F.documented))
	end

	@testset "physics example and inference" begin
		@test F.kineticEnergy(2., 3.) == 9.
		@test F.kineticEnergy(2. * u"kg", 3. * u"m/s") == 9. * u"J"
		@test (@inferred F.kineticEnergy(2., 3.)) === 9.
		@test (@inferred F.single(m)) === (uf, m)
	end

	@testset "invalid usage is rejected at expansion time" begin
		expand(ex) = macroexpand(@__MODULE__, ex)
		@test_throws ArgumentError expand(:(@unitToggler f(x::Real)))
		@test_throws ArgumentError expand(:(@unitToggler f))
		@test_throws ArgumentError expand(:(@unitToggler Base.f(x::Toggle{Real, Unitful.Length})))
		@test_throws ArgumentError expand(:(@unitToggler f(x::Toggle{Real})))
		@test_throws ArgumentError expand(:(@unitToggler f(x::Toggle)))
		@test_throws ArgumentError expand(:(@unitToggler f(x::Toggle{Real, Unitful.Length}) 1))
		@test_throws ArgumentError expand(:(@unitToggler f(x::Toggle{Real, Unitful.Length}) other = g))
		@test_throws ArgumentError expand(:(@unitToggler f((a, b)::Toggle{Real, Unitful.Length})))
	end

	@testset "methods that dispatch cannot tell apart are rejected" begin
		expand(ex) = macroexpand(@__MODULE__, ex)
		@test_throws ArgumentError expand(:(@unitToggler f(x::Real; t::Toggle{Real, Unitful.Time})))
		@test_throws ArgumentError expand(:(@unitToggler f(x::Real)::Toggle{Float64, Unitful.Length{Float64}}))
		@test_throws ArgumentError expand(:(@unitToggler f(x::Toggle{Real, Real})))
		@test_throws ArgumentError expand(:(@unitToggler f(x::Real, y::Toggle{Real, Unitful.Length} = Toggle{1., 1. * u"m"})))
		@test expand(:(@unitToggler f(xs::Toggle{Real, Unitful.Length}...))) isa Expr
		@test expand(:(@unitToggler f(x::T) where {T <: Toggle{Real, Unitful.Length}})) isa Expr
	end

end
