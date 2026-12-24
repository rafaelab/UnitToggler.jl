export
	attachUnit,
	getUnitSystem,
	unitifyQuantity


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	getUnitSystem(::Type{T}) where {T}
	getUnitSystem(x)
	getUnitSystem(x, y, rest...)

Returns the unit system (`UnitfullSystem()` or `UnitlessSystem()`) corresponding to the type `T`, or to the type of `x`.
It acts as a dispatcher for functions that depend on the unit system.
The result depends only on types, so it is resolved at compile time.

- `Real` types return `UnitlessSystem()`.
- `Unitful.AbstractQuantity` and `Unitful.Units` types return `UnitfullSystem()`, including `NoUnits` and quantities with dimensionless units (e.g., `1.0 * u"m" / u"km"`).
- Array types return the unit system of their element type (`eltype`), recursively: `Vector{Float64}` and `[1.0, 2.0]` both give `UnitlessSystem()`.
- Any other type throws an `ArgumentError`: e.g., `String`, `Complex`, `Missing`, `Number`, `Any`, and logarithmic quantities such as `3 * u"dB"`; so does an array of such elements (e.g., `[1.0, missing]` or `Any[1.0]`).

With several arguments, it returns the unit system shared by all of them, and throws an `ArgumentError` if they mix plain numbers and `Unitful` quantities.

To support a new type, add a method for the type, `getUnitSystem(::Type{<: MyType})`, rather than for its values: the methods for values and for arrays then follow.

# Exceptions
- `ArgumentError` for an unsupported type, or for arguments in different unit systems

# Example
```julia
getUnitSystem(1.0) # UnitlessSystem()
getUnitSystem(Vector{typeof(1.0 * u"m")}) # UnitfullSystem()
getUnitSystem(2.0 * u"kg", 3.0 * u"m/s") # UnitfullSystem()
getUnitSystem(2.0, 3.0 * u"m/s") # ArgumentError
```
"""
@inline getUnitSystem(::Type{T}) where {T <: Real} = UnitlessSystem()
@inline getUnitSystem(::Type{T}) where {T <: AbstractQuantity} = UnitfullSystem()
@inline getUnitSystem(::Type{T}) where {T <: Units} = UnitfullSystem()
@inline getUnitSystem(::Type{T}) where {T <: AbstractArray} = getUnitSystem(eltype(T))
@inline getUnitSystem(::Type{T}) where {T} = throw(ArgumentError("Unsupported type for `getUnitSystem`: $(T)."))
@inline getUnitSystem(x) = getUnitSystem(typeof(x))
@inline getUnitSystem(x, y, rest...) = _getCommonUnitSystem(getUnitSystem(x), getUnitSystem(y, rest...))


@inline _getCommonUnitSystem(U₁::U, ::U) where {U <: AbstractUnitSystem} = U₁
function _getCommonUnitSystem(U₁::AbstractUnitSystem, U₂::AbstractUnitSystem)
	throw(ArgumentError("`getUnitSystem` received arguments in different unit systems: `$(U₁)` and `$(U₂)`."))
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	unitifyQuantity(U, x, unit)
	unitifyQuantity(U, x, unitUnitless, unitUnitfull)

Express the quantity `x` in the representation of the unit system `U`, in the units `unit`.
For `UnitfullSystem`, `x` is converted to `unit` (a `Unitful` quantity with a concrete type, whatever the units of `x`).
For `UnitlessSystem`, a `Unitful` quantity is converted to `unit` and stripped, and a plain number, taken to be already in `unit`, is returned unchanged.
This is how tabulated `Unitful` data (e.g., masses in MeV/c²) enter the unitless representation, in whichever units the computation uses.
With four arguments, the unitless output is in `unitUnitless` and the unitful output in `unitUnitfull` (e.g., distances stripped in m but kept in Mpc); both units must have the same dimensions.

The units of the unitless representation are a convention of the caller, set by `unit`: UnitToggler neither imposes nor records them.
Keep them consistent within a computation: a value stripped in km added to one stripped in m, or to a constant given in m, is silently wrong.

Plain numbers are treated asymmetrically: the unitless system takes them as values already in `unit`, but the unitful system rejects them with a `Unitful.DimensionError` (unless `unit` is dimensionless), since a bare number has no unit to convert from.
To give a plain number a unit, use [`attachUnit`](@ref).
Only real values are accepted: complex numbers, complex quantities, and `missing` are rejected with a `MethodError`.

Integer quantities become `Rational` when the conversion factor is not an integer (e.g., `7u"mm"` in `u"m"` is `7//1000`); this is exact, but slow and liable to an `OverflowError` in further arithmetic, so prefer floating-point quantities.
Pass `unit` as a literal or a constant (e.g., `u"m"`): units are part of the type of a quantity, so a unit known only at run time makes the result type-unstable.

# Input
- `U` [`AbstractUnitSystem`]: the unit system of the output
- `x` [`Real`, `Unitful.AbstractQuantity{<: Real}`]: the quantity
- `unit` [`Unitful.Units`]: the units of the output, in either system
- `unitUnitless` [`Unitful.Units`]: the units of the unitless output, with four arguments
- `unitUnitfull` [`Unitful.Units`]: the units of the unitful output, with four arguments

# Output
- `Unitful.Quantity` in `unit` (or `unitUnitfull`), for `UnitfullSystem`
- `Real`, the value in `unit` (or `unitUnitless`), for `UnitlessSystem`

# Exceptions
- `Unitful.DimensionError` if `x` and the target unit have different dimensions, if `unitUnitless` and `unitUnitfull` do, or if `x` is a plain number and `U` is `UnitfullSystem`
- `MethodError` if `x` is not real (e.g., a complex number, a complex quantity, or `missing`)

# Example
```julia
unitifyQuantity(UnitfullSystem(), 1.0u"km", u"m") # 1000.0 m
unitifyQuantity(UnitlessSystem(), 1.0u"km", u"m") # 1000.0
unitifyQuantity(UnitlessSystem(), 1.0u"m", u"km") # 0.001
```
"""
@inline unitifyQuantity(::UnitfullSystem, x::Union{Real, AbstractQuantity{<: Real}}, unit::Units) = uconvert(unit, x)
@inline unitifyQuantity(::UnitlessSystem, x::AbstractQuantity{<: Real}, unit::Units) = ustrip(unit, x)
@inline unitifyQuantity(::UnitlessSystem, x::Real, ::Units) = x
@inline unitifyQuantity(U::UnitfullSystem, x, unitUnitless::Units, unitUnitfull::Units) = (_checkSameDimensions(unitUnitless, unitUnitfull); unitifyQuantity(U, x, unitUnitfull))
@inline unitifyQuantity(U::UnitlessSystem, x, unitUnitless::Units, unitUnitfull::Units) = (_checkSameDimensions(unitUnitless, unitUnitfull); unitifyQuantity(U, x, unitUnitless))



@inline _checkSameDimensions(unit₁::Units, unit₂::Units) = dimension(unit₁) == dimension(unit₂) || throw(DimensionError(unit₁, unit₂))


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	attachUnit(U, x, unit)

Express the plain number `x`, a value in `unit`, in the representation of the unit system `U`: `x * unit` for `UnitfullSystem`, and `x` itself for `UnitlessSystem`.
It is the counterpart of [`unitifyQuantity`](@ref) for plain numbers, and equals `unitifyQuantity(U, x * unit, unit)`; as there, `unit` sets the units of the unitless representation.
A `Unitful` quantity already has a unit and is rejected with a `MethodError`; use `unitifyQuantity` for it.

# Input
- `U` [`AbstractUnitSystem`]: the unit system of the output
- `x` [`Real`]: the value of the quantity, in `unit`
- `unit` [`Unitful.Units`]: the units of `x`

# Output
- `Unitful.Quantity` in `unit`, for `UnitfullSystem`
- `x`, for `UnitlessSystem`

# Exceptions
- `MethodError` if `x` is not a real number (e.g., a `Unitful` quantity, a complex number, or `missing`)

# Example
```julia
attachUnit(UnitfullSystem(), 2.0, u"J") # 2.0 J
attachUnit(UnitlessSystem(), 2.0, u"J") # 2.0
```
"""
@inline attachUnit(::UnitfullSystem, x::Real, unit::Units) = x * unit
@inline attachUnit(::UnitlessSystem, x::Real, ::Units) = x



# ----------------------------------------------------------------------------------------------- #
