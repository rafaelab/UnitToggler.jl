# UnitToggler.jl

A small dispatch layer that lets one Julia function serve both plain numbers (whose units are a convention of the caller) and Unitful.jl quantities.
It was split out of Cosmonstants.jl; since 0.3.0 it is only a dispatch layer, and mapping a unit system onto a namespace of constants belongs to the package that provides the constants.
Dependencies: Unitful (re-exported through Reexport) and nothing else; Julia ≥ 1.11 (the `public` keyword is used).


## Layout

- `src/UnitToggler.jl`: module, `@reexport using Unitful`, imports, `include`s.
- `src/types.jl`: `AbstractUnitSystem` (public), `UnitlessSystem`, `UnitfullSystem` (exported), the public but unexported constants `ɄnitSys` and `UnitSys`, and `Base.broadcastable`.
- `src/utils.jl`: `getUnitSystem` (type-based, resolved at compile time; arrays via `eltype`; several arguments must share one system), `unitifyQuantity` (convert or strip to a given unit; four-argument form with different unitless and unitful units), `attachUnit` (plain number → representation of `U`).
- `src/toggler.jl`: the `@unitToggler` macro, which generates the unitless and unitful methods of `f` from one signature containing `Toggle{Unitless, Unitfull}` placeholders and forwards to a kernel (`_f` by default) with the unit system prepended; helpers `_substituteToggle`, `_splitSignature`, `_getDispatchKey`, `_nameArgument`, `_generateMethod`.
- `test/runtests.jl` includes `test/units.jl` (types, `getUnitSystem`, `unitifyQuantity`, `attachUnit`) and `test/toggler.jl` (the macro).
- `docs/`: Documenter site (`index.md`, `unitToggler.md`, `api.md` with `@autodocs`); `docs/Project.toml` points to the package through `[sources]`.


## Commands

- Tests: `julia --project=. --startup-file=no -e 'using Pkg; Pkg.test()'`
- Documentation: `julia --project=docs --startup-file=no -e 'using Pkg; Pkg.instantiate()'`, then `julia --project=docs --startup-file=no docs/make.jl` (output in `docs/build/`, which is ignored; `deploydocs` only pushes from CI).


## Design constraints

- Unit systems are chosen by dispatch on types, never by `x isa Quantity` branches; new types are supported by adding `getUnitSystem(::Type{<: MyType})`.
- Only real values are accepted: `Real` is unitless, `AbstractQuantity` and `Units` (including `NoUnits`) are unitful; complex numbers, `missing` and logarithmic units are rejected.
- UnitToggler neither imposes nor records the units of the unitless representation: they are set by the `unit` passed to `unitifyQuantity` and `attachUnit`.
- `ɄnitSys` and `UnitSys` stay unexported, because downstream packages define constants with the same names.
- `@unitToggler` must throw an `ArgumentError` at expansion time when the two generated methods cannot be told apart by dispatch.
- Docstrings are long and precise about exceptions and edge cases; keep them, the tests and `CHANGELOG.md` consistent with any behavioural change.


## Changelog and releases

- `CHANGELOG.md` uses one section per version, `## <version> - <yyyy/mm/dd>`, grouped by `### <Area>`, with **Breaking:** on breaking entries.
- `.github/workflows/Release.yml` creates a GitHub release `v<version>` on every push to `main` whose `Project.toml` version has no tag yet, taking the notes from the matching `## <version>` section; it fails if that section is missing or empty.
- Hence an unreleased `## [current]` section is never picked up by the release workflow: it must be renamed to the version in `Project.toml` before that version reaches `main`.
- CI (`CI.yml`) tests Julia 1.11 and the latest 1 on Ubuntu; `Documentation.yml` builds and deploys to `gh-pages`.
