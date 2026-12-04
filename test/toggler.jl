@testset "Test unit toggler" begin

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
		@test getUnitSystem(1.0u"m") isa UnitfullSystem
		@test getUnitSystem(2u"km/s") isa UnitfullSystem
		@test getUnitSystem(u"s") isa UnitfullSystem
		@test getUnitSystem(u"m/s^2") isa UnitfullSystem
	end


	@testset "getUnitSystem from arrays" begin
		@test getUnitSystem([1., 2., 3.]) isa UnitlessSystem
		@test getUnitSystem([1. 2.; 3 4]) isa UnitlessSystem
		@test getUnitSystem(1:10) isa UnitlessSystem
		@test getUnitSystem(Real[1, 2.0]) isa UnitlessSystem
		@test getUnitSystem([1.0u"m", 2.0u"m"]) isa UnitfullSystem
		@test getUnitSystem([1.0u"m", 2.0u"s"]) isa UnitfullSystem # abstract element type
		@test getUnitSystem((1:3)u"K") isa UnitfullSystem
	end


	@testset "getUnitSystem unsupported inputs" begin
		@test_throws ArgumentError getUnitSystem(String)
		@test_throws ArgumentError getUnitSystem("m")
		@test_throws ArgumentError getUnitSystem(1.0 + 2.0im)
		@test_throws ArgumentError getUnitSystem(Any[1.0, 2.0])
		@test_throws ArgumentError getUnitSystem(nothing)
	end


	@testset "getUnitSystem is resolved at compile time" begin
		@test (@inferred getUnitSystem(1.0)) === UnitlessSystem()
		@test (@inferred getUnitSystem(1.0u"m")) === UnitfullSystem()
		@test (@inferred getUnitSystem(Float64)) === UnitlessSystem()
		@test (@inferred getUnitSystem([1.0u"m"])) === UnitfullSystem()
	end


	@testset "getUnitSystemModule is an extension point" begin
		@test getUnitSystemModule isa Function
		@test isempty(methods(getUnitSystemModule))
		@test_throws MethodError getUnitSystemModule(UnitlessSystem())
		@test_throws MethodError getUnitSystemModule(UnitfullSystem)
	end


	@testset "unitifyQuantity: unitfull system" begin
		uf = UnitfullSystem()
		@test unitifyQuantity(uf, 1.0u"km", u"m") === 1000.0u"m"
		@test unitifyQuantity(uf, 1u"MeV", u"J") ≈ 1.602176634e-13u"J"
		@test unit(unitifyQuantity(uf, 1.0u"cm", u"m")) == u"m"
		@test unitifyQuantity(uf, 2.0, NoUnits) == 2.0
		@test_throws Unitful.DimensionError unitifyQuantity(uf, 1.0u"s", u"m")
		@test_throws Unitful.DimensionError unitifyQuantity(uf, 1.0, u"m")
	end


	@testset "unitifyQuantity: unitless system" begin
		ul = UnitlessSystem()
		@test unitifyQuantity(ul, 1.0u"km", u"m") === 1000.0
		@test unitifyQuantity(ul, 1u"MeV", u"J") ≈ 1.602176634e-13
		@test unitifyQuantity(ul, 1.0u"MeV/c^2", u"kg") ≈ 1.78266192e-30 rtol = 1e-8
		@test unitifyQuantity(ul, 3.0, u"m") === 3.0
		@test unitifyQuantity(ul, 3, u"kg") === 3
		@test_throws Unitful.DimensionError unitifyQuantity(ul, 1.0u"s", u"m")
	end


	@testset "unitifyQuantity: consistency between systems" begin
		for x ∈ (1.0u"km", 2.5u"cm", 7u"mm")
			@test ustrip(unitifyQuantity(UnitfullSystem(), x, u"m")) ≈ unitifyQuantity(UnitlessSystem(), x, u"m")
		end
	end


	@testset "generic dispatch pattern" begin
		ℓ(U::UnitlessSystem) = 2.0
		ℓ(U::UnitfullSystem) = 2.0u"m"
		area(x) = x * ℓ(getUnitSystem(x))
		@test area(3.0) == 6.0
		@test area(3.0u"m") == 6.0u"m^2"
		@test area([1.0u"m", 2.0u"m"]) == [2.0, 4.0]u"m^2"
	end

end
