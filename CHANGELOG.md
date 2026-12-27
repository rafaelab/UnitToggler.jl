# Change Log


---
## 0.4.0 - 2026/12/27

### Global
- Created AGENTS.md file for easier cross-checks.

### Unit systems
- **Breaking:** the public, unexported constants `ɄnitSys` and `UnitSys` are removed; use `UnitlessSystem()` and `UnitfullSystem()` instead.


---
## 0.3.0 - 2026/12/24

### Unit systems
- **Breaking:** `getUnitSystemModule` is removed, so that UnitToggler.jl is only a dispatch layer. Mapping a unit system onto a namespace of constants belongs to the package that provides the constants (e.g., Cosmonstants.jl), which can do it with a function of its own, without type piracy.

### `getUnitSystem`
- **Breaking:** `getUnitSystem` accepts only real numbers as unitless again, as in 0.1.0: complex numbers and `missing`, alone or as array elements (e.g., `[1.0, missing]`), throw an `ArgumentError`, like any other unsupported type. Complex `Unitful` quantities still return `UnitfullSystem()`.
- The methods for `Union{}` and for array types whose element type is `Any` are removed, so that every method of `getUnitSystem` is a one-liner again: for `Any[1.0]`, the `ArgumentError` names `Any`, not the array type, and `getUnitSystem(Union{})` throws a method ambiguity error.
- The docstring gives `1.0 * u"m" / u"km"` as an example of a quantity with dimensionless units; the previous example, `1 * u"m" / 1 * u"km"`, is an area.

### `unitifyQuantity` and `attachUnit`
- **Breaking:** only real values are accepted: `attachUnit` takes a `Real`, and `unitifyQuantity` a `Real` or a `Unitful` quantity with a real value. Complex numbers, complex quantities, and `missing` throw a `MethodError` in both systems; they were converted or returned unchanged.


---
## 0.2.0 - 2026/12/24

### Unit toggler
- New exported macro `@unitToggler`: it generates the unitless and the unitful methods of a function from one signature, in which every `Toggle{Unitless, Unitfull}` is replaced by its first parameter in the unitless method and by its second in the unitful one. Both methods forward all their arguments to a kernel, by default `_f` for a function `f` or the function given as `kernel = name`, with `UnitlessSystem()` or `UnitfullSystem()` prepended. Defaults, varargs, keyword arguments, unnamed arguments, `where` clauses, return types and `Toggle` nested in parametric types are supported; signatures without a `Toggle`, with a `Toggle` that does not have exactly two parameters, or with a qualified function name throw an `ArgumentError` when the macro is expanded.
- `@unitToggler` also throws an `ArgumentError` when the two methods cannot be told apart by dispatch, that is, when `Toggle` changes the type of no positional argument without a default value (e.g., a `Toggle` only in keyword arguments, in the return type or in arguments with defaults, or `Toggle{Real, Real}`); the unitful method would otherwise overwrite the unitless one.
- `Toggle{a, b}` is also substituted in default values, so that the default of a toggled argument can be toggled too (e.g., `t::Toggle{Real, Unitful.Time} = Toggle{1., 1. * u"s"}`). The docstring explains that a plain default is shared by both methods, and that the unitless type must exclude quantities (`Real`, not `Number`).

### Unit systems
- Unit systems are scalars under broadcasting (`Base.broadcastable`), so that, e.g., `unitifyQuantity.(UnitlessSystem(), xs, u"m")` works; it threw a `MethodError`.
- New public, unexported constants `ɄnitSys = UnitlessSystem()` and `UnitSys = UnitfullSystem()`. They are not exported because several packages define constants of the same names.

### `getUnitSystem`
- New method `getUnitSystem(x, y, rest...)`: the unit system shared by all arguments; an `ArgumentError` if they mix plain numbers and `Unitful` quantities.
- Array types are supported (e.g., `getUnitSystem(Vector{Float64})`), through their `eltype` and recursively for nested arrays; the method for array values is replaced by this one, which values reach through `getUnitSystem(x)`.
- Complex numbers return `UnitlessSystem()`; they threw an `ArgumentError`, whereas complex `Unitful` quantities already returned `UnitfullSystem()`.
- `Missing` is ignored in a union, so that `[1.0, missing]` returns `UnitlessSystem()`; `missing` alone still throws an `ArgumentError`.
- `getUnitSystem(Union{})` (e.g., for `Union{}[]`) throws the documented `ArgumentError`, not a method ambiguity error.
- For an array type whose element type is `Any` (e.g., `Vector`, `Vector{<: Real}` or the type of `Any[1.0]`), the `ArgumentError` names the array type, not only `Any`.
- The docstring explains how to support a new type (a method for the type, not for its values), and that `NoUnits` returns `UnitfullSystem()`.

### `unitifyQuantity` and `attachUnit`
- New method `unitifyQuantity(U, x, unitUnitless, unitUnitfull)`, with the unitless output in `unitUnitless` and the unitful output in `unitUnitfull` (e.g., distances in Mpc); both units must have the same dimensions (checked at compile time), otherwise a `Unitful.DimensionError` is thrown.
- In the unitless system, `unitifyQuantity` returns complex numbers and `missing` unchanged, as it does real numbers; in the unitful system, `missing` was already returned unchanged.
- New exported function `attachUnit(U, x, unit)`, which expresses a plain number `x` given in `unit` in the representation of `U`: `x * unit` or `x`. It equals `unitifyQuantity(U, x * unit, unit)`.
- The docstring of `unitifyQuantity` states that plain numbers are taken to be already in `unit` by the unitless system but rejected by the unitful one, that nothing checks the consistency of the units of the unitless representation, that integer quantities can become `Rational`s, and that `unit` should be a literal or a constant for type stability.

### Documentation
- The unitless representation is no longer tied to S.I. units: `UnitlessSystem` means plain numbers without attached units, in units chosen by the caller (through the `unit` passed to `unitifyQuantity` and `attachUnit`), with S.I. as one possible convention. The docstrings, the README and the documentation pages say so, and `UnitlessSystem` is no longer described as dimensionless.
- The module has a docstring (`?UnitToggler`).
- The page "Unit toggler" and the home page describe `@unitToggler`.
- The example of keyword arguments in "Unit toggler" toggles the default of a toggled argument; its plain default made the unitful method fail whenever the keyword was omitted.
- New sections in "Unit toggler": several arguments, `attachUnit`, the four-argument `unitifyQuantity`, broadcasting, caveats (consistency of units not checked, `Rational`s from integer quantities, type stability), the rules of `@unitToggler` (shared defaults, dispatch, unitless type), and how to extend `getUnitSystem`.

### Tests
- Tests for all of the above, including the unitful method of `@unitToggler` with an omitted toggled default and `@inferred` with keyword arguments.


---
## 0.1.0 - 2026/12/04
- Initial release.

