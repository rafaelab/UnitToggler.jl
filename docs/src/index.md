# UnitToggler.jl

```@meta
DocTestSetup = quote
	using UnitToggler, Unitful
end
```

UnitToggler.jl is a tiny dispatch layer that lets one function work both with plain numbers (with units implied by convention) and with [Unitful.jl](https://github.com/PainterQubits/Unitful.jl) quantities, without writing manual `if x isa Quantity` branches.


## Highlights

- `UnitlessSystem` and `UnitfullSystem` are zero-size singleton types (subtypes of `AbstractUnitSystem`) used purely for dispatch.
- `getUnitSystem` maps a type, a value, an array, or several arguments onto one of these singletons; the choice is made at compile time.
- `unitifyQuantity` expresses a quantity in the representation of a given unit system (a `Unitful` quantity in a given unit, or its bare value in that unit); `attachUnit` does the same for a plain number given in a unit.
- `@unitToggler` generates the unitless and unitful methods of a function from a single signature, forwarding both to one kernel.
- `getUnitSystemModule` is an extension point for packages that provide parallel unitful and unitless namespaces; the properties of a unit system are forwarded to its module (e.g., `getUnitSystem(x).c`).
- `ɄnitSys` and `UnitSys` are public (unexported) constants holding the two singletons.


## Installation

```julia
julia> import Pkg

julia> Pkg.add(url = "https://github.com/rafaelab/UnitToggler.jl")
```


## Quick start

```jldoctest
julia> getUnitSystem(1.)
UnitlessSystem()

julia> getUnitSystem(1. * u"m")
UnitfullSystem()

julia> unitifyQuantity(UnitlessSystem(), 1. * u"km", u"m")
1000.0

julia> unitifyQuantity(UnitfullSystem(), 1. * u"km", u"m")
1000.0 m
```

See [Unit toggler](@ref) for a walkthrough and [API](@ref) for the reference.


## Building the docs

To build the documentation locally, run:
```bash
julia --project=docs -e 'using Pkg; Pkg.instantiate()'
julia --project=docs docs/make.jl
```
The generated output lands in `docs/build`.
