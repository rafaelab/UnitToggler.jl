export
	getUnitSystem,
	getUnitSystemModule,
	unitifyQuantity,
	numericType


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	getUnitSystem(::Type{T}) where {T}
	getUnitSystem(x)
	getUnitSystem(::AbstractArray{T}) where {T}

Returns the unit system (`UnitfullSystem()` or `UnitlessSystem()`) corresponding to the type `T`, or to the type of `x`.
For arrays, the element type is inspected.
It acts as a dispatcher for functions that depend on the unit system.

- `Real` types return `UnitlessSystem()`.
- `Unitful.AbstractQuantity` and `Unitful.Units` types return `UnitfullSystem()`.
- Any other type throws an `ArgumentError`.
"""
@inline getUnitSystem(::Type{T}) where {T <: Real} = UnitlessSystem()
@inline getUnitSystem(::Type{T}) where {T <: AbstractQuantity} = UnitfullSystem()
@inline getUnitSystem(::Type{T}) where {T <: Units} = UnitfullSystem()
@inline getUnitSystem(::AbstractArray{T, N}) where {T, N} = getUnitSystem(T)
@inline getUnitSystem(::Type{T}) where {T} = throw(ArgumentError("Unsupported type for `getUnitSystem`: $(T)."))
@inline getUnitSystem(x) = getUnitSystem(typeof(x))


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	getUnitSystemModule(::Type{<: AbstractUnitSystem})
	getUnitSystemModule(::AbstractUnitSystem)

Returns the module holding the quantities associated with a given `AbstractUnitSystem` type or instance.

UnitToggler.jl does not define any such module itself, so this function has no methods here.
It is an extension point for packages that provide parallel unitful and unitless namespaces of quantities (e.g., `MyModule.Unitfull` and `MyModule.Unitless`).
Calling it without such a package loaded throws a `MethodError`.
"""
function getUnitSystemModule 
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	unitifyQuantity(U, x, unit)

Express the quantity `x` in the representation of the unit system `U`.
For `UnitfullSystem`, `x` is converted to `unit` (a `Unitful` quantity with a concrete type, whatever the units of `x`).
For `UnitlessSystem`, a `Unitful` quantity is stripped after conversion to `unit`, and a plain number, already an S.I. value, is returned unchanged.
This is how tabulated `Unitful` data (e.g., masses in MeV/c²) enter the unitless representation; `unit` must be the S.I. unit of the quantity.

# Input
- `U` [`AbstractUnitSystem`]: the unit system of the output
- `x` [`Real`, `Unitful.Quantity`]: the quantity
- `unit` [`Unitful.Units`]: the S.I. unit of the quantity

# Output
- `Unitful.Quantity` in `unit`, for `UnitfullSystem`
- `Real` (S.I. value), for `UnitlessSystem`
"""
@inline unitifyQuantity(::UnitfullSystem, x, unit::Units) = uconvert(unit, x)
@inline unitifyQuantity(::UnitlessSystem, x::AbstractQuantity, unit::Units) = ustrip(unit, x)
@inline unitifyQuantity(::UnitlessSystem, x::Real, ::Units) = x



# ----------------------------------------------------------------------------------------------- #
#
@doc """
	numericType(::Type{T}) -> Type

Return the plain floating-point type underlying `T` (e.g., `Float64` for both `Float64` and a `Unitful` quantity in metres with `Float64` values).
This function is *not* exported, as it is intended for internal use within the package.
"""
@inline numericType(::Type{T}) where {T} = typeof(float(one(T)))



# ----------------------------------------------------------------------------------------------- #
