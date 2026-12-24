export
	UnitlessSystem,
	UnitfullSystem

public
	AbstractUnitSystem,
	ɄnitSys,
	UnitSys


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	AbstractUnitSystem

An abstract type representing a unit system.
It serves as a base type for specific unit system types, such as `UnitlessSystem` and `UnitfullSystem`.
"""
abstract type AbstractUnitSystem end


@doc """
	UnitlessSystem

A concrete type representing a unit system where quantities are plain numbers, without attached units.
Their units are a convention of the caller (e.g., S.I.), set by the units passed to [`unitifyQuantity`](@ref) and [`attachUnit`](@ref).
It is a subtype of `AbstractUnitSystem`.
"""
struct UnitlessSystem <: AbstractUnitSystem
end


@doc """
	UnitfullSystem

A concrete type representing a unit system where quantities carry their units, as `Unitful` quantities.
It is a subtype of `AbstractUnitSystem`.
"""
struct UnitfullSystem <: AbstractUnitSystem
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	ɄnitSys

The unitless system, `UnitlessSystem()`.
It is public but not exported, since several packages define a constant of the same name; bring it into scope with `using UnitToggler: ɄnitSys`.
"""
const ɄnitSys = UnitlessSystem()


@doc """
	UnitSys

The unitful system, `UnitfullSystem()`.
It is public but not exported, since several packages define a constant of the same name; bring it into scope with `using UnitToggler: UnitSys`.
"""
const UnitSys = UnitfullSystem()



# ----------------------------------------------------------------------------------------------- #
#
Base.broadcastable(U::AbstractUnitSystem) = Ref(U)


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	getproperty(U::AbstractUnitSystem, name::Symbol)

The property `name` of the module of the unit system `U`, [`getUnitSystemModule`](@ref)`(U)`: e.g., `getUnitSystem(x).c` is `Unitless.c` or `Unitfull.c`, according to the type of `x`.
Throws a `MethodError` if no module is defined for `U`.
"""
@inline Base.getproperty(U::AbstractUnitSystem, name::Symbol) = getproperty(getUnitSystemModule(U), name)



# ----------------------------------------------------------------------------------------------- #
