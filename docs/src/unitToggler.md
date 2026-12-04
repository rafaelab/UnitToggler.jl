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

julia> getUnitSystem(1.)
UnitlessSystem()

julia> getUnitSystem(1. * u"m")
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

julia> speedOfLight(::UnitfullSystem) = 2.99792458e8 * u"m/s";

julia> restEnergy(mass) = mass * speedOfLight(getUnitSystem(mass)) ^ 2;

julia> restEnergy(1.)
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

julia> unitifyQuantity(UnitlessSystem(), 42., u"m")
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


## Generating both methods with `@unitToggler`

Calling `getUnitSystem` inside the function is enough when the arguments may be anything.
Often, however, you want the public method to *restrict* its arguments, e.g., to accept either a plain `Real` or a length, and nothing else.
Writing those two methods by hand is repetitive; `@unitToggler` generates them from a single signature.

In the signature, `Toggle{Unitless, Unitfull}` marks the types that differ between the two representations.
The macro creates one method with every `Toggle` replaced by its first parameter, and another with every `Toggle` replaced by its second parameter.
Both forward their arguments to a kernel function, by default the function name prefixed with an underscore, with the unit system prepended:
```jldoctest toggler
julia> _kineticEnergy(::UnitlessSystem, m, v) = m * v ^ 2 / 2;

julia> _kineticEnergy(::UnitfullSystem, m, v) = uconvert(u"J", m * v ^ 2 / 2);

julia> @unitToggler kineticEnergy(m::Toggle{Real, Unitful.Mass}, v::Toggle{Real, Unitful.Velocity})
kineticEnergy (generic function with 2 methods)

julia> kineticEnergy(2., 3.)
9.0

julia> kineticEnergy(2. * u"kg", 3. * u"m/s")
9.0 J
```
Mixing representations, or passing a quantity of the wrong dimension, is a `MethodError`, just as if the two methods had been written by hand:
```jldoctest toggler; filter = r"no method matching kineticEnergy\(.*\)"
julia> kineticEnergy(2. * u"kg", 3.)
ERROR: MethodError: no method matching kineticEnergy(::Quantity{Float64, 𝐌, Unitful.FreeUnits{(kg,), 𝐌, nothing}}, ::Float64)
[...]
```

The macro expansion is short and can be inspected with `@macroexpand`.
The example above is equivalent to:
```julia
function kineticEnergy end

@inline kineticEnergy(m::Real, v::Real) = _kineticEnergy(UnitlessSystem(), m, v)
@inline kineticEnergy(m::Unitful.Mass, v::Unitful.Velocity) = _kineticEnergy(UnitfullSystem(), m, v)
```
so there is no runtime overhead.

### Supported signatures

`Toggle` can appear anywhere a type can, and the rest of the signature is copied as is:
```julia
# defaults, varargs, and keyword arguments (keywords are forwarded by name)
@unitToggler f(x::Toggle{Real, Unitful.Length}, n::Int = 3; t::Toggle{Real, Unitful.Time} = 1., kwargs...)
@unitToggler g(xs::Toggle{Real, Unitful.Length}...)

# nested in parametric types, and in `where` clauses
@unitToggler h(v::AbstractVector{<: Toggle{Real, Unitful.Length}})
@unitToggler k(x::T, y::T) where {T <: Toggle{Real, Unitful.Length}}

# unnamed arguments and return types
@unitToggler p(x::Toggle{Real, Unitful.Length}, ::Type{T}) where {T <: AbstractFloat}
@unitToggler q(x::Toggle{Float64, Unitful.Length{Float64}})::Toggle{Float64, Unitful.Length{Float64}}
```

A different kernel can be given as a second argument (`kernel = name`, or just `name`), and a docstring placed before the macro call documents the generated function:
```julia
"""
	kineticEnergy(m, v)

Kinetic energy of a body of mass `m` and speed `v`, either as `Unitful` quantities or as plain S.I. numbers.
"""
@unitToggler kineticEnergy(m::Toggle{Real, Unitful.Mass}, v::Toggle{Real, Unitful.Velocity}) kernel = kineticEnergyKernel
```

Signatures without any `Toggle`, `Toggle` with a number of parameters other than two, and qualified function names (e.g., `Base.f`) are rejected with an `ArgumentError` when the macro is expanded.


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
