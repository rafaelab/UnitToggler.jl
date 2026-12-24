export
	@unitToggler


# ----------------------------------------------------------------------------------------------- #
#
@doc raw"""
	@unitToggler f(args...; kwargs...)
	@unitToggler f(args...; kwargs...) kernel = name
	@unitToggler f(args...; kwargs...) name

Generate the unitless and the unitful methods of `f` from a single signature.
Every occurrence of `Toggle{Unitless, Unitfull}` in the signature is a placeholder: the first generated method replaces it by `Unitless`, the second by `Unitfull`.
Both methods forward all their arguments to `kernel` (by default `_f`), prepending the corresponding unit system:

	f(args...; kwargs...) = kernel(UnitlessSystem(), args...; kwargs...)   # with Toggle{A, B} → A
	f(args...; kwargs...) = kernel(UnitfullSystem(), args...; kwargs...)   # with Toggle{A, B} → B

The kernel is written once, taking the unit system as its first argument, and is responsible for the actual computation (e.g., by dispatching on the system or by using [`unitifyQuantity`](@ref)).

`Toggle` may appear anywhere in a type: in positional and keyword arguments, nested in parametric types (e.g., `AbstractVector{<: Toggle{Real, AbstractQuantity}}`), in `where` bounds, and in the return type.
The signature may also contain default values, varargs, keyword arguments, unnamed arguments (e.g., `::Type{T}`), `where` clauses, and a return type annotation.
A docstring placed before the macro call documents `f`.

`Toggle` is not a type: it only exists as syntax inside `@unitToggler`, and it is substituted in the whole signature, default values included.
Default values are copied to both methods, so the default of a toggled argument must be toggled too: `t::Toggle{Real, Unitful.Time} = Toggle{1., 1. * u"s"}`.
A plain default, such as `t::Toggle{Real, Unitful.Time} = 1.`, makes the unitful method fail whenever `t` is omitted.

The two methods must be distinguishable by dispatch: `Toggle` must change the type of at least one positional argument without a default value, since keyword arguments and return types take no part in dispatch.
The unitless type must exclude `Unitful` quantities: with `Toggle{Number, Unitful.Length}`, a quantity of the wrong dimension (e.g., `1u"s"`) selects the unitless method, because `Unitful.Quantity <: Number`; use `Real`.

# Input
- `signature`: a function signature (without body) containing at least one `Toggle{Unitless, Unitfull}`
- `kernel` [optional]: name of the function to forward to, as `kernel = name` or just `name`; defaults to `_f` for a function `f`

# Exceptions
- `ArgumentError`, when the macro is expanded, if the signature has no `Toggle`, if a `Toggle` does not have exactly two parameters, if the function name is qualified (e.g., `Base.f`), or if the two methods cannot be told apart by dispatch

# Example
```julia
_kineticEnergy(::UnitlessSystem, m, v) = m * v ^ 2 / 2
_kineticEnergy(::UnitfullSystem, m, v) = uconvert(u"J", m * v ^ 2 / 2)
@unitToggler kineticEnergy(m::Toggle{Real, Unitful.Mass}, v::Toggle{Real, Unitful.Velocity})
kineticEnergy(2.0, 3.0) # 9.0
kineticEnergy(2.0u"kg", 3.0u"m/s") # 9.0 J
```
"""
macro unitToggler(signature, kernel = nothing)
	# macros cannot take keyword arguments: `kernel = name` arrives as the expression `:(kernel = name)`
	if Meta.isexpr(kernel, :(=), 2) && kernel.args[1] === :kernel
		kernel = kernel.args[2]
	end

	call, _, _ = _splitSignature(signature)

	fname = call.args[1]
	if ! (fname isa Symbol)
		throw(ArgumentError("`@unitToggler` expects a plain function name; got `$(fname)`."))
	end

	if isnothing(kernel)
		kernel = Symbol("_", fname)
	elseif ! (kernel isa Symbol || Meta.isexpr(kernel, :.))
		throw(ArgumentError("`@unitToggler` expects the kernel to be a function name, given as `kernel = name` or `name`; got `$(kernel)`."))
	end

	found = Ref(false)
	signatureUnitless = _substituteToggle(signature, 1, found)
	if ! found[]
		throw(ArgumentError("`@unitToggler` requires at least one `Toggle{Unitless, Unitfull}` in the signature of `$(fname)`."))
	end
	signatureUnitfull = _substituteToggle(signature, 2, found)
	if _getDispatchKey(signatureUnitless) == _getDispatchKey(signatureUnitfull)
		throw(ArgumentError("`@unitToggler` would generate two methods of `$(fname)` that dispatch cannot tell apart, so the second would overwrite the first: `Toggle` must change the type of at least one positional argument without a default value, since keyword arguments and return types take no part in dispatch."))
	end

	return esc(Expr(:block,
		Expr(:macrocall, GlobalRef(Core, Symbol("@__doc__")), __source__, Expr(:function, fname)),
		_generateMethod(signatureUnitless, kernel, UnitlessSystem(), __source__),
		_generateMethod(signatureUnitfull, kernel, UnitfullSystem(), __source__),
		fname
	))
end


# ----------------------------------------------------------------------------------------------- #
#
@doc """
	_isToggle(ex)

Whether the expression `ex` is the name of the `Toggle` placeholder (`Toggle` or `UnitToggler.Toggle`).
A parametrised `Toggle{Unitless, Unitfull}` is not matched here: [`_substituteToggle`](@ref) detects it by applying `_isToggle` to the head of the `:curly` expression.
"""
_isToggle(ex) = false
_isToggle(ex::Symbol) = ex === :Toggle
_isToggle(ex::Expr) = ex == :(UnitToggler.Toggle)




@doc """
	_substituteToggle(ex, mode, found)

Replace every `Toggle{Unitless, Unitfull}` in the expression `ex` by its `mode`-th parameter (1: unitless, 2: unitfull).
`found[]` is set to `true` if at least one substitution is made.
"""
function _substituteToggle(ex, mode::Int, found::Ref{Bool})
	if _isToggle(ex)
		throw(ArgumentError("`Toggle` requires exactly two types: `Toggle{Unitless, Unitfull}`."))
	elseif Meta.isexpr(ex, :curly) && _isToggle(ex.args[1])
		if length(ex.args) ≠ 3
			throw(ArgumentError("`Toggle` requires exactly two types: `Toggle{Unitless, Unitfull}`; got `$(ex)`."))
		end
		found[] = true
		return _substituteToggle(ex.args[mode + 1], mode, found)
	elseif ex isa Expr
		return Expr(ex.head, (_substituteToggle(arg, mode, found) for arg ∈ ex.args)...)
	end

	return ex
end


@doc """
	_splitSignature(signature)

Split a function signature into its call expression, its return type (or `nothing`), and the list of its `where` clauses (innermost first).
"""
function _splitSignature(signature)
	wheres = Any[]
	while Meta.isexpr(signature, :where)
		pushfirst!(wheres, signature.args[2 : end])
		signature = signature.args[1]
	end

	returnType = nothing
	if Meta.isexpr(signature, :(::), 2) && Meta.isexpr(signature.args[1], :call)
		returnType = signature.args[2]
		signature = signature.args[1]

		# outside a function definition, `f(x)::T where {T}` parses as `f(x)::(T where {T})`
		while Meta.isexpr(returnType, :where)
			pushfirst!(wheres, returnType.args[2 : end])
			returnType = returnType.args[1]
		end
	end

	if ! Meta.isexpr(signature, :call)
		throw(ArgumentError("`@unitToggler` expects a function signature, such as `f(x::Toggle{Real, AbstractQuantity})`; got `$(signature)`."))
	end

	return signature, returnType, wheres
end


@doc """
	_getDispatchKey(signature)

Return the parts of a (`Toggle`-free) signature that dispatch sees in every method generated from it: the positional arguments without a default value (varargs included) and the `where` clauses.
If two signatures have the same key, the methods defined by the second overwrite those of the first, at least for the call without the optional arguments.
"""
function _getDispatchKey(signature)
	call, _, wheres = _splitSignature(signature)
	required = filter(arg -> ! Meta.isexpr(arg, :parameters) && ! Meta.isexpr(arg, :kw), call.args[2 : end])
	return (required, wheres)
end


@doc """
	_nameArgument(arg)

Return the argument declaration (naming it if it is unnamed) and the expression used to forward it to the kernel.
"""
function _nameArgument(arg)
	if arg isa Symbol
		return arg, arg
	elseif Meta.isexpr(arg, :(::), 1)
		name = gensym("arg")
		return Expr(:(::), name, arg.args[1]), name
	elseif Meta.isexpr(arg, :(::), 2) && arg.args[1] isa Symbol
		return arg, arg.args[1]
	elseif Meta.isexpr(arg, :kw, 2)
		declaration, name = _nameArgument(arg.args[1])
		return Expr(:kw, declaration, arg.args[2]), name
	elseif Meta.isexpr(arg, :(...), 1)
		declaration, name = _nameArgument(arg.args[1])
		return Expr(:(...), declaration), Expr(:(...), name)
	else
		throw(ArgumentError("`@unitToggler` does not support the argument `$(arg)`."))
	end
end


@doc """
	_generateMethod(signature, kernel, system, source)

Build the method with the given (`Toggle`-free) `signature`, forwarding to `kernel(system, args...; kwargs...)`.
"""
function _generateMethod(signature, kernel, system::AbstractUnitSystem, source::LineNumberNode)
	call, returnType, wheres = _splitSignature(signature)

	declaration = Expr(:call, call.args[1])
	invocation = Expr(:call, kernel)

	positional = Any[]
	keywords = Any[]
	for arg ∈ call.args[2 : end]
		if Meta.isexpr(arg, :parameters)
			append!(keywords, arg.args)
		else
			push!(positional, arg)
		end
	end

	if ! isempty(keywords)
		named = _nameArgument.(keywords)
		push!(declaration.args, Expr(:parameters, first.(named)...))
		push!(invocation.args, Expr(:parameters, last.(named)...))
	end

	push!(invocation.args, system)
	for arg ∈ positional
		arg, name = _nameArgument(arg)
		push!(declaration.args, arg)
		push!(invocation.args, name)
	end

	if ! isnothing(returnType)
		declaration = Expr(:(::), declaration, returnType)
	end
	for clause ∈ wheres
		declaration = Expr(:where, declaration, clause...)
	end

	method = Expr(:function, declaration, Expr(:block, source, invocation))

	return Expr(:macrocall, GlobalRef(Base, Symbol("@inline")), source, method)
end


# ----------------------------------------------------------------------------------------------- #
