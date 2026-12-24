# UnitToggler.jl

[![Build Status](https://github.com/rafaelab/UnitToggler.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/rafaelab/UnitToggler.jl/actions/workflows/CI.yml)
[![Documentation](https://img.shields.io/badge/docs-stable-blue.svg)](https://rafaelab.github.io/UnitToggler.jl/)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

UnitToggler.jl is a tiny dispatch layer that lets one function work both with plain numbers (with units implied by convention) and with [Unitful.jl](https://github.com/PainterQubits/Unitful.jl) quantities, without manual `if x isa Quantity` branches.
It was originally part of [Cosmonstants.jl](https://github.com/rafaelab/Cosmonstants.jl).


## Installation

```julia
julia> import Pkg

julia> Pkg.add(url = "https://github.com/rafaelab/UnitToggler.jl")
```


## Quick start

```julia
julia> using UnitToggler

julia> getUnitSystem(1.0)
UnitlessSystem()

julia> getUnitSystem(1.0 * u"m")
UnitfullSystem()

julia> speedOfLight(::UnitlessSystem) = 2.99792458e8;

julia> speedOfLight(::UnitfullSystem) = 2.99792458e8 * u"m/s";

julia> restEnergy(mass) = mass * speedOfLight(getUnitSystem(mass)) ^ 2;

julia> restEnergy(1.0)
8.987551787368176e16

julia> restEnergy(1.0 * u"kg") |> u"J"
8.987551787368176e16 J

julia> unitifyQuantity(UnitlessSystem(), 1.0 * u"km", u"m")
1000.0
```

See the [documentation](https://rafaelab.github.io/UnitToggler.jl/) for details.
