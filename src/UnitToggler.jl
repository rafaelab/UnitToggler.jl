@doc """
	UnitToggler

A dispatch layer that lets one function serve both plain numbers, whose units are a convention of the caller, and Unitful.jl quantities, which carry their units.
[`getUnitSystem`](@ref) selects `UnitlessSystem()` or `UnitfullSystem()` from the types of the input, [`unitifyQuantity`](@ref) and [`attachUnit`](@ref) express values in either representation, and [`@unitToggler`](@ref) generates both methods of a function from one signature.
Unitful.jl is re-exported.
"""
module UnitToggler


using Reexport
@reexport using Unitful

import Unitful:
	AbstractQuantity,
	DimensionError,
	Units



include("types.jl")
include("utils.jl")
include("toggler.jl")


end # module
