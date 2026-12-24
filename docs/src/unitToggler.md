# Unit toggler

```@meta
DocTestSetup = quote
	using UnitToggler
end
```

Physical code often needs to run in two modes:

- with `Unitful.jl` quantities, for safety and readability;
- with plain numbers, for speed or for interoperability with code that does not understand units.

The toggler is the small layer that lets you move between those two representations without writing manual `if x isa Quantity` branches in every function.

The distinction is between having units attached or not, not between unit systems.
Plain numbers are in whatever units the caller chooses (S.I., cgs, astronomical units, …); UnitToggler neither imposes nor records them.
What it requires is that formulas stay dimensionally explicit, writing every constant (e.g., the speed of light) rather than setting it to one, so that the same expression is valid in both representations.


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

The two instances are also available as the constants `ɄnitSys` (unitless) and `UnitSys` (unitful).
They are public but not exported, because several packages define constants of the same names; import them explicitly:
```julia
using UnitToggler: ɄnitSys, UnitSys
```


## Types, values, and arrays

The toggler accepts more than one shape of input:
- a type such as `Float64` or `Unitful.Quantity`;
- a value such as `2.0`, `1.0 + 2.0im` or `3.0u"s"`;
- an array or an array type, in which case the element type is inspected (recursively, for nested arrays).

Real and complex numbers are both unitless.
`missing` is ignored in the element type, so an array of measurements with gaps is classified by its other entries.
```jldoctest
julia> getUnitSystem([1.0, 2.0, 3.0])
UnitlessSystem()

julia> getUnitSystem(Vector{typeof(1.0 * u"m")})
UnitfullSystem()

julia> getUnitSystem([1.0, missing])
UnitlessSystem()

julia> getUnitSystem([1.0 * u"m", 2.0 * u"s"]) # heterogeneous units: unitful, with an abstract element type
UnitfullSystem()
```
This makes it convenient for vectorised or tabular workflows where the unit convention is carried by the array element type.
An array with heterogeneous units, however, has an abstract element type: `getUnitSystem` still resolves it at compile time, but code that computes with its elements is type-unstable and slow.


## Several arguments

With several arguments, `getUnitSystem` returns the unit system they share, and rejects a mixture of plain numbers and quantities:
```jldoctest
julia> getUnitSystem(2.0 * u"kg", 3.0 * u"m/s")
UnitfullSystem()

julia> getUnitSystem(2.0, 3.0 * u"m/s")
ERROR: ArgumentError: `getUnitSystem` received arguments in different unit systems: `UnitlessSystem()` and `UnitfullSystem()`.
[...]
```
This replaces checks such as `getUnitSystem(x) ≠ getUnitSystem(y) && throw(…)` in functions that take several quantities.


## Converting data between representations

Tabulated data frequently come in units other than those of the computation (e.g., masses in MeV/c², distances in km).
`unitifyQuantity(U, x, unit)` brings such data into the representation of the unit system `U`:
- for `UnitfullSystem`, `x` is converted to `unit`;
- for `UnitlessSystem`, `x` is converted to `unit` and stripped; a plain number is assumed to be already in `unit` and is returned unchanged.

`unit` thus sets the units of the unitless representation; choose it consistently across a computation.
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

### Plain numbers, other output units, and broadcasting

The unitless system takes a plain number to be already in `unit`, but the unitful system rejects it with a `Unitful.DimensionError`, since a bare number has no unit to convert from.
To give a plain number a unit, use `attachUnit`, which equals `unitifyQuantity(U, x * unit, unit)`:
```jldoctest
julia> attachUnit(UnitfullSystem(), 2.0, u"J")
2.0 J

julia> attachUnit(UnitlessSystem(), 2.0, u"J")
2.0
```

With four arguments, `unitifyQuantity(U, x, unitUnitless, unitUnitfull)` expresses the unitless output in `unitUnitless` and the unitful output in `unitUnitfull`; this is useful, e.g., for distances kept in Mpc (from UnitfulAstro.jl) but stripped in m.
Both units must have the same dimensions.
```jldoctest
julia> unitifyQuantity(UnitfullSystem(), 1.0 * u"km", u"m", u"cm")
100000.0 cm

julia> unitifyQuantity(UnitlessSystem(), 1.0 * u"km", u"m", u"cm")
1000.0
```

Unit systems behave as scalars under broadcasting:
```jldoctest
julia> unitifyQuantity.(UnitlessSystem(), [1.0, 2.0] * u"km", u"m")
2-element Vector{Float64}:
 1000.0
 2000.0
```

### Caveats

Nothing checks that the units of the unitless representation are consistent: a value stripped in km added to one stripped in m, or to a constant given in m, is silently wrong.
The same holds for plain numbers combined with constants from another package (e.g., through `getUnitSystemModule`): their units must be those of the constants.

Unitful converts integer quantities exactly, so they become `Rational`s when the conversion factor is not an integer:
```jldoctest
julia> unitifyQuantity(UnitlessSystem(), 7 * u"mm", u"m")
7//1000
```
This is exact, but slow, and further arithmetic can overflow (`(7 // 1000) ^ 7` throws an `OverflowError`); prefer floating-point quantities in numerical code.

Units are part of the type of a quantity, so pass them as literals or constants, such as `u"m"`: a unit known only at run time makes the result type-unstable.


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
# defaults, varargs, and keyword arguments (keywords are forwarded by name; a toggled default is toggled too)
@unitToggler f(x::Toggle{Real, Unitful.Length}, n::Int = 3; t::Toggle{Real, Unitful.Time} = Toggle{1., 1. * u"s"}, kwargs...)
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

Kinetic energy of a body of mass `m` and speed `v`, either as `Unitful` quantities or as plain numbers in consistent units (e.g., kg and m/s, giving J).
"""
@unitToggler kineticEnergy(m::Toggle{Real, Unitful.Mass}, v::Toggle{Real, Unitful.Velocity}) kernel = kineticEnergyKernel
```

Signatures without any `Toggle`, `Toggle` with a number of parameters other than two, qualified function names (e.g., `Base.f`), and signatures whose two methods dispatch cannot tell apart (see below) are rejected with an `ArgumentError` when the macro is expanded.

### Defaults, dispatch, and the unitless type

The macro only rewrites syntax, and three rules follow from this.

- *Defaults are shared.*
  The default of a toggled argument is copied to both methods, so it must be toggled too, writing `Toggle{a, b}` in value position: `t::Toggle{Real, Unitful.Time} = Toggle{1., 1. * u"s"}`.
  With a plain default, `t::Toggle{Real, Unitful.Time} = 1.`, the unitful method fails whenever `t` is omitted.
- *Dispatch must tell the two methods apart.*
  Keyword arguments and return types take no part in dispatch, and the methods generated for omitted default arguments drop those arguments.
  `Toggle` must therefore change the type of at least one positional argument without a default value; otherwise the second method would overwrite the first, and the macro throws an `ArgumentError` instead.
  For example, `@unitToggler f(x::Real; t::Toggle{Real, Unitful.Time})` is rejected, since both methods would be `f(x::Real)`.
- *The unitless type must exclude quantities.*
  `Unitful.Quantity <: Number`, so with `Toggle{Number, Unitful.Length}` a quantity of the wrong dimension, such as `1.0u"s"`, silently selects the unitless method.
  Use `Real` (or `Complex`, or a concrete type) for the unitless representation.


## `getUnitSystemModule`

Some packages (e.g., [Cosmonstants.jl](https://github.com/rafaelab/Cosmonstants.jl)) expose two parallel namespaces of quantities, one with units and one without.
`getUnitSystemModule` is the hook through which such packages map a unit system onto the corresponding module.
UnitToggler.jl itself does not map any unit system onto a module.

A package with modules `Unitless` and `Unitfull` defines the methods for the two types:
```julia
UnitToggler.getUnitSystemModule(::Type{UnitlessSystem}) = Unitless
UnitToggler.getUnitSystemModule(::Type{UnitfullSystem}) = Unitfull
```
The method for instances follows, and so does property access: the properties of a unit system are those of its module.
A formula can therefore take its constants from the unit system of its input,
```julia
restEnergy(m) = m * getUnitSystem(m).c ^ 2
```
where `getUnitSystem(m).c` is `Unitless.c` for a plain number and `Unitfull.c` for a `Unitful` quantity.
The units of the plain numbers must then be those of the constants in `Unitless` (see [Caveats](@ref)).

Only one package in a session can map a given unit system onto a module: a second package defining the same methods would overwrite those of the first.


## What happens for unsupported inputs?

If the type is neither a plain real number nor a `Unitful` quantity/unit, the toggler throws an `ArgumentError`:
```jldoctest
julia> getUnitSystem("1 m")
ERROR: ArgumentError: Unsupported type for `getUnitSystem`: String.
[...]

julia> getUnitSystem(Any[1.0, 2.0])
ERROR: ArgumentError: Unsupported type for `getUnitSystem`: Vector{Any}, whose element type is `Any`.
[...]
```
That failure mode is intentional: it prevents silent selection of the wrong representation.

To support a type of your own, add a method for the type, not for its values:
```julia
UnitToggler.getUnitSystem(::Type{<: MyMeasure{T}}) where {T} = getUnitSystem(T)
```
The methods for values (`getUnitSystem(x)`) and for arrays then follow.
A method for values alone, `getUnitSystem(x::MyMeasure)`, leaves `getUnitSystem([x₁, x₂])` unsupported, since arrays are resolved through their element type.
