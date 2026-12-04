# Unit toggler

```@meta
DocTestSetup = quote
	using UnitToggler
end
```

Physical code often needs to run in two modes:

- with `Unitful.jl` quantities, for safety and readability;
- with plain numbers (S.I. values), for speed or for interoperability with code that does not understand units.

The toggler is the small layer that lets you move between those two representations without writing manual `if x isa Quantity` branches in every function.


## The basic idea

`getUnitSystem` inspects either a type or a value and returns a lightweight marker object:
- `UnitlessSystem()` for plain real numbers;
- `UnitfullSystem()` for `Unitful` quantities or units.

```jldoctest
julia> getUnitSystem(Float64)
UnitlessSystem()

julia> getUnitSystem(Unitful.Quantity)
UnitfullSystem()

julia> getUnitSystem(1.0)
UnitlessSystem()

julia> getUnitSystem(1.0u"m")
UnitfullSystem()

julia> getUnitSystem(u"m/s")
UnitfullSystem()
```
This is the central trick: the caller does not need to decide ahead of time whether a computation should use unit-carrying values or bare numbers.
The input type decides it.

Since the result depends only on the type of the input, it is resolved at compile time and costs nothing at runtime.


## A generic function pattern

The returned object is meant to be dispatched on.
Define one method per unit system for whatever depends on it, and let the input select the method:
```jldoctest pattern
julia> speedOfLight(::UnitlessSystem) = 2.99792458e8;

julia> speedOfLight(::UnitfullSystem) = 2.99792458e8u"m/s";

julia> restEnergy(mass) = mass * speedOfLight(getUnitSystem(mass))^2;

julia> restEnergy(1.0)
8.987551787368176e16

julia> restEnergy(1. * u"kg") |> u"J"
8.987551787368176e16 J
```
The body of `restEnergy` never mentions units explicitly.
It only asks for the appropriate system and lets dispatch do the rest.


## Types, values, and arrays

The toggler accepts more than one shape of input:
- a type such as `Float64` or `Unitful.Quantity`;
- a value such as `2.0` or `3.0u"s"`;
- an array, in which case the element type is inspected.
```jldoctest
julia> getUnitSystem([1.0, 2.0, 3.0])
UnitlessSystem()

julia> getUnitSystem([1.0 * u"m", 2.0 * u"m"])
UnitfullSystem()

julia> getUnitSystem([1.0 * u"m", 2.0 * u"s"]) # heterogeneous units are fine
UnitfullSystem()
```
This makes it convenient for vectorised or tabular workflows where the unit convention is carried by the array element type.


## Converting data between representations

Tabulated data frequently come with units that are not S.I. (e.g., masses in MeV/c², distances in km).
`unitifyQuantity(U, x, unit)` brings such data into the representation of the unit system `U`:
- for `UnitfullSystem`, `x` is converted to `unit`;
- for `UnitlessSystem`, `x` is converted to `unit` and stripped; a plain number is assumed to already be an S.I. value and is returned unchanged.

`unit` should be the S.I. unit of the quantity, so that the unitless representation is consistently S.I.
```jldoctest
julia> unitifyQuantity(UnitfullSystem(), 1. * u"km", u"m")
1000.0 m

julia> unitifyQuantity(UnitlessSystem(), 1. * u"km", u"m")
1000.0

julia> unitifyQuantity(UnitlessSystem(), 42.0, u"m")
42.0
```

Combined with `getUnitSystem`, this gives constants that follow the representation of the input:
```jldoctest
julia> const earthRadius = 6378.1 * u"km";

julia> heightAboveCentre(h) = h + unitifyQuantity(getUnitSystem(h), earthRadius, u"m");

julia> heightAboveCentre(100.0)
6.3782e6

julia> heightAboveCentre(100.0u"m")
6.3782e6 m
```

Incompatible dimensions are not silently accepted:
```jldoctest
julia> try
           unitifyQuantity(UnitlessSystem(), 1. * u"s", u"m")
       catch err
           err isa Unitful.DimensionError
       end
true
```


## `getUnitSystemModule`

Some packages (e.g., [Cosmonstants.jl](https://github.com/rafaelab/Cosmonstants.jl)) expose two parallel namespaces of quantities, one with units and one without.
`getUnitSystemModule` is the hook through which such packages map a unit system onto the corresponding module.
UnitToggler.jl itself does not provide any methods for it.


## What happens for unsupported inputs?

If the type is neither a plain real number nor a `Unitful` quantity/unit, the toggler throws an `ArgumentError`:
```jldoctest
julia> getUnitSystem("1 m")
ERROR: ArgumentError: Unsupported type for `getUnitSystem`: String.
[...]

julia> getUnitSystem(Any[1.0, 2.0])
ERROR: ArgumentError: Unsupported type for `getUnitSystem`: Any.
[...]
```
That failure mode is intentional: it prevents silent selection of the wrong representation.
