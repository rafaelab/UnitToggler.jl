module UnitToggler

using Reexport
@reexport using Unitful


import Base: 
	getproperty,
	eltype
import Unitful:
	AbstractQuantity,
	Units



include("types.jl")
include("utils.jl")
include("toggler.jl")



end # module
