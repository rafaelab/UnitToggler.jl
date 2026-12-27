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
Base.broadcastable(U::AbstractUnitSystem) = Ref(U)



# ----------------------------------------------------------------------------------------------- #
