# ----------------------------------------------------------------------------------------------- #
#
@testset "unit system types" begin
	@test UnitlessSystem <: AbstractUnitSystem
	@test UnitfullSystem <: AbstractUnitSystem
	@test UnitlessSystem() === UnitlessSystem()
	@test isbitstype(UnitlessSystem) && sizeof(UnitlessSystem) == 0
	@test isbitstype(UnitfullSystem) && sizeof(UnitfullSystem) == 0
end


@testset "getUnitSystem from types" begin
	@test getUnitSystem(Float64) isa UnitlessSystem
	@test getUnitSystem(Int32) isa UnitlessSystem
	@test getUnitSystem(Rational{Int}) isa UnitlessSystem
	@test getUnitSystem(Real) isa UnitlessSystem
	@test getUnitSystem(typeof(1 * u"m * A")) isa UnitfullSystem
	@test getUnitSystem(typeof(u"m / kg")) isa UnitfullSystem
	@test getUnitSystem(Unitful.Quantity) isa UnitfullSystem
	@test getUnitSystem(Unitful.AbstractQuantity) isa UnitfullSystem
end


@testset "getUnitSystem from values" begin
	@test getUnitSystem(1.0) isa UnitlessSystem
	@test getUnitSystem(1) isa UnitlessSystem
	@test getUnitSystem(π) isa UnitlessSystem
	@test getUnitSystem(true) isa UnitlessSystem
	@test getUnitSystem(1.0 * u"m") isa UnitfullSystem
	@test getUnitSystem(2. * u"km / s") isa UnitfullSystem
	@test getUnitSystem(u"s") isa UnitfullSystem
	@test getUnitSystem(u"m / s^2") isa UnitfullSystem
end


@testset "getUnitSystem from arrays" begin
	@test getUnitSystem([1., 2., 3.]) isa UnitlessSystem
	@test getUnitSystem([1. 2.; 3 4]) isa UnitlessSystem
	@test getUnitSystem(1:10) isa UnitlessSystem
	@test getUnitSystem(Real[1, 2.0]) isa UnitlessSystem
	@test getUnitSystem([1.0 * u"m", 2.0 * u"m"]) isa UnitfullSystem
	@test getUnitSystem([1.0 * u"m", 2.0 * u"s"]) isa UnitfullSystem # abstract element type
	@test getUnitSystem((1 : 3) * u"K") isa UnitfullSystem
end


@testset "getUnitSystem from array types" begin
	@test getUnitSystem(Vector{Float64}) isa UnitlessSystem
	@test getUnitSystem(Matrix{Int}) isa UnitlessSystem
	@test getUnitSystem(UnitRange{Int}) isa UnitlessSystem
	@test getUnitSystem(Vector{typeof(1.0 * u"m")}) isa UnitfullSystem
	@test getUnitSystem([[1.0, 2.0], [3.0]]) isa UnitlessSystem
	@test getUnitSystem([[1.0 * u"m"], [2.0 * u"m"]]) isa UnitfullSystem
end


@testset "getUnitSystem from complex numbers" begin
	@test getUnitSystem(1.0 + 2.0im) isa UnitlessSystem
	@test getUnitSystem(ComplexF32) isa UnitlessSystem
	@test getUnitSystem(im) isa UnitlessSystem
	@test getUnitSystem([1.0 + 2.0im]) isa UnitlessSystem
	@test getUnitSystem((1.0 + 2.0im) * u"m") isa UnitfullSystem
end


@testset "getUnitSystem with missing values" begin
	@test getUnitSystem([1.0, missing]) isa UnitlessSystem
	@test getUnitSystem([1.0 * u"m", missing]) isa UnitfullSystem
	@test getUnitSystem(Union{Missing, Int}) isa UnitlessSystem
	@test_throws ArgumentError getUnitSystem(missing)
	@test_throws ArgumentError getUnitSystem([missing, missing])
	@test_throws ArgumentError getUnitSystem(Union{Missing, String})
end


@testset "getUnitSystem from several arguments" begin
	@test getUnitSystem(1.0, 2) === UnitlessSystem()
	@test getUnitSystem(1.0, 2, [3.0, 4.0]) === UnitlessSystem()
	@test getUnitSystem(1.0 * u"kg", 2.0 * u"m/s", u"J") === UnitfullSystem()
	@test getUnitSystem(Float64, Int) === UnitlessSystem()
	@test_throws ArgumentError getUnitSystem(1.0, 2.0 * u"m")
	@test_throws ArgumentError getUnitSystem(1.0 * u"m", 2.0, 3.0)
	@test_throws ArgumentError getUnitSystem(1.0, "2")
end


@testset "getUnitSystem unsupported inputs" begin
	@test_throws ArgumentError getUnitSystem(String)
	@test_throws ArgumentError getUnitSystem("m")
	@test_throws ArgumentError getUnitSystem(Any[1.0, 2.0])
	@test_throws ArgumentError getUnitSystem(nothing)
	@test_throws ArgumentError getUnitSystem(Number)
	@test_throws ArgumentError getUnitSystem(Vector{<: Real})
	@test_throws ArgumentError getUnitSystem(3 * u"dB")
	@test_throws ArgumentError getUnitSystem(Union{})
	@test_throws ArgumentError getUnitSystem(Union{}[])
end


@testset "getUnitSystem is resolved at compile time" begin
	@test (@inferred getUnitSystem(1.0)) === UnitlessSystem()
	@test (@inferred getUnitSystem(1.0 * u"m")) === UnitfullSystem()
	@test (@inferred getUnitSystem(Float64)) === UnitlessSystem()
	@test (@inferred getUnitSystem([1.0 * u"m"])) === UnitfullSystem()
	@test (@inferred getUnitSystem(Vector{Float64})) === UnitlessSystem()
	@test (@inferred getUnitSystem([1.0, missing])) === UnitlessSystem()
	@test (@inferred getUnitSystem(1.0 + 2.0im)) === UnitlessSystem()
	@test (@inferred getUnitSystem(1.0, 2, 3f0)) === UnitlessSystem()
	@test (@inferred getUnitSystem(1.0 * u"kg", 2.0 * u"m/s", 3.0 * u"s")) === UnitfullSystem()
end


@testset "unit-system constants" begin
	@test UnitToggler.ɄnitSys === UnitlessSystem()
	@test UnitToggler.UnitSys === UnitfullSystem()
	@test Base.ispublic(UnitToggler, :ɄnitSys) && ! Base.isexported(UnitToggler, :ɄnitSys)
	@test Base.ispublic(UnitToggler, :UnitSys) && ! Base.isexported(UnitToggler, :UnitSys)
end


@testset "Unitful is re-exported" begin
	@test Base.isexported(UnitToggler, :uconvert)
	@test Base.isexported(UnitToggler, Symbol("@u_str"))
end


@testset "unit systems broadcast as scalars" begin
	@test unitifyQuantity.(UnitlessSystem(), [1.0, 2.0] * u"km", u"m") == [1000.0, 2000.0]
	@test unitifyQuantity.(UnitfullSystem(), [1.0, 2.0] * u"km", u"m") == [1000.0, 2000.0] * u"m"
	@test attachUnit.(UnitfullSystem(), [1.0, 2.0], u"m") == [1.0, 2.0] * u"m"
end


@testset "getUnitSystemModule is an extension point" begin
	@test getUnitSystemModule isa Function
	@test ! hasmethod(getUnitSystemModule, Tuple{Type{UnitlessSystem}})
	@test ! hasmethod(getUnitSystemModule, Tuple{Type{UnitfullSystem}})
	@test_throws MethodError getUnitSystemModule(UnitlessSystem())
	@test_throws MethodError getUnitSystemModule(UnitfullSystem)
	@test_throws MethodError UnitlessSystem().L
end


# a unit system of the tests only, so that `UnitlessSystem` and `UnitfullSystem` get no methods here
module _TestNamespace
	using Unitful
	const L = 2.0 * u"m"
end

struct _TestSystem <: AbstractUnitSystem
end

UnitToggler.getUnitSystemModule(::Type{_TestSystem}) = _TestNamespace


@testset "properties of a unit system are those of its module" begin
	getL(U) = U.L
	@test getUnitSystemModule(_TestSystem()) === _TestNamespace
	@test _TestSystem().L === _TestNamespace.L
	@test @inferred(getL(_TestSystem())) === 2.0 * u"m"
	@test_throws UndefVarError _TestSystem().nonexistent
end


@testset "unitifyQuantity: unitfull system" begin
	uf = UnitfullSystem()
	@test unitifyQuantity(uf, 1. * u"km", u"m") === 1000.0 * u"m"
	@test unitifyQuantity(uf, 1. * u"MeV", u"J") ≈ 1.602176634e-13 * u"J"
	@test unit(unitifyQuantity(uf, 1. * u"cm", u"m")) == u"m"
	@test unitifyQuantity(uf, 2., NoUnits) == 2.0
	@test_throws Unitful.DimensionError unitifyQuantity(uf, 1.0 * u"s", u"m")
	@test_throws Unitful.DimensionError unitifyQuantity(uf, 1.0, u"m")
end


@testset "unitifyQuantity: unitless system" begin
	ul = UnitlessSystem()
	@test unitifyQuantity(ul, 1.0 * u"km", u"m") === 1000.0
	@test unitifyQuantity(ul, 1. * u"MeV", u"J") ≈ 1.602176634e-13
	@test unitifyQuantity(ul, 1.0 * u"MeV/c^2", u"kg") ≈ 1.78266192e-30 rtol = 1e-8
	@test unitifyQuantity(ul, 3.0, u"m") === 3.0
	@test unitifyQuantity(ul, 3, u"kg") === 3
	@test_throws Unitful.DimensionError unitifyQuantity(ul, 1.0 * u"s", u"m")
end


@testset "unitifyQuantity: complex and missing values" begin
	@test unitifyQuantity(UnitlessSystem(), 1.0 + 2.0im, u"m") === 1.0 + 2.0im
	@test unitifyQuantity(UnitlessSystem(), (1.0 + 2.0im) * u"km", u"m") == 1000.0 + 2000.0im
	@test unitifyQuantity(UnitfullSystem(), (1.0 + 2.0im) * u"km", u"m") == (1000.0 + 2000.0im) * u"m"
	@test ismissing(unitifyQuantity(UnitlessSystem(), missing, u"m"))
	@test ismissing(unitifyQuantity(UnitfullSystem(), missing, u"m"))
	@test_throws Unitful.DimensionError unitifyQuantity(UnitfullSystem(), 1.0 + 2.0im, u"m")
end


@testset "unitifyQuantity: separate unitless and unitful units" begin
	d = 3.0 * u"km"
	@test unitifyQuantity(UnitfullSystem(), d, u"m", u"km") === d
	@test unitifyQuantity(UnitlessSystem(), d, u"m", u"km") === 3000.0
	@test unitifyQuantity(UnitfullSystem(), 1.0 * u"km", u"m", u"cm") === 100000.0 * u"cm"
	@test unitifyQuantity(UnitlessSystem(), 1.0 * u"km", u"m", u"cm") === 1000.0
	@test unitifyQuantity(UnitlessSystem(), 42.0, u"m", u"cm") === 42.0
	@test_throws Unitful.DimensionError unitifyQuantity(UnitfullSystem(), 1.0 * u"km", u"m", u"s")
	@test_throws Unitful.DimensionError unitifyQuantity(UnitlessSystem(), 1.0 * u"km", u"m", u"s")
	@test_throws Unitful.DimensionError unitifyQuantity(UnitlessSystem(), 42.0, u"m", u"s")
	@test (@inferred unitifyQuantity(UnitlessSystem(), 1.0 * u"km", u"m", u"cm")) === 1000.0
	@test (@inferred unitifyQuantity(UnitfullSystem(), 1.0 * u"km", u"m", u"cm")) === 100000.0 * u"cm"
end


@testset "unitifyQuantity: unitless representation in any units" begin
	@test unitifyQuantity(UnitlessSystem(), 1.0 * u"m", u"km") === 0.001
	@test unitifyQuantity(UnitlessSystem(), 2.0 * u"J", u"erg") ≈ 2.0e7 # 1 J = 10⁷ erg
	@test attachUnit(UnitfullSystem(), 3.0, u"km") === 3.0 * u"km"
	@test attachUnit(UnitlessSystem(), 3.0, u"km") === 3.0
	@test unitifyQuantity(UnitlessSystem(), attachUnit(UnitfullSystem(), 3.0, u"km"), u"km") === 3.0
end


@testset "unitifyQuantity: integer quantities become rationals" begin
	@test unitifyQuantity(UnitlessSystem(), 7 * u"mm", u"m") === 7 // 1000
	@test unitifyQuantity(UnitlessSystem(), 7.0 * u"mm", u"m") === 0.007
end


@testset "attachUnit" begin
	@test attachUnit(UnitfullSystem(), 2.0, u"J") === 2.0 * u"J"
	@test attachUnit(UnitlessSystem(), 2.0, u"J") === 2.0
	@test attachUnit(UnitfullSystem(), 3, u"kg") === 3 * u"kg"
	@test attachUnit(UnitlessSystem(), 1 + 2im, u"m") === 1 + 2im
	@test_throws MethodError attachUnit(UnitfullSystem(), 2.0 * u"J", u"J")
	@test_throws MethodError attachUnit(UnitlessSystem(), 2.0 * u"J", u"J")
	for x ∈ (0.5, 2.0, 1e-30)
		@test attachUnit(UnitlessSystem(), x, u"J") === unitifyQuantity(UnitlessSystem(), x * u"J", u"J")
		@test attachUnit(UnitfullSystem(), x, u"J") === unitifyQuantity(UnitfullSystem(), x * u"J", u"J")
	end
end


@testset "unitifyQuantity: consistency between systems" begin
	for x ∈ (1.0 * u"km", 2.5 * u"cm", 7 * u"mm")
		@test ustrip(unitifyQuantity(UnitfullSystem(), x, u"m")) ≈ unitifyQuantity(UnitlessSystem(), x, u"m")
	end
end


@testset "generic dispatch pattern" begin
	ℓ(::UnitlessSystem) = 2.0
	ℓ(::UnitfullSystem) = 2.0 * u"m"
	area(x) = x * ℓ(getUnitSystem(x))
	@test area(3.0) == 6.0
	@test area(3.0 * u"m") == 6.0 * u"m^2"
	@test area([1.0 * u"m", 2.0 * u"m"]) == [2.0, 4.0] * u"m^2"
end


# ----------------------------------------------------------------------------------------------- #
#
