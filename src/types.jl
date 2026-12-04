export
	UnitlessSystem,
	UnitfullSystem

public
	AbstractUnitSystem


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

A concrete type representing a unit system where quantities are dimensionless (unitless).
It is a subtype of `AbstractUnitSystem`.
"""
struct UnitlessSystem <: AbstractUnitSystem 
end

@doc """
	UnitfullSystem

A concrete type representing a unit system where quantities have units.
It is a subtype of `AbstractUnitSystem`.
"""
struct UnitfullSystem <: AbstractUnitSystem 
end


# ----------------------------------------------------------------------------------------------- #
#
Base.getproperty(::UnitlessSystem, s::Symbol) = getproperty(Unitless, s)
Base.getproperty(::UnitfullSystem, s::Symbol) = getproperty(Unitfull, s)


# ----------------------------------------------------------------------------------------------- #
